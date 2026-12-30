/// Scoring breakdown for a single move, following the PRD formula verbatim:
///
/// - Placement score: `1` point per cell placed.
/// - Clear score: `10 * L * (L + 1) / 2 * C`, where `L` is lines cleared
///   together and `C` is the combo count.
/// - Combo: starts at `1` on the first clear and rises by `1` on each later
///   clearing move. Resets to `0` after `3` moves in a row without a clear.
/// - Board clear bonus: `300` points when the board is completely empty after
///   clearing lines.
class MoveScore {
  const MoveScore({
    required this.placementPoints,
    required this.clearPoints,
    required this.boardClearBonus,
    required this.nextCombo,
    required this.nextMovesSinceClear,
    required this.comboReset,
  });

  final int placementPoints;
  final int clearPoints;
  final int boardClearBonus;
  final int nextCombo;
  final int nextMovesSinceClear;
  final bool comboReset;

  int get totalPoints => placementPoints + clearPoints + boardClearBonus;
}

class Scoring {
  Scoring._();

  static const int boardClearBonusPoints = 300;
  static const int maxMovesWithoutClearBeforeReset = 3;

  /// Pure scoring calculation for one validated move.
  static MoveScore calculateMoveScore({
    required int cellsPlaced,
    required int linesCleared,
    required int currentCombo,
    required int movesSinceClear,
    required bool boardIsEmptyAfterClear,
  }) {
    final placementPoints = cellsPlaced;

    if (linesCleared > 0) {
      final nextCombo = currentCombo <= 0 ? 1 : currentCombo + 1;
      final clearPoints =
          (10 * linesCleared * (linesCleared + 1) ~/ 2) * nextCombo;
      final boardClearBonus = boardIsEmptyAfterClear
          ? boardClearBonusPoints
          : 0;

      return MoveScore(
        placementPoints: placementPoints,
        clearPoints: clearPoints,
        boardClearBonus: boardClearBonus,
        nextCombo: nextCombo,
        nextMovesSinceClear: 0,
        comboReset: false,
      );
    }

    final nextMovesSinceClear = movesSinceClear + 1;
    final shouldReset =
        currentCombo > 0 &&
        nextMovesSinceClear >= maxMovesWithoutClearBeforeReset;

    return MoveScore(
      placementPoints: placementPoints,
      clearPoints: 0,
      boardClearBonus: 0,
      nextCombo: shouldReset ? 0 : currentCombo,
      nextMovesSinceClear: nextMovesSinceClear,
      comboReset: shouldReset,
    );
  }
}
