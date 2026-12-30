import 'board.dart';
import 'game_state.dart';
import 'piece_catalog.dart';

/// One guided move inside the skippable 3-move tutorial.
class TutorialStep {
  const TutorialStep({
    required this.trayIndex,
    required this.targetRow,
    required this.targetCol,
    required this.instruction,
  });

  final int trayIndex;
  final int targetRow;
  final int targetCol;
  final String instruction;
}

/// Deterministic 3-move guided tutorial teaching drag-drop, line clearing,
/// and combos (crossing row + column clear on the final move).
class TutorialScenario {
  TutorialScenario._();

  static const List<TutorialStep> steps = [
    TutorialStep(
      trayIndex: 0,
      targetRow: 3,
      targetCol: 3,
      instruction: 'Drag the block into the gap to clear a row',
    ),
    TutorialStep(
      trayIndex: 1,
      targetRow: 2,
      targetCol: 3,
      instruction: 'Clear another line to raise your combo!',
    ),
    TutorialStep(
      trayIndex: 2,
      targetRow: 4,
      targetCol: 4,
      instruction: 'Place the corner for a double line & board clear!',
    ),
  ];

  /// Creates the initial deterministic tutorial board and 3-piece tray.
  static GameState createInitialState() {
    var occ = 0;
    final colors = List<int>.filled(Board.cellCount, Board.emptyColor);

    void fill(int r, int c, int color) {
      occ |= 1 << (r * Board.size + c);
      colors[r * Board.size + c] = color;
    }

    // Row 3 missing cols 3, 4 -> step 1 (line_2h at 3,3) completes row 3!
    for (var c = 0; c < 8; c++) {
      if (c != 3 && c != 4) fill(3, c, 2);
    }

    // Row 2 missing cols 3, 4 -> step 2 (line_2h at 2,3) completes row 2!
    for (var c = 0; c < 8; c++) {
      if (c != 3 && c != 4) fill(2, c, 1);
    }

    // Row 4 missing cols 4, 5 & Col 4 missing rows 4, 5 (and 2,3 already cleared above)
    // Wait: let's make step 3 clear BOTH row 4 AND col 4 using corner_2_90 at (4,4):
    //   corner_2_90 occupies (4,4), (4,5), (5,4).
    // Row 4 filled except 4, 5.
    for (var c = 0; c < 8; c++) {
      if (c != 4 && c != 5) fill(4, c, 5);
    }
    // Col 4 filled except 4, 5 (note rows 2 and 3 are cleared by steps 1 & 2,
    // so step 3's horizontal line_2h at 3,3 fills (3,4), and step 2 fills (2,4)!
    // That means row 2 & 3 clear before step 3, leaving (2,4) & (3,4) empty.
    // To keep step 3 clearing row 4 AND row 5 cleanly with corner_2_90 at (4,4):
    // fill row 5 except col 4!
    for (var c = 0; c < 8; c++) {
      if (c != 4) fill(5, c, 6);
    }

    final board = Board(occupancy: occ, colors: colors);
    return GameState(
      board: board,
      tray: [
        PieceCatalog.byId('line_2h')!,
        PieceCatalog.byId('line_2h')!,
        PieceCatalog.byId('corner_2_90')!,
      ],
      score: 0,
      combo: 0,
      movesSinceClear: 0,
      reviveUsed: false,
      seed: 20261230,
      rngState: 20261230,
    );
  }
}
