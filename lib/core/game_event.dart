import 'piece.dart';

/// Sealed domain events returned by the pure Dart game engine so the
/// presentation layer (Flame/Flutter) can animate, play sounds, and log events
/// without embedding game rules in the UI.
sealed class GameEvent {
  const GameEvent();
}

final class PiecePlacedEvent extends GameEvent {
  const PiecePlacedEvent({
    required this.trayIndex,
    required this.piece,
    required this.row,
    required this.col,
    required this.placementPoints,
  });

  final int trayIndex;
  final Piece piece;
  final int row;
  final int col;
  final int placementPoints;
}

final class LinesClearedEvent extends GameEvent {
  const LinesClearedEvent({
    required this.rows,
    required this.cols,
    required this.clearMask,
    required this.clearedCellColors,
    required this.clearPoints,
    required this.combo,
  });

  final List<int> rows;
  final List<int> cols;
  final int clearMask;

  /// Color index of each cleared cell keyed by cell index `row * 8 + col`.
  final Map<int, int> clearedCellColors;

  final int clearPoints;
  final int combo;

  int get lineCount => rows.length + cols.length;
}

final class BoardClearedEvent extends GameEvent {
  const BoardClearedEvent({required this.bonusPoints});

  final int bonusPoints;
}

final class ComboChangedEvent extends GameEvent {
  const ComboChangedEvent({
    required this.combo,
    required this.movesSinceClear,
    required this.wasReset,
  });

  final int combo;
  final int movesSinceClear;
  final bool wasReset;
}

final class TrayRefilledEvent extends GameEvent {
  const TrayRefilledEvent({required this.tray});

  final List<Piece?> tray;
}

final class RevivedEvent extends GameEvent {
  const RevivedEvent({
    required this.clearedMask,
    required this.clearedCellColors,
    required this.newTray,
  });

  final int clearedMask;
  final Map<int, int> clearedCellColors;
  final List<Piece?> newTray;
}

final class GameOverEvent extends GameEvent {
  const GameOverEvent({
    required this.finalScore,
    required this.reviveAvailable,
  });

  final int finalScore;
  final bool reviveAvailable;
}
