import 'piece.dart';

/// Result of checking which lines would clear on a board state.
class LineClearResult {
  const LineClearResult({
    required this.clearedRows,
    required this.clearedCols,
    required this.clearMask,
  });

  final List<int> clearedRows;
  final List<int> clearedCols;
  final int clearMask;

  int get lineCount => clearedRows.length + clearedCols.length;
  bool get hasClears => lineCount > 0;
}

/// Immutable 8x8 block puzzle board using a 64-bit occupancy bitboard and
/// 64 color indices (`-1` when empty, `0..7` when occupied).
class Board {
  Board({required this.occupancy, required List<int> colors})
    : assert(colors.length == cellCount, 'colors must have 64 entries'),
      colors = List<int>.unmodifiable(colors);

  factory Board.empty() =>
      Board(occupancy: 0, colors: List<int>.filled(cellCount, emptyColor));

  /// Deserializes a board stored with split unsigned 32-bit occupancy words.
  factory Board.fromJson(Map<String, dynamic> json) {
    final low = (json['occupancyLow'] as int) & 0xFFFFFFFF;
    final high = (json['occupancyHigh'] as int) & 0xFFFFFFFF;
    final occupancy = (high << 32) | low;
    final rawColors = json['colors'] as List<dynamic>;
    final colors = rawColors.map((e) => e as int).toList(growable: false);
    return Board(occupancy: occupancy, colors: colors);
  }

  static const int size = 8;
  static const int cellCount = size * size;
  static const int emptyColor = -1;

  static const int _row0Mask = 0xFF;
  static const int _col0Mask = 0x0101010101010101;

  /// Central 4x4 mask (rows 2..5, cols 2..5) cleared on revive.
  static const int center4x4Mask =
      (0x3C << 16) | (0x3C << 24) | (0x3C << 32) | (0x3C << 40);

  /// 64-bit occupancy mask: bit `row * 8 + col` is 1 iff cell is filled.
  final int occupancy;

  /// Color/pattern index for each of the 64 cells (`-1` if empty).
  final List<int> colors;

  /// Row mask for `row` in `0..7`.
  static int rowMask(int row) => _row0Mask << (row * size);

  /// Column mask for `col` in `0..7`.
  static int colMask(int col) => _col0Mask << col;

  /// Whether all 64 cells are empty.
  bool get isEmpty => occupancy == 0;

  /// Number of occupied cells (0..64).
  int get filledCount {
    var count = 0;
    var bits = occupancy;
    while (bits != 0) {
      bits &= bits - 1;
      count++;
    }
    return count;
  }

  /// Fraction of occupied cells (`0.0..1.0`).
  double get fillRatio => filledCount / cellCount;

  /// Color index at `(row, col)`, or [emptyColor] if empty.
  int colorAt(int row, int col) => colors[row * size + col];

  /// Whether cell `(row, col)` is occupied.
  bool isOccupied(int row, int col) =>
      (occupancy & (1 << (row * size + col))) != 0;

  /// Checks if [piece] fits with its top-left anchor at `(row, col)`.
  ///
  /// Uses exact bitboard check `(occupancy & shiftedMask) == 0` plus bounds check.
  bool canPlace(Piece piece, int row, int col) {
    if (row < 0 || col < 0) return false;
    if (row + piece.height > size || col + piece.width > size) return false;
    final shifted = piece.shiftedMask(row, col);
    return (occupancy & shifted) == 0;
  }

  /// Returns `true` if [piece] fits at least somewhere on this board.
  ///
  /// Scans valid top-left anchor positions (at most 64 checks).
  bool canFitAnywhere(Piece piece) {
    final maxRow = size - piece.height;
    final maxCol = size - piece.width;
    for (var r = 0; r <= maxRow; r++) {
      for (var c = 0; c <= maxCol; c++) {
        if ((occupancy & piece.shiftedMask(r, c)) == 0) {
          return true;
        }
      }
    }
    return false;
  }

  /// Computes full rows and columns for an arbitrary [mask] (union of all lines).
  static LineClearResult detectLineClears(int mask) {
    final clearedRows = <int>[];
    final clearedCols = <int>[];
    var clearMask = 0;

    for (var r = 0; r < size; r++) {
      final rm = rowMask(r);
      if ((mask & rm) == rm) {
        clearedRows.add(r);
        clearMask |= rm;
      }
    }
    for (var c = 0; c < size; c++) {
      final cm = colMask(c);
      if ((mask & cm) == cm) {
        clearedCols.add(c);
        clearMask |= cm;
      }
    }

    return LineClearResult(
      clearedRows: clearedRows,
      clearedCols: clearedCols,
      clearMask: clearMask,
    );
  }

  /// Previews which lines would clear if [piece] were placed at `(row, col)`.
  ///
  /// Returns `null` if the placement is invalid.
  LineClearResult? previewLineClears(Piece piece, int row, int col) {
    if (!canPlace(piece, row, col)) return null;
    final merged = occupancy | piece.shiftedMask(row, col);
    return detectLineClears(merged);
  }

  /// Places [piece] at `(row, col)` and returns the resulting board (without clearing).
  Board placeRaw(Piece piece, int row, int col) {
    if (!canPlace(piece, row, col)) {
      throw StateError('Cannot place ${piece.id} at ($row, $col)');
    }
    final shifted = piece.shiftedMask(row, col);
    final nextColors = List<int>.from(colors);
    for (final (dr, dc) in piece.cells) {
      nextColors[(row + dr) * size + (col + dc)] = piece.colorIndex;
    }
    return Board(occupancy: occupancy | shifted, colors: nextColors);
  }

  /// Clears all bits set in [mask] and resets their cell colors to [emptyColor].
  Board clearMask(int mask) {
    if (mask == 0) return this;
    final nextOccupancy = occupancy & ~mask;
    final nextColors = List<int>.from(colors);
    for (var i = 0; i < cellCount; i++) {
      if ((mask & (1 << i)) != 0) {
        nextColors[i] = emptyColor;
      }
    }
    return Board(occupancy: nextOccupancy, colors: nextColors);
  }

  /// Clears the central 4x4 region (rows 2..5, cols 2..5) for revive.
  Board clearCenter4x4() => clearMask(center4x4Mask);

  /// Places [piece] at `(row, col)` and atomically clears all completed rows/cols.
  (Board board, LineClearResult clears) placeAndClear(
    Piece piece,
    int row,
    int col,
  ) {
    final placed = placeRaw(piece, row, col);
    final clears = detectLineClears(placed.occupancy);
    if (!clears.hasClears) return (placed, clears);
    return (placed.clearMask(clears.clearMask), clears);
  }

  /// Serializes occupancy safely as two unsigned 32-bit integers + 64 color entries.
  Map<String, dynamic> toJson() => {
    'occupancyLow': occupancy & 0xFFFFFFFF,
    'occupancyHigh': (occupancy >>> 32) & 0xFFFFFFFF,
    'colors': colors,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Board || other.occupancy != occupancy) return false;
    for (var i = 0; i < cellCount; i++) {
      if (other.colors[i] != colors[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(occupancy, Object.hashAll(colors));
}
