import 'board.dart';
import 'game_event.dart';
import 'game_state.dart';
import 'piece.dart';
import 'rng.dart';
import 'scoring.dart';
import 'spawner.dart';

/// Immutable outcome of applying a move or revive in [GameEngine].
class MoveResult {
  const MoveResult({
    required this.accepted,
    required this.state,
    required this.events,
  });

  final bool accepted;
  final GameState state;
  final List<GameEvent> events;
}

/// Pure Dart rules engine for GridPop.
///
/// Validates moves, updates board/tray/score/combo/RNG deterministically, and
/// emits [GameEvent]s for the UI to animate. Contains zero Flutter/UI imports.
class GameEngine {
  GameEngine._();

  /// Starts a fresh Classic game seeded by [seed].
  static GameState newGame({required int seed}) {
    final rng = SeededRng(seed);
    final board = Board.empty();
    final tray = PieceSpawner.generateTray(board: board, score: 0, rng: rng);
    return GameState(
      board: board,
      tray: tray,
      score: 0,
      combo: 0,
      movesSinceClear: 0,
      reviveUsed: false,
      seed: seed,
      rngState: rng.state,
    );
  }

  /// Checks whether the piece at [trayIndex] can be placed at `(row, col)`.
  static bool canPlace(GameState state, int trayIndex, int row, int col) {
    if (state.isGameOver) return false;
    if (trayIndex < 0 || trayIndex >= state.tray.length) return false;
    final piece = state.tray[trayIndex];
    if (piece == null) return false;
    return state.board.canPlace(piece, row, col);
  }

  /// Previews lines that would clear for placing tray piece at `(row, col)`.
  static LineClearResult? previewMove(
    GameState state,
    int trayIndex,
    int row,
    int col,
  ) {
    if (!canPlace(state, trayIndex, row, col)) return null;
    final piece = state.tray[trayIndex]!;
    return state.board.previewLineClears(piece, row, col);
  }

  /// Tests each remaining piece in [tray] at all 64 positions (at most 192 checks).
  static bool canAnyPieceFit(Board board, List<Piece?> tray) {
    for (final piece in tray) {
      if (piece != null && board.canFitAnywhere(piece)) {
        return true;
      }
    }
    return false;
  }

  /// Applies a placement move and returns the next state plus emitted events.
  ///
  /// When [allowRefill] is `false` (used during the guided tutorial), an empty
  /// tray is left empty instead of spawning a random set.
  static MoveResult applyMove(
    GameState state, {
    required int trayIndex,
    required int row,
    required int col,
    bool allowRefill = true,
  }) {
    if (!canPlace(state, trayIndex, row, col)) {
      return MoveResult(accepted: false, state: state, events: const []);
    }

    final piece = state.tray[trayIndex]!;
    final events = <GameEvent>[];

    // Snapshot colors before clearing so UI particles match original block colors.
    final placedBoard = state.board.placeRaw(piece, row, col);
    final clears = Board.detectLineClears(placedBoard.occupancy);
    final clearedCellColors = <int, int>{};
    if (clears.hasClears) {
      for (var i = 0; i < Board.cellCount; i++) {
        if ((clears.clearMask & (1 << i)) != 0) {
          clearedCellColors[i] = placedBoard.colors[i];
        }
      }
    }
    final nextBoard = clears.hasClears
        ? placedBoard.clearMask(clears.clearMask)
        : placedBoard;

    final moveScore = Scoring.calculateMoveScore(
      cellsPlaced: piece.cellCount,
      linesCleared: clears.lineCount,
      currentCombo: state.combo,
      movesSinceClear: state.movesSinceClear,
      boardIsEmptyAfterClear: clears.hasClears && nextBoard.isEmpty,
    );

    events.add(
      PiecePlacedEvent(
        trayIndex: trayIndex,
        piece: piece,
        row: row,
        col: col,
        placementPoints: moveScore.placementPoints,
      ),
    );

    if (clears.hasClears) {
      events.add(
        LinesClearedEvent(
          rows: clears.clearedRows,
          cols: clears.clearedCols,
          clearMask: clears.clearMask,
          clearedCellColors: clearedCellColors,
          clearPoints: moveScore.clearPoints,
          combo: moveScore.nextCombo,
        ),
      );
      if (moveScore.boardClearBonus > 0) {
        events.add(BoardClearedEvent(bonusPoints: moveScore.boardClearBonus));
      }
      events.add(
        ComboChangedEvent(
          combo: moveScore.nextCombo,
          movesSinceClear: moveScore.nextMovesSinceClear,
          wasReset: false,
        ),
      );
    } else if (moveScore.comboReset) {
      events.add(
        ComboChangedEvent(
          combo: 0,
          movesSinceClear: moveScore.nextMovesSinceClear,
          wasReset: true,
        ),
      );
    }

    final nextTray = List<Piece?>.from(state.tray);
    nextTray[trayIndex] = null;

    var nextRngState = state.rngState;
    final nextScore = state.score + moveScore.totalPoints;

    if (allowRefill && nextTray.every((p) => p == null)) {
      final rng = SeededRng.fromState(state.rngState);
      final refilled = PieceSpawner.generateTray(
        board: nextBoard,
        score: nextScore,
        rng: rng,
      );
      for (var i = 0; i < 3; i++) {
        nextTray[i] = refilled[i];
      }
      nextRngState = rng.state;
      events.add(TrayRefilledEvent(tray: List<Piece?>.unmodifiable(nextTray)));
    }

    final isGameOver = allowRefill
        ? !canAnyPieceFit(nextBoard, nextTray)
        : false;

    final nextState = state.copyWith(
      board: nextBoard,
      tray: nextTray,
      score: nextScore,
      combo: moveScore.nextCombo,
      movesSinceClear: moveScore.nextMovesSinceClear,
      rngState: nextRngState,
      movesMade: state.movesMade + 1,
      linesClearedTotal: state.linesClearedTotal + clears.lineCount,
      maxCombo: moveScore.nextCombo > state.maxCombo
          ? moveScore.nextCombo
          : state.maxCombo,
      isGameOver: isGameOver,
    );

    if (isGameOver) {
      events.add(
        GameOverEvent(
          finalScore: nextScore,
          reviveAvailable: !nextState.reviveUsed,
        ),
      );
    }

    return MoveResult(accepted: true, state: nextState, events: events);
  }

  /// Revives a finished run once: clears the central 4x4 area and deals a new
  /// 3-piece tray that passes the fit check.
  static MoveResult revive(GameState state) {
    if (!state.canRevive) {
      return MoveResult(accepted: false, state: state, events: const []);
    }

    final clearedCellColors = <int, int>{};
    for (var i = 0; i < Board.cellCount; i++) {
      if ((Board.center4x4Mask & (1 << i)) != 0 &&
          state.board.colors[i] != Board.emptyColor) {
        clearedCellColors[i] = state.board.colors[i];
      }
    }

    final nextBoard = state.board.clearCenter4x4();
    final rng = SeededRng.fromState(state.rngState);
    final newTray = PieceSpawner.generateTray(
      board: nextBoard,
      score: state.score,
      rng: rng,
    );

    final nextState = state.copyWith(
      board: nextBoard,
      tray: newTray,
      rngState: rng.state,
      reviveUsed: true,
      isGameOver: false,
    );

    return MoveResult(
      accepted: true,
      state: nextState,
      events: [
        RevivedEvent(
          clearedMask: Board.center4x4Mask,
          clearedCellColors: clearedCellColors,
          newTray: List<Piece?>.unmodifiable(newTray),
        ),
        TrayRefilledEvent(tray: List<Piece?>.unmodifiable(newTray)),
      ],
    );
  }
}
