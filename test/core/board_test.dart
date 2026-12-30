import 'package:flutter_test/flutter_test.dart';
import 'package:gridpop/core/core.dart';

void main() {
  group('Board bitboard operations', () {
    test(
      'empty board allows placing piece at valid bounds and rejects overflow',
      () {
        final board = Board.empty();
        final line5h = PieceCatalog.byId('line_5h')!;
        final sq3x3 = PieceCatalog.byId('sq_3x3')!;

        expect(board.canPlace(line5h, 0, 0), isTrue);
        expect(board.canPlace(line5h, 7, 3), isTrue);
        expect(board.canPlace(line5h, 7, 4), isFalse);
        expect(board.canPlace(line5h, -1, 0), isFalse);
        expect(board.canPlace(sq3x3, 5, 5), isTrue);
        expect(board.canPlace(sq3x3, 6, 5), isFalse);
        expect(board.canPlace(sq3x3, 5, 6), isFalse);
      },
    );

    test(
      'bit 63 (row 7, col 7) handles placement, collision, and JSON round-trip',
      () {
        final dot = PieceCatalog.byId('dot_1')!;
        final board = Board.empty().placeRaw(dot, 7, 7);

        expect(board.isOccupied(7, 7), isTrue);
        expect(board.filledCount, 1);
        expect(board.canPlace(dot, 7, 7), isFalse);

        final restored = Board.fromJson(board.toJson());
        expect(restored, equals(board));
        expect(restored.isOccupied(7, 7), isTrue);
        expect(restored.colorAt(7, 7), dot.colorIndex);
      },
    );

    test('crossing row and column clear together using union mask', () {
      final dot = PieceCatalog.byId('dot_1')!;
      var board = Board.empty();

      // Fill row 3 except col 4
      for (var c = 0; c < 8; c++) {
        if (c != 4) board = board.placeRaw(dot, 3, c);
      }
      // Fill col 4 except row 3
      for (var r = 0; r < 8; r++) {
        if (r != 3) board = board.placeRaw(dot, r, 4);
      }

      expect(board.filledCount, 14);
      final preview = board.previewLineClears(dot, 3, 4);
      expect(preview, isNotNull);
      expect(preview!.clearedRows, [3]);
      expect(preview.clearedCols, [4]);
      expect(preview.lineCount, 2);

      final (after, clears) = board.placeAndClear(dot, 3, 4);
      expect(clears.lineCount, 2);
      expect(after.isEmpty, isTrue);
      expect(after.filledCount, 0);
    });

    test('multiple rows and columns clear atomically', () {
      final dot = PieceCatalog.byId('dot_1')!;
      var board = Board.empty();

      // Rows 0 and 1 full except (0,0) and (1,0); Cols 0 and 1 full except (0,0), (1,0)
      for (var r = 0; r < 2; r++) {
        for (var c = 1; c < 8; c++) {
          board = board.placeRaw(dot, r, c);
        }
      }
      for (var r = 2; r < 8; r++) {
        board = board.placeRaw(dot, r, 0);
        board = board.placeRaw(dot, r, 1);
      }

      final line2v = PieceCatalog.byId('line_2v')!;
      final (after, clears) = board.placeAndClear(line2v, 0, 0);
      expect(clears.clearedRows, [0, 1]);
      expect(clears.clearedCols, [0, 1]);
      expect(clears.lineCount, 4);
      expect(after.isEmpty, isTrue);
    });

    test('center 4x4 clear removes exactly rows 2..5 and cols 2..5', () {
      final full = Board(occupancy: -1, colors: List<int>.filled(64, 3));
      final revived = full.clearCenter4x4();
      expect(revived.filledCount, 64 - 16);
      for (var r = 0; r < 8; r++) {
        for (var c = 0; c < 8; c++) {
          final inCenter = r >= 2 && r <= 5 && c >= 2 && c <= 5;
          expect(revived.isOccupied(r, c), !inCenter);
        }
      }
    });
  });
}
