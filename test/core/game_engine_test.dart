import 'package:flutter_test/flutter_test.dart';
import 'package:gridpop/core/core.dart';

void main() {
  group('GameEngine lifecycle', () {
    test('newGame deals 3 pieces with at least one fitting piece', () {
      final state = GameEngine.newGame(seed: 42);
      expect(state.board.isEmpty, isTrue);
      expect(state.tray.length, 3);
      expect(state.tray.every((p) => p != null), isTrue);
      expect(GameEngine.canAnyPieceFit(state.board, state.tray), isTrue);
    });

    test('placing all 3 tray pieces triggers refill', () {
      var state = GameEngine.newGame(seed: 7);
      var sawRefill = false;

      for (var i = 0; i < 3; i++) {
        final piece = state.tray[i]!;
        var placed = false;
        for (var r = 0; r <= 8 - piece.height && !placed; r++) {
          for (var c = 0; c <= 8 - piece.width && !placed; c++) {
            if (GameEngine.canPlace(state, i, r, c)) {
              final res = GameEngine.applyMove(
                state,
                trayIndex: i,
                row: r,
                col: c,
              );
              expect(res.accepted, isTrue);
              state = res.state;
              if (res.events.any((e) => e is TrayRefilledEvent)) {
                sawRefill = true;
              }
              placed = true;
            }
          }
        }
        expect(placed, isTrue);
      }

      expect(sawRefill, isTrue);
      expect(state.tray.every((p) => p != null), isTrue);
      expect(state.movesMade, 3);
    });

    test('game over triggers when no remaining piece fits and revive clears center 4x4', () {
      // Checkerboard board where only 1x1 fits, leaving one 3x3 piece unplaceable.
      var occ = 0;
      final colors = List<int>.filled(64, Board.emptyColor);
      for (var r = 0; r < 8; r++) {
        for (var c = 0; c < 8; c++) {
          if ((r + c).isEven) {
            occ |= 1 << (r * 8 + c);
            colors[r * 8 + c] = 1;
          }
        }
      }
      final board = Board(occupancy: occ, colors: colors);
      final state = GameState(
        board: board,
        tray: [PieceCatalog.byId('dot_1')!, PieceCatalog.byId('sq_3x3')!, null],
        score: 250,
        combo: 2,
        movesSinceClear: 1,
        reviveUsed: false,
        seed: 99,
        rngState: 99,
      );

      // Place dot_1 at (0, 1) -> remaining piece sq_3x3 cannot fit anywhere.
      final res = GameEngine.applyMove(state, trayIndex: 0, row: 0, col: 1);
      expect(res.accepted, isTrue);
      expect(res.state.isGameOver, isTrue);
      expect(res.state.canRevive, isTrue);
      expect(
        res.events.whereType<GameOverEvent>().single.reviveAvailable,
        isTrue,
      );

      // Revive clears central 4x4, sets reviveUsed, and deals a fitting set.
      final revived = GameEngine.revive(res.state);
      expect(revived.accepted, isTrue);
      expect(revived.state.isGameOver, isFalse);
      expect(revived.state.reviveUsed, isTrue);
      expect(revived.state.canRevive, isFalse);
      expect(revived.state.board.isOccupied(3, 3), isFalse);
      expect(revived.state.board.isOccupied(2, 2), isFalse);
      expect(revived.state.board.isOccupied(5, 5), isFalse);
      expect(
        GameEngine.canAnyPieceFit(revived.state.board, revived.state.tray),
        isTrue,
      );

      // Second revive is rejected.
      final second = GameEngine.revive(
        revived.state.copyWith(isGameOver: true),
      );
      expect(second.accepted, isFalse);
    });

    test('GameState JSON serialization migrates v1 saves cleanly', () {
      final dot = PieceCatalog.byId('dot_1')!;
      final board = Board.empty().placeRaw(dot, 7, 7);
      final v1Json = {
        'board': board.toJson(),
        'tray': ['line_2h', null, 'sq_2x2'],
        'score': 420,
        'combo': 3,
        'movesSinceClear': 1,
        'reviveUsed': true,
        'seed': 1234,
        'rngState': 5678,
      };
      final migrated = GameState.fromJson(v1Json);
      expect(migrated.schemaVersion, GameState.currentSchemaVersion);
      expect(migrated.score, 420);
      expect(migrated.combo, 3);
      expect(migrated.movesSinceClear, 1);
      expect(migrated.reviveUsed, isTrue);
      expect(migrated.tray[0]?.id, 'line_2h');
      expect(migrated.tray[1], isNull);
      expect(migrated.tray[2]?.id, 'sq_2x2');
      expect(migrated.board.isOccupied(7, 7), isTrue);
    });

    test('tutorial completes in 3 guided moves ending with double line + board clear', () {
      var state = TutorialScenario.createInitialState();
      var totalLines = 0;
      var sawBoardClear = false;

      for (final step in TutorialScenario.steps) {
        expect(
          GameEngine.canPlace(
            state,
            step.trayIndex,
            step.targetRow,
            step.targetCol,
          ),
          isTrue,
        );
        final res = GameEngine.applyMove(
          state,
          trayIndex: step.trayIndex,
          row: step.targetRow,
          col: step.targetCol,
          allowRefill: false,
        );
        expect(res.accepted, isTrue);
        for (final event in res.events) {
          if (event is LinesClearedEvent) totalLines += event.lineCount;
          if (event is BoardClearedEvent) sawBoardClear = true;
        }
        state = res.state;
      }

      expect(totalLines, 4);
      expect(sawBoardClear, isTrue);
      expect(state.board.isEmpty, isTrue);
      expect(state.combo, 3);
      // Step 1: 2 + 10*1 = 12
      // Step 2: 2 + 10*2 = 22
      // Step 3: 3 + 30*3 + 300 = 393
      expect(state.score, 427);
    });
  });
}
