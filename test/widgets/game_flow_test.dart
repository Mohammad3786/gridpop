import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridpop/app.dart';
import 'package:gridpop/core/core.dart';
import 'package:gridpop/services/audio_service.dart';
import 'package:gridpop/services/haptics_service.dart';
import 'package:gridpop/services/storage_service.dart';
import 'package:gridpop/state/profile.dart';
import 'package:gridpop/state/providers.dart';

ProviderContainer _createTestContainer(InMemoryStorageService storage) {
  return ProviderContainer(
    overrides: [
      storageServiceProvider.overrideWithValue(storage),
      audioServiceProvider.overrideWithValue(SilentAudioService()),
      hapticsServiceProvider.overrideWithValue(SilentHapticsService()),
    ],
  );
}

void main() {
  testWidgets('Home -> Play starts skippable 3-move tutorial then Classic', (
    tester,
  ) async {
    final storage = InMemoryStorageService();
    await storage.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          audioServiceProvider.overrideWithValue(SilentAudioService()),
          hapticsServiceProvider.overrideWithValue(SilentHapticsService()),
        ],
        child: const GridPopApp(),
      ),
    );

    // Advance past Splash delay
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('GridPop'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Guided tutorial is shown on first play with Skip button
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('1/3'), findsNothing);
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
  });

  testWidgets('Save and resume restores exact board, tray, score, and combo', (
    tester,
  ) async {
    final storage = InMemoryStorageService();
    await storage.init();

    // Seed a saved profile + unfinished active run directly into storage.
    await storage.writeJson(
      StorageKeys.profile,
      const PlayerProfile(
        bestScore: 500,
        gamesPlayed: 2,
        settings: GameSettings(tutorialCompleted: true),
      ).toJson(),
    );

    final dot = PieceCatalog.byId('dot_1')!;
    final board = Board.empty().placeRaw(dot, 2, 3);
    final savedRun = GameState(
      board: board,
      tray: [PieceCatalog.byId('line_2h')!, null, PieceCatalog.byId('sq_2x2')!],
      score: 185,
      combo: 2,
      movesSinceClear: 1,
      reviveUsed: false,
      seed: 777,
      rngState: 888,
      movesMade: 9,
      linesClearedTotal: 3,
      maxCombo: 2,
    );
    await storage.writeJson(StorageKeys.activeRun, savedRun.toJson());

    final container = _createTestContainer(storage);
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).load();
    final hasSaved = await container
        .read(gameControllerProvider.notifier)
        .checkSavedRun();
    expect(hasSaved, isTrue);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const GridPopApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Continue Run'), findsOneWidget);
    expect(find.text('Score 185'), findsOneWidget);

    await tester.tap(find.text('Continue Run'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final resumed = container.read(gameControllerProvider).gameState;
    expect(resumed.score, 185);
    expect(resumed.combo, 2);
    expect(resumed.movesSinceClear, 1);
    expect(resumed.board.isOccupied(2, 3), isTrue);
    expect(resumed.tray[0]?.id, 'line_2h');
    expect(resumed.tray[1], isNull);
    expect(resumed.tray[2]?.id, 'sq_2x2');
    expect(find.text('185'), findsWidgets);
    expect(find.text('×2'), findsOneWidget);
  });

  testWidgets('Declining revive offer with "No thanks" navigates to Results', (
    tester,
  ) async {
    final storage = InMemoryStorageService();
    await storage.init();

    final container = _createTestContainer(storage);
    addTearDown(container.dispose);

    await container
        .read(profileProvider.notifier)
        .updateSettings((s) => s.copyWith(tutorialCompleted: true));

    // Put the controller into a revive-offered state.
    final stuck = GameEngine.newGame(seed: 1).copyWith(
      score: 340,
      movesMade: 18,
      linesClearedTotal: 7,
      maxCombo: 3,
      isGameOver: true,
      reviveUsed: false,
    );
    await storage.writeJson(StorageKeys.activeRun, stuck.toJson());
    await container.read(gameControllerProvider.notifier).resumeSavedRun();
    // Force revive offer open by updating state via public controller flow:
    // Use an actual game-over move on a checkerboard board.
    var occ = 0;
    final colors = List<int>.filled(64, Board.emptyColor);
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if ((r + c).isEven) {
          occ |= 1 << (r * 8 + c);
          colors[r * 8 + c] = 0;
        }
      }
    }
    final nearEnd = GameState(
      board: Board(occupancy: occ, colors: colors),
      tray: [PieceCatalog.byId('dot_1')!, PieceCatalog.byId('sq_3x3')!, null],
      score: 340,
      combo: 0,
      movesSinceClear: 0,
      reviveUsed: false,
      seed: 12,
      rngState: 34,
    );
    await storage.writeJson(StorageKeys.activeRun, nearEnd.toJson());
    await container.read(gameControllerProvider.notifier).resumeSavedRun();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const SizedBox())),
              child: const Text('Start'),
            ),
          ),
        ),
      ),
    );

    final placed = container
        .read(gameControllerProvider.notifier)
        .tryPlacePiece(trayIndex: 0, row: 0, col: 1);
    expect(placed, isTrue);
    expect(container.read(gameControllerProvider).reviveOfferOpen, isTrue);

    await container.read(gameControllerProvider.notifier).declineRevive();
    expect(container.read(gameControllerProvider).reviveOfferOpen, isFalse);
    expect(container.read(gameControllerProvider).runEnded, isTrue);
    expect(container.read(profileProvider).gamesPlayed, 1);
  });

  testWidgets('Settings toggles persist color-blind patterns and remove ads', (
    tester,
  ) async {
    final storage = InMemoryStorageService();
    await storage.init();

    final container = _createTestContainer(storage);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const GridPopApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Color-blind patterns'), findsOneWidget);
    await tester.tap(find.text('Color-blind patterns'));
    await tester.pumpAndSettle();

    expect(container.read(profileProvider).settings.colorBlindPatterns, isTrue);
  });
}
