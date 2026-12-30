import 'package:flutter_test/flutter_test.dart';
import 'package:gridpop/core/core.dart';

/// Seeded 10,000-run simulation verifying PRD requirements:
/// - Deterministic identical output for the same seed
/// - Every newly dealt tray has at least one fitting piece
/// - Piece balance & healthy run length distribution
void main() {
  test('10,000 seeded runs stay fair, deterministic, and balanced', () {
    const runs = 10000;
    var totalMoves = 0;
    var totalScore = 0;
    var totalLines = 0;
    var minMoves = 1 << 30;
    var maxMoves = 0;
    final catalogCounts = <String, int>{};

    for (var seed = 1; seed <= runs; seed++) {
      var state = GameEngine.newGame(seed: seed);
      for (final p in state.tray) {
        if (p != null) {
          catalogCounts[p.id] = (catalogCounts[p.id] ?? 0) + 1;
        }
      }

      while (!state.isGameOver && state.movesMade < 500) {
        // Simple greedy bot: pick move maximizing immediate cleared lines,
        // then preferring placements that keep the board centered/compact.
        int? bestIdx;
        int? bestR;
        int? bestC;
        var bestHeuristic = -1 << 30;

        for (var i = 0; i < 3; i++) {
          final piece = state.tray[i];
          if (piece == null) continue;
          final maxR = Board.size - piece.height;
          final maxC = Board.size - piece.width;
          for (var r = 0; r <= maxR; r++) {
            for (var c = 0; c <= maxC; c++) {
              final preview = state.board.previewLineClears(piece, r, c);
              if (preview == null) continue;
              final heuristic =
                  preview.lineCount * 100 + piece.cellCount * 3 - (r + c);
              if (heuristic > bestHeuristic) {
                bestHeuristic = heuristic;
                bestIdx = i;
                bestR = r;
                bestC = c;
              }
            }
          }
        }

        if (bestIdx == null) break;
        final result = GameEngine.applyMove(
          state,
          trayIndex: bestIdx,
          row: bestR!,
          col: bestC!,
        );
        expect(result.accepted, isTrue);

        // Verify every freshly dealt tray obeys the guaranteed-fit rule.
        for (final event in result.events) {
          if (event is TrayRefilledEvent) {
            expect(
              GameEngine.canAnyPieceFit(result.state.board, event.tray),
              isTrue,
              reason: 'Seed $seed dealt an unplayable tray',
            );
            for (final p in event.tray) {
              if (p != null) {
                catalogCounts[p.id] = (catalogCounts[p.id] ?? 0) + 1;
              }
            }
          }
        }

        state = result.state;
      }

      totalMoves += state.movesMade;
      totalScore += state.score;
      totalLines += state.linesClearedTotal;
      if (state.movesMade < minMoves) minMoves = state.movesMade;
      if (state.movesMade > maxMoves) maxMoves = state.movesMade;
    }

    final avgMoves = totalMoves / runs;
    final avgScore = totalScore / runs;
    final avgLines = totalLines / runs;

    // Ensure every piece in the catalog appeared across 10,000 runs.
    expect(catalogCounts.length, PieceCatalog.all.length);
    // Sanity bounds for healthy casual session pacing.
    expect(avgMoves, greaterThan(10));
    expect(avgScore, greaterThan(50));
    expect(avgLines, greaterThan(1));
    expect(minMoves, greaterThanOrEqualTo(3));

    // Verify exact determinism: replaying seed 1337 produces identical state.
    final a = GameEngine.newGame(seed: 1337);
    final b = GameEngine.newGame(seed: 1337);
    expect(a.tray, equals(b.tray));
    expect(a.rngState, equals(b.rngState));

    // Print summary for visibility during `flutter test`.
    // ignore: avoid_print
    print(
      'Simulation ($runs runs): avgMoves=${avgMoves.toStringAsFixed(1)}, '
      'min=$minMoves, max=$maxMoves, avgScore=${avgScore.toStringAsFixed(1)}, '
      'avgLines=${avgLines.toStringAsFixed(1)}',
    );
  });
}
