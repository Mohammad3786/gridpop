import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/core.dart';
import '../game/board_component.dart';
import '../game/gridpop_game.dart';
import '../services/audio_service.dart';
import '../state/providers.dart';
import '../theme/gridpop_theme.dart';
import '../widgets/block_preview.dart';
import 'results_screen.dart';
import 'settings_screen.dart';

/// Main Classic gameplay screen hosting:
/// - Score / Best / Combo HUD & Pause button
/// - Flame 8x8 board with ghost preview & line-clear glow
/// - Interactive 3-piece drag-and-drop tray (thumb-safe vertical lift offset)
/// - Guided 3-move skippable tutorial banner
/// - Optional Revive modal with clear "No thanks"
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  final GridPopGame _game = GridPopGame();
  final GlobalKey _boardKey = GlobalKey();
  final GlobalKey _stackKey = GlobalKey();

  int? _draggingIndex;
  Offset? _pointerGlobal;
  PointerDeviceKind _pointerKind = PointerDeviceKind.touch;
  DragPreviewState? _preview;
  bool _isReviving = false;
  bool _navigatedToResults = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(ref.read(gameControllerProvider.notifier).persistSnapshot());
    }
  }

  void _syncFlameBoard(GameSession session, bool colorBlindPatterns) {
    final step = session.currentTutorialStep;
    Piece? tutorialPiece;
    if (step != null && step.trayIndex < session.gameState.tray.length) {
      tutorialPiece = session.gameState.tray[step.trayIndex];
    }

    _game.sync(
      board: session.gameState.board,
      colorBlindPatterns: colorBlindPatterns,
      preview: _preview,
      eventSequence: session.eventSequence,
      events: session.lastEvents,
      tutorialPiece: tutorialPiece,
      tutorialRow: step?.targetRow,
      tutorialCol: step?.targetCol,
    );
  }

  /// Vertical offset so the player's finger doesn't hide the dragged piece.
  double _dragLiftY(Piece piece, double cellSize) {
    if (_pointerKind == PointerDeviceKind.touch) {
      return cellSize * (piece.height * 0.5 + 1.15);
    }
    return 0;
  }

  Offset? _draggedPieceTopLeftGlobal(Piece piece, double cellSize) {
    final p = _pointerGlobal;
    if (p == null) return null;
    final w = piece.width * cellSize;
    final h = piece.height * cellSize;
    return Offset(p.dx - w / 2, p.dy - _dragLiftY(piece, cellSize) - h / 2);
  }

  void _updateDragPreview(
    int index,
    Offset globalPosition,
    GameSession session,
  ) {
    final piece = session.gameState.tray[index];
    if (piece == null) return;
    final boardBox = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (boardBox == null) return;

    final cellSize = _game.cellSize;
    final w = piece.width * cellSize;
    final h = piece.height * cellSize;
    final topLeftGlobal = Offset(
      globalPosition.dx - w / 2,
      globalPosition.dy - _dragLiftY(piece, cellSize) - h / 2,
    );
    final topLeftLocal = boardBox.globalToLocal(topLeftGlobal);
    final snapped = _game.localPieceTopLeftToCell(topLeftLocal);

    DragPreviewState? nextPreview;
    if (snapped != null) {
      final (r, c) = snapped;
      final tut = session.currentTutorialStep;
      final allowedByTutorial =
          tut == null ||
          (index == tut.trayIndex && r == tut.targetRow && c == tut.targetCol);
      if (allowedByTutorial) {
        final clearPreview = GameEngine.previewMove(
          session.gameState,
          index,
          r,
          c,
        );
        if (clearPreview != null) {
          nextPreview = DragPreviewState(
            piece: piece,
            row: r,
            col: c,
            lineClears: clearPreview,
          );
        }
      }
    }

    setState(() {
      _draggingIndex = index;
      _pointerGlobal = globalPosition;
      _preview = nextPreview;
    });
  }

  void _onDragStart(int index, PointerDownEvent event, GameSession session) {
    if (session.reviveOfferOpen || session.runEnded) return;
    final piece = session.gameState.tray[index];
    if (piece == null) return;
    final profile = ref.read(profileProvider);
    _pointerKind = event.kind;
    unawaited(
      ref
          .read(audioServiceProvider)
          .play(SoundEffect.pickup, enabled: profile.settings.soundEnabled),
    );
    ref
        .read(hapticsServiceProvider)
        .selection(enabled: profile.settings.hapticsEnabled);
    _updateDragPreview(index, event.position, session);
  }

  void _onDragMove(PointerMoveEvent event, GameSession session) {
    final idx = _draggingIndex;
    if (idx == null) return;
    _updateDragPreview(idx, event.position, session);
  }

  void _onDragEnd(PointerEvent event) {
    final idx = _draggingIndex;
    final preview = _preview;
    setState(() {
      _draggingIndex = null;
      _pointerGlobal = null;
      _preview = null;
    });
    if (idx != null && preview != null) {
      ref
          .read(gameControllerProvider.notifier)
          .tryPlacePiece(trayIndex: idx, row: preview.row, col: preview.col);
    }
  }

  Future<void> _showPauseDialog() async {
    final profile = ref.read(profileProvider);
    unawaited(
      ref
          .read(audioServiceProvider)
          .play(SoundEffect.button, enabled: profile.settings.soundEnabled),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GridPopColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: GridPopColors.boardFrame, width: 1.5),
        ),
        title: const Text(
          'Paused',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: () => Navigator.of(ctx).pop(),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Resume'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ref.read(gameControllerProvider.notifier).startNewRun();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Restart'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.settings_rounded),
              label: const Text('Settings'),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                unawaited(
                  ref.read(gameControllerProvider.notifier).persistSnapshot(),
                );
                Navigator.of(ctx).pop();
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              icon: const Icon(Icons.home_rounded),
              label: const Text('Home'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(gameControllerProvider);
    final profile = ref.watch(profileProvider);
    final gs = session.gameState;
    final colorBlind = profile.settings.colorBlindPatterns;

    // Navigate to Results screen once the run concludes without revive.
    if (session.runEnded && !session.reviveOfferOpen && !_navigatedToResults) {
      _navigatedToResults = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const ResultsScreen()),
        );
      });
    } else if (!session.runEnded) {
      _navigatedToResults = false;
    }

    _syncFlameBoard(session, colorBlind);

    // Floating dragged piece coordinates relative to outer Stack.
    Widget? floatingPiece;
    if (_draggingIndex != null && _pointerGlobal != null) {
      final piece = gs.tray[_draggingIndex!];
      final stackBox =
          _stackKey.currentContext?.findRenderObject() as RenderBox?;
      if (piece != null && stackBox != null) {
        final cs = _game.cellSize;
        final topLeftGlobal = _draggedPieceTopLeftGlobal(piece, cs);
        if (topLeftGlobal != null) {
          final topLeftLocal = stackBox.globalToLocal(topLeftGlobal);
          floatingPiece = Positioned(
            left: topLeftLocal.dx,
            top: topLeftLocal.dy,
            child: IgnorePointer(
              child: PiecePreview(
                piece: piece,
                cellSize: cs,
                colorBlindPatterns: colorBlind,
                opacity: 0.96,
              ),
            ),
          );
        }
      }
    }

    final tutStep = session.currentTutorialStep;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          unawaited(
            ref.read(gameControllerProvider.notifier).persistSnapshot(),
          );
        }
      },
      child: Scaffold(
        body: Listener(
          onPointerMove: (e) => _onDragMove(e, session),
          onPointerUp: _onDragEnd,
          onPointerCancel: _onDragEnd,
          child: Stack(
            key: _stackKey,
            children: [
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      // HUD header
                      _GameHud(
                        score: gs.score,
                        bestScore: math.max(profile.bestScore, gs.score),
                        combo: gs.combo,
                        movesSinceClear: gs.movesSinceClear,
                        onPause: _showPauseDialog,
                      ),

                      const SizedBox(height: 8),

                      // Tutorial banner (skippable 3 guided moves)
                      if (session.isTutorial)
                        _TutorialBanner(
                          stepIndex: session.tutorialStep,
                          instruction:
                              tutStep?.instruction ??
                              'Nice! Starting Classic...',
                          onSkip: () => unawaited(
                            ref
                                .read(gameControllerProvider.notifier)
                                .completeTutorial(skipped: true),
                          ),
                        ),

                      // Flame 8x8 Board
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Container(
                                key: _boardKey,
                                constraints: const BoxConstraints(
                                  maxWidth: 480,
                                ),
                                child: GameWidget(game: _game),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Interactive 3-Piece Tray
                      _PieceTray(
                        tray: gs.tray,
                        draggingIndex: _draggingIndex,
                        highlightedIndex: tutStep?.trayIndex,
                        colorBlindPatterns: colorBlind,
                        board: gs.board,
                        onPointerDownSlot: (idx, event) =>
                            _onDragStart(idx, event, session),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Lifted dragged piece overlay
              ?floatingPiece,

              // Optional Revive Offer overlay (once per run, clear "No thanks")
              if (session.reviveOfferOpen)
                _ReviveOverlay(
                  score: gs.score,
                  adsRemoved: profile.adsRemoved,
                  isLoading: _isReviving,
                  onRevive: () async {
                    setState(() => _isReviving = true);
                    await ref
                        .read(gameControllerProvider.notifier)
                        .acceptRevive();
                    if (mounted) setState(() => _isReviving = false);
                  },
                  onDecline: () async {
                    await ref
                        .read(gameControllerProvider.notifier)
                        .declineRevive();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameHud extends StatelessWidget {
  const _GameHud({
    required this.score,
    required this.bestScore,
    required this.combo,
    required this.movesSinceClear,
    required this.onPause,
  });

  final int score;
  final int bestScore;
  final int combo;
  final int movesSinceClear;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final comboRemaining = combo > 0
        ? (Scoring.maxMovesWithoutClearBeforeReset - movesSinceClear)
        : 0;

    return Row(
      children: [
        // Score & Best pill
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: GridPopColors.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: GridPopColors.boardFrame, width: 1.5),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SCORE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: GridPopColors.inkMuted,
                      ),
                    ),
                    Text(
                      '$score',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: GridPopColors.ink,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 12,
                          color: GridPopColors.accentGold,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'BEST',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: GridPopColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$bestScore',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: GridPopColors.inkMuted,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (combo > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: GridPopColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '×$combo',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: GridPopColors.primary,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (i) {
                            final active = i < comboRemaining;
                            return Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? GridPopColors.primary
                                    : GridPopColors.boardInner,
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          tooltip: 'Pause',
          style: IconButton.styleFrom(
            backgroundColor: GridPopColors.surfaceCard,
            foregroundColor: GridPopColors.ink,
            minimumSize: const Size(52, 52),
            side: const BorderSide(color: GridPopColors.boardFrame, width: 1.5),
          ),
          onPressed: onPause,
          icon: const Icon(Icons.pause_rounded, size: 26),
        ),
      ],
    );
  }
}

class _TutorialBanner extends StatelessWidget {
  const _TutorialBanner({
    required this.stepIndex,
    required this.instruction,
    required this.onSkip,
  });

  final int stepIndex;
  final String instruction;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final displayStep = math.min(stepIndex + 1, TutorialScenario.steps.length);
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: GridPopColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: GridPopColors.primary.withValues(alpha: 0.35),
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: GridPopColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$displayStep/3',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              instruction,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: GridPopColors.ink,
              ),
            ),
          ),
          TextButton(
            onPressed: onSkip,
            child: const Text(
              'Skip',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _PieceTray extends StatelessWidget {
  const _PieceTray({
    required this.tray,
    required this.draggingIndex,
    required this.highlightedIndex,
    required this.colorBlindPatterns,
    required this.board,
    required this.onPointerDownSlot,
  });

  final List<Piece?> tray;
  final int? draggingIndex;
  final int? highlightedIndex;
  final bool colorBlindPatterns;
  final Board board;
  final void Function(int index, PointerDownEvent event) onPointerDownSlot;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      constraints: const BoxConstraints(maxWidth: 480),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: GridPopColors.surfaceCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: GridPopColors.boardFrame, width: 1.5),
      ),
      child: Row(
        children: List.generate(3, (index) {
          final piece = tray[index];
          final isDragging = draggingIndex == index;
          final isTutorialTarget = highlightedIndex == index;
          final fits = piece != null && board.canFitAnywhere(piece);

          return Expanded(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: piece == null
                  ? null
                  : (e) => onPointerDownSlot(index, e),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isTutorialTarget
                      ? GridPopColors.primary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  border: isTutorialTarget
                      ? Border.all(
                          color: GridPopColors.primary.withValues(alpha: 0.55),
                          width: 1.6,
                        )
                      : null,
                ),
                child: Center(
                  child: piece == null || isDragging
                      ? const SizedBox.shrink()
                      : LayoutBuilder(
                          builder: (ctx, constraints) {
                            final maxDim = math.max(piece.width, piece.height);
                            final fitCell = math.min(
                              24.0,
                              math.min(
                                    constraints.maxWidth,
                                    constraints.maxHeight,
                                  ) *
                                  0.86 /
                                  maxDim,
                            );
                            return PiecePreview(
                              piece: piece,
                              cellSize: fitCell,
                              colorBlindPatterns: colorBlindPatterns,
                              opacity: fits ? 1.0 : 0.42,
                            );
                          },
                        ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ReviveOverlay extends StatelessWidget {
  const _ReviveOverlay({
    required this.score,
    required this.adsRemoved,
    required this.isLoading,
    required this.onRevive,
    required this.onDecline,
  });

  final int score;
  final bool adsRemoved;
  final bool isLoading;
  final VoidCallback onRevive;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.48),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 340),
          decoration: BoxDecoration(
            color: GridPopColors.surfaceCard,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: GridPopColors.boardFrame, width: 1.8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.healing_rounded,
                size: 44,
                color: GridPopColors.accentMint,
              ),
              const SizedBox(height: 10),
              const Text(
                'No Moves Left!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: GridPopColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                adsRemoved
                    ? 'Revive once to clear the center 4×4 and keep your score of $score — no ad needed!'
                    : 'Clear the center 4×4 and deal fresh pieces to keep your score of $score.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: GridPopColors.inkMuted,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GridPopColors.accentMint,
                  foregroundColor: Colors.white,
                ),
                onPressed: isLoading ? null : onRevive,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        adsRemoved
                            ? Icons.bolt_rounded
                            : Icons.play_circle_fill_rounded,
                      ),
                label: Text(
                  isLoading
                      ? 'Preparing...'
                      : (adsRemoved ? 'Revive Free' : 'Watch Ad to Revive'),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: GridPopColors.inkMuted,
                ),
                onPressed: isLoading ? null : onDecline,
                child: const Text(
                  'No thanks',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
