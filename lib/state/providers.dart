import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/core.dart';
import '../services/ads_service.dart';
import '../services/analytics_service.dart';
import '../services/audio_service.dart';
import '../services/consent_service.dart';
import '../services/haptics_service.dart';
import '../services/purchases_service.dart';
import '../services/storage_service.dart';
import 'profile.dart';

/// Service providers — overridable in tests with fakes/in-memory doubles.
final storageServiceProvider = Provider<StorageService>(
  (ref) => HiveStorageService(),
);

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = OfflineAudioService();
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
});

final hapticsServiceProvider = Provider<HapticsService>(
  (ref) => FlutterHapticsService(),
);

final adsServiceProvider = Provider<AdsService>(
  (ref) => FairOfflineAdsService(),
);

final purchasesServiceProvider = Provider<PurchasesService>(
  (ref) => OfflinePurchasesService(ref.watch(storageServiceProvider)),
);

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => LocalAnalyticsService(),
);

final consentServiceProvider = Provider<ConsentService>(
  (ref) => LocalConsentService(ref.watch(storageServiceProvider)),
);

/// Profile & settings notifier persisted to offline storage.
class ProfileNotifier extends Notifier<PlayerProfile> {
  @override
  PlayerProfile build() => const PlayerProfile();

  Future<void> load() async {
    final storage = ref.read(storageServiceProvider);
    final json = await storage.readJson(StorageKeys.profile);
    if (json != null) {
      state = PlayerProfile.fromJson(json);
    }
    // Sync ambient music preference on boot.
    unawaited(
      ref
          .read(audioServiceProvider)
          .setMusicEnabled(state.settings.musicEnabled),
    );
  }

  Future<void> _persist() async {
    await ref
        .read(storageServiceProvider)
        .writeJson(StorageKeys.profile, state.toJson());
  }

  Future<void> updateBestScore(int score) async {
    if (score <= state.bestScore) return;
    state = state.copyWith(bestScore: score);
    await _persist();
  }

  Future<void> incrementGamesPlayed() async {
    state = state.copyWith(gamesPlayed: state.gamesPlayed + 1);
    await _persist();
  }

  Future<void> setAdsRemoved(bool removed) async {
    state = state.copyWith(adsRemoved: removed);
    await _persist();
  }

  Future<void> updateSettings(
    GameSettings Function(GameSettings) updater,
  ) async {
    final next = updater(state.settings);
    final musicChanged = next.musicEnabled != state.settings.musicEnabled;
    state = state.copyWith(settings: next);
    await _persist();
    if (musicChanged) {
      unawaited(
        ref.read(audioServiceProvider).setMusicEnabled(next.musicEnabled),
      );
    }
  }

  Future<bool> purchaseRemoveAds() async {
    final purchases = ref.read(purchasesServiceProvider);
    final ok = await purchases.purchaseRemoveAds();
    if (ok) {
      await setAdsRemoved(true);
      ref
          .read(analyticsServiceProvider)
          .logPurchaseCompleted(
            productId: PurchasesService.removeAdsProductId,
            source: 'store_button',
          );
    }
    return ok;
  }

  Future<bool> restorePurchases() async {
    final purchases = ref.read(purchasesServiceProvider);
    final restored = await purchases.restorePurchases();
    if (restored) {
      await setAdsRemoved(true);
      ref
          .read(analyticsServiceProvider)
          .logPurchaseCompleted(
            productId: PurchasesService.removeAdsProductId,
            source: 'restore',
          );
    }
    return restored;
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, PlayerProfile>(
  ProfileNotifier.new,
);

/// Consent notifier backed by [ConsentService].
class ConsentNotifier extends Notifier<ConsentState> {
  @override
  ConsentState build() => const ConsentState(
    personalizedAdsAllowed: false,
    hasAnsweredConsent: false,
  );

  Future<void> load() async {
    state = await ref.read(consentServiceProvider).load();
  }

  Future<void> setPersonalizedAds(bool allowed) async {
    final next = ConsentState(
      personalizedAdsAllowed: allowed,
      hasAnsweredConsent: true,
    );
    state = next;
    await ref.read(consentServiceProvider).save(next);
  }
}

final consentProvider = NotifierProvider<ConsentNotifier, ConsentState>(
  ConsentNotifier.new,
);

/// Snapshot of the active run session exposed to the game screen and Flame board.
class GameSession {
  const GameSession({
    required this.gameState,
    this.isTutorial = false,
    this.tutorialStep = 0,
    this.hasSavedRun = false,
    this.isNewBestThisRun = false,
    this.reviveOfferOpen = false,
    this.runEnded = false,
    this.lastEvents = const [],
    this.eventSequence = 0,
  });

  final GameState gameState;
  final bool isTutorial;
  final int tutorialStep;
  final bool hasSavedRun;
  final bool isNewBestThisRun;
  final bool reviveOfferOpen;
  final bool runEnded;
  final List<GameEvent> lastEvents;
  final int eventSequence;

  TutorialStep? get currentTutorialStep =>
      isTutorial && tutorialStep < TutorialScenario.steps.length
      ? TutorialScenario.steps[tutorialStep]
      : null;

  GameSession copyWith({
    GameState? gameState,
    bool? isTutorial,
    int? tutorialStep,
    bool? hasSavedRun,
    bool? isNewBestThisRun,
    bool? reviveOfferOpen,
    bool? runEnded,
    List<GameEvent>? lastEvents,
    int? eventSequence,
  }) => GameSession(
    gameState: gameState ?? this.gameState,
    isTutorial: isTutorial ?? this.isTutorial,
    tutorialStep: tutorialStep ?? this.tutorialStep,
    hasSavedRun: hasSavedRun ?? this.hasSavedRun,
    isNewBestThisRun: isNewBestThisRun ?? this.isNewBestThisRun,
    reviveOfferOpen: reviveOfferOpen ?? this.reviveOfferOpen,
    runEnded: runEnded ?? this.runEnded,
    lastEvents: lastEvents ?? this.lastEvents,
    eventSequence: eventSequence ?? this.eventSequence,
  );
}

/// Coordinates the pure Dart [GameEngine], save/resume, tutorial, audio,
/// haptics, ads policy, and analytics.
class GameController extends Notifier<GameSession> {
  final Random _seedRandom = Random();
  DateTime? _runStartedAt;
  bool _endLogged = false;

  @override
  GameSession build() => GameSession(gameState: GameEngine.newGame(seed: 1));

  /// Checks whether an unfinished Classic run exists in local storage.
  Future<bool> checkSavedRun() async {
    final json = await ref
        .read(storageServiceProvider)
        .readJson(StorageKeys.activeRun);
    if (json == null) {
      state = state.copyWith(hasSavedRun: false);
      return false;
    }
    try {
      final saved = GameState.fromJson(json);
      final valid = !saved.isGameOver;
      if (valid) {
        state = state.copyWith(gameState: saved, hasSavedRun: true);
      } else {
        await ref.read(storageServiceProvider).delete(StorageKeys.activeRun);
        state = state.copyWith(hasSavedRun: false);
      }
      return valid;
    } catch (_) {
      await ref.read(storageServiceProvider).delete(StorageKeys.activeRun);
      state = state.copyWith(hasSavedRun: false);
      return false;
    }
  }

  /// Starts either the 3-move guided tutorial (on first play) or a Classic run.
  Future<void> startNewRun({bool forceTutorial = false}) async {
    final profile = ref.read(profileProvider);
    final runTutorial = forceTutorial || !profile.settings.tutorialCompleted;
    _endLogged = false;
    _runStartedAt = DateTime.now();

    if (runTutorial) {
      state = GameSession(
        gameState: TutorialScenario.createInitialState(),
        isTutorial: true,
        tutorialStep: 0,
        hasSavedRun: state.hasSavedRun,
        eventSequence: state.eventSequence + 1,
      );
      return;
    }

    final seed = _seedRandom.nextInt(0x7FFFFFFF);
    final next = GameEngine.newGame(seed: seed);
    state = GameSession(
      gameState: next,
      hasSavedRun: true,
      eventSequence: state.eventSequence + 1,
    );
    await _saveActiveRun(next);
    ref.read(analyticsServiceProvider).logRunStart(seed: seed, resumed: false);
  }

  /// Resumes the saved unfinished run from offline storage.
  Future<bool> resumeSavedRun() async {
    final json = await ref
        .read(storageServiceProvider)
        .readJson(StorageKeys.activeRun);
    if (json == null) {
      await startNewRun();
      return false;
    }
    final saved = GameState.fromJson(json);
    if (saved.isGameOver) {
      await startNewRun();
      return false;
    }
    _endLogged = false;
    _runStartedAt = DateTime.now();
    state = GameSession(
      gameState: saved,
      hasSavedRun: true,
      isNewBestThisRun:
          saved.score > 0 && saved.score >= ref.read(profileProvider).bestScore,
      eventSequence: state.eventSequence + 1,
    );
    ref
        .read(analyticsServiceProvider)
        .logRunStart(seed: saved.seed, resumed: true);
    return true;
  }

  /// Skips or finishes the 3-move guided tutorial and transitions into Classic.
  Future<void> completeTutorial({required bool skipped}) async {
    ref.read(analyticsServiceProvider).logTutorialComplete(skipped: skipped);
    await ref
        .read(profileProvider.notifier)
        .updateSettings((s) => s.copyWith(tutorialCompleted: true));
    await startNewRun(forceTutorial: false);
  }

  /// Attempts to place the piece at [trayIndex] onto `(row, col)`.
  bool tryPlacePiece({
    required int trayIndex,
    required int row,
    required int col,
  }) {
    final profile = ref.read(profileProvider);
    final audio = ref.read(audioServiceProvider);
    final haptics = ref.read(hapticsServiceProvider);

    // During tutorial, guide player specifically to the highlighted target cell.
    final tutStep = state.currentTutorialStep;
    if (tutStep != null) {
      if (trayIndex != tutStep.trayIndex ||
          row != tutStep.targetRow ||
          col != tutStep.targetCol) {
        unawaited(
          audio.play(
            SoundEffect.invalid,
            enabled: profile.settings.soundEnabled,
          ),
        );
        haptics.selection(enabled: profile.settings.hapticsEnabled);
        return false;
      }
    }

    final result = GameEngine.applyMove(
      state.gameState,
      trayIndex: trayIndex,
      row: row,
      col: col,
      allowRefill: !state.isTutorial,
    );

    if (!result.accepted) {
      unawaited(
        audio.play(SoundEffect.invalid, enabled: profile.settings.soundEnabled),
      );
      return false;
    }

    // Track feedback sounds/haptics and analytics from emitted domain events.
    var clearedLines = 0;
    var boardCleared = false;
    var comboAfter = result.state.combo;
    var gameOver = false;
    var reviveAvailable = false;

    for (final event in result.events) {
      if (event is LinesClearedEvent) {
        clearedLines += event.lineCount;
        comboAfter = event.combo;
      } else if (event is BoardClearedEvent) {
        boardCleared = true;
      } else if (event is GameOverEvent) {
        gameOver = true;
        reviveAvailable = event.reviveAvailable;
      }
    }

    if (boardCleared) {
      unawaited(
        audio.play(
          SoundEffect.boardClear,
          enabled: profile.settings.soundEnabled,
        ),
      );
      haptics.heavy(enabled: profile.settings.hapticsEnabled);
    } else if (clearedLines > 0 && comboAfter >= 2) {
      unawaited(
        audio.play(SoundEffect.combo, enabled: profile.settings.soundEnabled),
      );
      haptics.medium(enabled: profile.settings.hapticsEnabled);
    } else if (clearedLines > 0) {
      unawaited(
        audio.play(SoundEffect.clear, enabled: profile.settings.soundEnabled),
      );
      haptics.medium(enabled: profile.settings.hapticsEnabled);
    } else {
      unawaited(
        audio.play(SoundEffect.place, enabled: profile.settings.soundEnabled),
      );
      haptics.light(enabled: profile.settings.hapticsEnabled);
    }

    if (!state.isTutorial && clearedLines > 0) {
      ref
          .read(analyticsServiceProvider)
          .logLinesCleared(
            count: clearedLines,
            combo: comboAfter,
            boardClear: boardCleared,
          );
    }

    // Handle tutorial progression.
    if (state.isTutorial) {
      final nextStep = state.tutorialStep + 1;
      state = state.copyWith(
        gameState: result.state,
        tutorialStep: nextStep,
        lastEvents: result.events,
        eventSequence: state.eventSequence + 1,
      );
      if (nextStep >= TutorialScenario.steps.length) {
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 1100), () {
            if (state.isTutorial &&
                state.tutorialStep >= TutorialScenario.steps.length) {
              unawaited(completeTutorial(skipped: false));
            }
          }),
        );
      }
      return true;
    }

    // Update best score for Classic mode.
    final prevBest = profile.bestScore;
    final isNewBest = result.state.score > prevBest;
    if (isNewBest) {
      if (!state.isNewBestThisRun && prevBest > 0) {
        unawaited(
          audio.play(
            SoundEffect.bestScore,
            enabled: profile.settings.soundEnabled,
          ),
        );
      }
      unawaited(
        ref.read(profileProvider.notifier).updateBestScore(result.state.score),
      );
    }

    final elapsedMs =
        result.state.elapsedMs +
        (_runStartedAt != null
            ? DateTime.now().difference(_runStartedAt!).inMilliseconds
            : 0);
    _runStartedAt = DateTime.now();
    final updatedState = result.state.copyWith(elapsedMs: elapsedMs);

    state = state.copyWith(
      gameState: updatedState,
      isNewBestThisRun: state.isNewBestThisRun || (isNewBest && prevBest > 0),
      lastEvents: result.events,
      eventSequence: state.eventSequence + 1,
      reviveOfferOpen: gameOver && reviveAvailable,
      runEnded: gameOver && !reviveAvailable,
      hasSavedRun: !gameOver,
    );

    if (gameOver) {
      unawaited(
        audio.play(
          SoundEffect.gameOver,
          enabled: profile.settings.soundEnabled,
        ),
      );
      haptics.heavy(enabled: profile.settings.hapticsEnabled);
      if (reviveAvailable) {
        ref
            .read(analyticsServiceProvider)
            .logReviveOffered(score: updatedState.score);
        unawaited(_saveActiveRun(updatedState));
      } else {
        unawaited(finishRun());
      }
    } else {
      unawaited(_saveActiveRun(updatedState));
    }

    return true;
  }

  /// Accepts the optional revive (instant if ads removed, rewarded ad otherwise).
  Future<bool> acceptRevive() async {
    if (!state.gameState.canRevive) return false;
    final profile = ref.read(profileProvider);
    final ads = ref.read(adsServiceProvider);
    final analytics = ref.read(analyticsServiceProvider);

    final outcome = await ads.showRewardedRevive(
      adsRemoved: profile.adsRemoved,
    );
    if (outcome == AdOutcome.dismissed) return false;
    if (outcome == AdOutcome.completed) {
      analytics.logAdShown(format: 'rewarded', placement: 'revive');
    }

    final result = GameEngine.revive(state.gameState);
    if (!result.accepted) return false;

    analytics.logReviveUsed(
      score: result.state.score,
      withoutAd: profile.adsRemoved,
    );
    unawaited(
      ref
          .read(audioServiceProvider)
          .play(SoundEffect.revive, enabled: profile.settings.soundEnabled),
    );
    ref
        .read(hapticsServiceProvider)
        .medium(enabled: profile.settings.hapticsEnabled);

    state = state.copyWith(
      gameState: result.state,
      reviveOfferOpen: false,
      runEnded: false,
      hasSavedRun: true,
      lastEvents: result.events,
      eventSequence: state.eventSequence + 1,
    );
    await _saveActiveRun(result.state);
    return true;
  }

  /// Declines the optional revive offer ("No thanks") and finishes the run.
  Future<void> declineRevive() async {
    state = state.copyWith(reviveOfferOpen: false, runEnded: true);
    await finishRun();
  }

  /// Persists end-of-run stats, clears the active save, and obeys interstitial policy.
  Future<void> finishRun() async {
    if (_endLogged) return;
    _endLogged = true;

    final gs = state.gameState;
    await ref.read(storageServiceProvider).delete(StorageKeys.activeRun);
    await ref.read(profileProvider.notifier).incrementGamesPlayed();
    final profile = ref.read(profileProvider);

    ref
        .read(analyticsServiceProvider)
        .logRunEnd(
          score: gs.score,
          moves: gs.movesMade,
          durationSeconds: (gs.elapsedMs / 1000).round(),
          linesCleared: gs.linesClearedTotal,
        );

    final adOutcome = await ref
        .read(adsServiceProvider)
        .maybeShowInterstitial(
          gamesPlayed: profile.gamesPlayed,
          adsRemoved: profile.adsRemoved,
        );
    if (adOutcome == AdOutcome.completed) {
      ref
          .read(analyticsServiceProvider)
          .logAdShown(format: 'interstitial', placement: 'between_runs');
    }

    state = state.copyWith(hasSavedRun: false, runEnded: true);
  }

  /// Explicitly saves the current active run (called on app pause/lifecycle change).
  Future<void> persistSnapshot() async {
    if (state.isTutorial || state.gameState.isGameOver) return;
    await _saveActiveRun(state.gameState);
  }

  Future<void> _saveActiveRun(GameState gs) async {
    await ref
        .read(storageServiceProvider)
        .writeJson(StorageKeys.activeRun, gs.toJson());
  }
}

final gameControllerProvider = NotifierProvider<GameController, GameSession>(
  GameController.new,
);
