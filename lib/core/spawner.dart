import 'board.dart';
import 'piece.dart';
import 'piece_catalog.dart';
import 'rng.dart';

/// Deterministic, fair piece spawner.
///
/// Published fairness rule:
/// Spawn weights depend **only** on `score` and current `board` state.
/// Device price, location, spending, or ad history are never inputs.
/// Every new 3-piece set is guaranteed to contain at least one piece that fits.
class PieceSpawner {
  PieceSpawner._();

  static const int traySize = 3;

  /// Computes the deterministic weight for [piece] given only [score] and [board].
  static int weightForState(
    Piece piece, {
    required int score,
    required Board board,
  }) {
    var weight = piece.weight;
    final fill = board.fillRatio;

    // Gentle, transparent progression: larger shapes become slightly more
    // common as the player scores higher, while very crowded boards give
    // slightly higher weight to small recovery pieces so runs stay fair.
    if (piece.cellCount >= 6) {
      final scoreBoost = (score ~/ 2500).clamp(0, 3);
      weight += scoreBoost;
      if (fill >= 0.65) {
        weight = (weight - 3).clamp(1, 30);
      }
    } else if (piece.cellCount <= 2) {
      if (fill >= 0.60) {
        weight += 5;
      }
      if (score >= 4000 && fill < 0.45) {
        weight = (weight - 2).clamp(2, 30);
      }
    } else if (piece.cellCount == 3) {
      if (fill >= 0.65) {
        weight += 3;
      }
    }

    return weight < 1 ? 1 : weight;
  }

  /// Generates a 3-piece tray using [rng], guaranteeing at least one fitting piece
  /// (when any piece in [PieceCatalog.all] fits on [board]).
  static List<Piece> generateTray({
    required Board board,
    required int score,
    required SeededRng rng,
  }) {
    final catalog = PieceCatalog.all;
    final weights = [
      for (final p in catalog) weightForState(p, score: score, board: board),
    ];

    final tray = <Piece>[
      for (var i = 0; i < traySize; i++) _pickWeighted(catalog, weights, rng),
    ];

    // Enforce guarantee: at least one piece in the new set must fit.
    final hasFit = tray.any(board.canFitAnywhere);
    if (!hasFit) {
      final fittingPieces = <Piece>[];
      final fittingWeights = <int>[];
      for (var i = 0; i < catalog.length; i++) {
        if (board.canFitAnywhere(catalog[i])) {
          fittingPieces.add(catalog[i]);
          fittingWeights.add(weights[i]);
        }
      }
      if (fittingPieces.isNotEmpty) {
        final replaceSlot = rng.nextInt(traySize);
        tray[replaceSlot] = _pickWeighted(fittingPieces, fittingWeights, rng);
      }
    }

    return tray;
  }

  static Piece _pickWeighted(
    List<Piece> pieces,
    List<int> weights,
    SeededRng rng,
  ) {
    var total = 0;
    for (final w in weights) {
      total += w;
    }
    var roll = rng.nextInt(total);
    for (var i = 0; i < pieces.length; i++) {
      roll -= weights[i];
      if (roll < 0) return pieces[i];
    }
    return pieces.last;
  }
}
