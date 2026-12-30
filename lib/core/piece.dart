/// Immutable block puzzle piece definition.
///
/// Cell positions are packed into a 64-bit board-aligned bitmask starting at
/// anchor `(0, 0)`: bit index for local cell `(dr, dc)` is `dr * 8 + dc`.
class Piece {
  const Piece({
    required this.id,
    required this.cellMask,
    required this.width,
    required this.height,
    required this.colorIndex,
    required this.weight,
    required this.cellCount,
  });

  /// Stable catalog identifier (used for save serialization and tests).
  final String id;

  /// Local shape bitmask in 8-bit row stride, anchored at `(0, 0)`.
  final int cellMask;

  /// Bounding box width in cells (1..8).
  final int width;

  /// Bounding box height in cells (1..8).
  final int height;

  /// Palette & accessibility pattern index (0..7).
  final int colorIndex;

  /// Base spawn weight before state-based fairness adjustment.
  final int weight;

  /// Number of filled cells in this piece.
  final int cellCount;

  /// Shifts this piece's local mask to anchor `(row, col)` on the 8x8 board.
  int shiftedMask(int row, int col) => cellMask << (row * 8 + col);

  /// Returns `true` if local cell `(dr, dc)` is occupied in this piece.
  bool hasCell(int dr, int dc) {
    if (dr < 0 || dc < 0 || dr >= height || dc >= width) return false;
    return (cellMask & (1 << (dr * 8 + dc))) != 0;
  }

  /// Iterates over occupied local `(dr, dc)` coordinates.
  Iterable<(int dr, int dc)> get cells sync* {
    for (var dr = 0; dr < height; dr++) {
      for (var dc = 0; dc < width; dc++) {
        if (hasCell(dr, dc)) yield (dr, dc);
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Piece &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          colorIndex == other.colorIndex;

  @override
  int get hashCode => Object.hash(id, colorIndex);

  @override
  String toString() => 'Piece($id, ${width}x$height, cells=$cellCount)';
}

/// Builds a board-aligned 8-bit-stride mask and counts cells from `(row, col)` pairs.
Piece buildPiece({
  required String id,
  required List<(int, int)> cells,
  required int colorIndex,
  required int weight,
}) {
  var mask = 0;
  var maxR = 0;
  var maxC = 0;
  for (final (r, c) in cells) {
    mask |= 1 << (r * 8 + c);
    if (r > maxR) maxR = r;
    if (c > maxC) maxC = c;
  }
  return Piece(
    id: id,
    cellMask: mask,
    width: maxC + 1,
    height: maxR + 1,
    colorIndex: colorIndex,
    weight: weight,
    cellCount: cells.length,
  );
}
