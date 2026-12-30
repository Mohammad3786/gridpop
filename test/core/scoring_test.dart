import 'package:flutter_test/flutter_test.dart';
import 'package:gridpop/core/core.dart';

void main() {
  group('Scoring formula and combo rules', () {
    test('placement awards 1 point per cell with no clear', () {
      final result = Scoring.calculateMoveScore(
        cellsPlaced: 5,
        linesCleared: 0,
        currentCombo: 0,
        movesSinceClear: 0,
        boardIsEmptyAfterClear: false,
      );
      expect(result.placementPoints, 5);
      expect(result.clearPoints, 0);
      expect(result.boardClearBonus, 0);
      expect(result.totalPoints, 5);
      expect(result.nextCombo, 0);
      expect(result.nextMovesSinceClear, 1);
      expect(result.comboReset, isFalse);
    });

    test('clear formula matches 10 * L * (L + 1) / 2 * C', () {
      for (var l = 1; l <= 4; l++) {
        for (var c = 1; c <= 5; c++) {
          final result = Scoring.calculateMoveScore(
            cellsPlaced: 3,
            linesCleared: l,
            currentCombo: c - 1,
            movesSinceClear: 0,
            boardIsEmptyAfterClear: false,
          );
          final expectedClear = 10 * l * (l + 1) ~/ 2 * c;
          expect(result.nextCombo, c);
          expect(result.clearPoints, expectedClear);
          expect(result.totalPoints, 3 + expectedClear);
        }
      }
    });

    test('combo persists for 2 non-clearing moves and resets on the 3rd', () {
      // First clear -> combo 1
      final m1 = Scoring.calculateMoveScore(
        cellsPlaced: 2,
        linesCleared: 1,
        currentCombo: 0,
        movesSinceClear: 0,
        boardIsEmptyAfterClear: false,
      );
      expect(m1.nextCombo, 1);
      expect(m1.nextMovesSinceClear, 0);

      // 1st miss -> combo stays 1
      final m2 = Scoring.calculateMoveScore(
        cellsPlaced: 2,
        linesCleared: 0,
        currentCombo: m1.nextCombo,
        movesSinceClear: m1.nextMovesSinceClear,
        boardIsEmptyAfterClear: false,
      );
      expect(m2.nextCombo, 1);
      expect(m2.nextMovesSinceClear, 1);
      expect(m2.comboReset, isFalse);

      // 2nd miss -> combo stays 1
      final m3 = Scoring.calculateMoveScore(
        cellsPlaced: 2,
        linesCleared: 0,
        currentCombo: m2.nextCombo,
        movesSinceClear: m2.nextMovesSinceClear,
        boardIsEmptyAfterClear: false,
      );
      expect(m3.nextCombo, 1);
      expect(m3.nextMovesSinceClear, 2);
      expect(m3.comboReset, isFalse);

      // Clear right after 2 misses -> combo increments to 2!
      final m3Clear = Scoring.calculateMoveScore(
        cellsPlaced: 2,
        linesCleared: 1,
        currentCombo: m3.nextCombo,
        movesSinceClear: m3.nextMovesSinceClear,
        boardIsEmptyAfterClear: false,
      );
      expect(m3Clear.nextCombo, 2);
      expect(m3Clear.clearPoints, 20);

      // 3rd miss in a row -> combo resets to 0
      final m4 = Scoring.calculateMoveScore(
        cellsPlaced: 2,
        linesCleared: 0,
        currentCombo: m3.nextCombo,
        movesSinceClear: m3.nextMovesSinceClear,
        boardIsEmptyAfterClear: false,
      );
      expect(m4.nextCombo, 0);
      expect(m4.comboReset, isTrue);

      // Next clear starts fresh at combo 1
      final m5 = Scoring.calculateMoveScore(
        cellsPlaced: 2,
        linesCleared: 1,
        currentCombo: m4.nextCombo,
        movesSinceClear: m4.nextMovesSinceClear,
        boardIsEmptyAfterClear: false,
      );
      expect(m5.nextCombo, 1);
      expect(m5.clearPoints, 10);
    });

    test('board clear awards 300 bonus points', () {
      final result = Scoring.calculateMoveScore(
        cellsPlaced: 1,
        linesCleared: 2,
        currentCombo: 1,
        movesSinceClear: 0,
        boardIsEmptyAfterClear: true,
      );
      expect(result.placementPoints, 1);
      expect(result.clearPoints, 60); // 10 * 2 * 3 / 2 * 2
      expect(result.boardClearBonus, 300);
      expect(result.totalPoints, 361);
    });
  });
}
