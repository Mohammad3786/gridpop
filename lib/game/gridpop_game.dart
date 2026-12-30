import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/core.dart';
import '../theme/gridpop_theme.dart';
import 'board_component.dart';
import 'effects_component.dart';

/// Flame 2D game host dedicated to rendering the 8x8 GridPop board and effects.
/// Game rules live strictly in `lib/core/`; menus/HUD live in Flutter widgets.
class GridPopGame extends FlameGame {
  final BoardComponent boardComponent = BoardComponent();
  final EffectsComponent effectsComponent = EffectsComponent();

  int _lastProcessedSequence = -1;

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await add(boardComponent);
    await add(effectsComponent);
    if (size.x > 0 && size.y > 0) {
      boardComponent.updateLayout(size);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    boardComponent.updateLayout(size);
  }

  /// Syncs the board render state from Riverpod and animates any new events.
  void sync({
    required Board board,
    required bool colorBlindPatterns,
    required DragPreviewState? preview,
    required int eventSequence,
    required List<GameEvent> events,
    Piece? tutorialPiece,
    int? tutorialRow,
    int? tutorialCol,
  }) {
    boardComponent.setState(
      board: board,
      colorBlindPatterns: colorBlindPatterns,
      preview: preview,
      tutorialPiece: tutorialPiece,
      tutorialRow: tutorialRow,
      tutorialCol: tutorialCol,
    );

    if (eventSequence != _lastProcessedSequence) {
      _lastProcessedSequence = eventSequence;
      if (isLoaded) {
        _playEvents(events);
      }
    }
  }

  void _playEvents(List<GameEvent> events) {
    for (final event in events) {
      switch (event) {
        case PiecePlacedEvent():
          boardComponent.triggerPlacePop(event.piece, event.row, event.col);
        case LinesClearedEvent():
          final shake = event.lineCount >= 2 ? 4.5 : 1.8;
          boardComponent.triggerClearFlash(event.clearMask, shake: shake);
          event.clearedCellColors.forEach((idx, colorIndex) {
            final r = idx ~/ Board.size;
            final c = idx % Board.size;
            effectsComponent.spawnCellBurst(
              boardComponent.cellCenter(r, c),
              boardComponent.cellSize,
              colorIndex,
            );
          });
          final label = event.combo >= 2
              ? '+${event.clearPoints}  COMBO ×${event.combo}!'
              : '+${event.clearPoints}';
          effectsComponent.spawnFloatingText(
            text: label,
            position: boardComponent.centerPoint + const Offset(0, -10),
            color: event.combo >= 2
                ? GridPopColors.primary
                : GridPopColors.accentGold,
            fontSize: event.combo >= 2 ? 26 : 22,
          );
        case BoardClearedEvent():
          effectsComponent.spawnShockwave(
            center: boardComponent.centerPoint,
            maxRadius: boardComponent.boardRect.width * 0.72,
            color: GridPopColors.accentGold,
          );
          effectsComponent.spawnFloatingText(
            text: 'BOARD CLEAR +${event.bonusPoints}!',
            position: boardComponent.centerPoint + const Offset(0, 26),
            color: GridPopColors.accentMint,
            fontSize: 23,
            duration: 1.25,
          );
        case RevivedEvent():
          boardComponent.triggerClearFlash(event.clearedMask, shake: 3.5);
          effectsComponent.spawnShockwave(
            center: boardComponent.centerPoint,
            maxRadius: boardComponent.boardRect.width * 0.52,
            color: GridPopColors.accentMint,
          );
          event.clearedCellColors.forEach((idx, colorIndex) {
            final r = idx ~/ Board.size;
            final c = idx % Board.size;
            effectsComponent.spawnCellBurst(
              boardComponent.cellCenter(r, c),
              boardComponent.cellSize,
              colorIndex,
            );
          });
          effectsComponent.spawnFloatingText(
            text: 'REVIVED!',
            position: boardComponent.centerPoint,
            color: GridPopColors.accentMint,
            fontSize: 28,
            duration: 1.0,
          );
        case ComboChangedEvent():
        case TrayRefilledEvent():
        case GameOverEvent():
          break;
      }
    }
  }

  /// Current rendered cell size in logical pixels inside the board widget.
  double get cellSize => boardComponent.cellSize;

  /// Converts a local board-widget point representing the top-left of a piece
  /// to the nearest snapped `(row, col)` anchor on the 8x8 grid.
  (int row, int col)? localPieceTopLeftToCell(Offset localTopLeft) {
    final rect = boardComponent.boardRect;
    final cs = boardComponent.cellSize;
    if (rect.isEmpty || cs <= 0) return null;
    final col = ((localTopLeft.dx - rect.left) / cs).round();
    final row = ((localTopLeft.dy - rect.top) / cs).round();
    return (row, col);
  }
}
