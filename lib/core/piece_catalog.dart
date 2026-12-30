import 'piece.dart';

/// Original catalog of GridPop pieces covering single cell, lines 2-5,
/// 2x2 & 3x3 squares, 2x3 rectangles, and L, T, and Z/S shapes in rotations.
class PieceCatalog {
  PieceCatalog._();

  /// Total distinct color/pattern indices (paired with color-blind patterns).
  static const int paletteSize = 8;

  static final List<Piece> all = List<Piece>.unmodifiable([
    // Single cell (color 0 - Warm Amber)
    buildPiece(id: 'dot_1', cells: [(0, 0)], colorIndex: 0, weight: 8),

    // Lines of 2 (color 1 - Sky Cerulean)
    buildPiece(
      id: 'line_2h',
      cells: [(0, 0), (0, 1)],
      colorIndex: 1,
      weight: 10,
    ),
    buildPiece(
      id: 'line_2v',
      cells: [(0, 0), (1, 0)],
      colorIndex: 1,
      weight: 10,
    ),

    // Lines of 3 (color 2 - Mint Teal)
    buildPiece(
      id: 'line_3h',
      cells: [(0, 0), (0, 1), (0, 2)],
      colorIndex: 2,
      weight: 12,
    ),
    buildPiece(
      id: 'line_3v',
      cells: [(0, 0), (1, 0), (2, 0)],
      colorIndex: 2,
      weight: 12,
    ),

    // Lines of 4 (color 3 - Indigo Iris)
    buildPiece(
      id: 'line_4h',
      cells: [(0, 0), (0, 1), (0, 2), (0, 3)],
      colorIndex: 3,
      weight: 9,
    ),
    buildPiece(
      id: 'line_4v',
      cells: [(0, 0), (1, 0), (2, 0), (3, 0)],
      colorIndex: 3,
      weight: 9,
    ),

    // Lines of 5 (color 4 - Coral Berry)
    buildPiece(
      id: 'line_5h',
      cells: [(0, 0), (0, 1), (0, 2), (0, 3), (0, 4)],
      colorIndex: 4,
      weight: 6,
    ),
    buildPiece(
      id: 'line_5v',
      cells: [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)],
      colorIndex: 4,
      weight: 6,
    ),

    // Squares (color 5 - Emerald Leaf, color 4 - Coral Berry)
    buildPiece(
      id: 'sq_2x2',
      cells: [(0, 0), (0, 1), (1, 0), (1, 1)],
      colorIndex: 5,
      weight: 14,
    ),
    buildPiece(
      id: 'sq_3x3',
      cells: [
        (0, 0),
        (0, 1),
        (0, 2),
        (1, 0),
        (1, 1),
        (1, 2),
        (2, 0),
        (2, 1),
        (2, 2),
      ],
      colorIndex: 4,
      weight: 5,
    ),

    // 2x3 rectangles (color 6 - Sunset Tangerine)
    buildPiece(
      id: 'rect_2x3',
      cells: [(0, 0), (0, 1), (0, 2), (1, 0), (1, 1), (1, 2)],
      colorIndex: 6,
      weight: 5,
    ),
    buildPiece(
      id: 'rect_3x2',
      cells: [(0, 0), (0, 1), (1, 0), (1, 1), (2, 0), (2, 1)],
      colorIndex: 6,
      weight: 5,
    ),

    // Small 3-cell corner L (4 rotations) (color 0 - Warm Amber)
    buildPiece(
      id: 'corner_2_0',
      cells: [(0, 0), (1, 0), (1, 1)],
      colorIndex: 0,
      weight: 9,
    ),
    buildPiece(
      id: 'corner_2_90',
      cells: [(0, 0), (0, 1), (1, 0)],
      colorIndex: 0,
      weight: 9,
    ),
    buildPiece(
      id: 'corner_2_180',
      cells: [(0, 0), (0, 1), (1, 1)],
      colorIndex: 0,
      weight: 9,
    ),
    buildPiece(
      id: 'corner_2_270',
      cells: [(0, 1), (1, 0), (1, 1)],
      colorIndex: 0,
      weight: 9,
    ),

    // Classic L (4 rotations) (color 6 - Sunset Tangerine)
    buildPiece(
      id: 'l_0',
      cells: [(0, 0), (1, 0), (2, 0), (2, 1)],
      colorIndex: 6,
      weight: 8,
    ),
    buildPiece(
      id: 'l_90',
      cells: [(0, 0), (0, 1), (0, 2), (1, 0)],
      colorIndex: 6,
      weight: 8,
    ),
    buildPiece(
      id: 'l_180',
      cells: [(0, 0), (0, 1), (1, 1), (2, 1)],
      colorIndex: 6,
      weight: 8,
    ),
    buildPiece(
      id: 'l_270',
      cells: [(0, 2), (1, 0), (1, 1), (1, 2)],
      colorIndex: 6,
      weight: 8,
    ),

    // Mirrored J (4 rotations) (color 3 - Indigo Iris)
    buildPiece(
      id: 'j_0',
      cells: [(0, 1), (1, 1), (2, 0), (2, 1)],
      colorIndex: 3,
      weight: 8,
    ),
    buildPiece(
      id: 'j_90',
      cells: [(0, 0), (1, 0), (1, 1), (1, 2)],
      colorIndex: 3,
      weight: 8,
    ),
    buildPiece(
      id: 'j_180',
      cells: [(0, 0), (0, 1), (1, 0), (2, 0)],
      colorIndex: 3,
      weight: 8,
    ),
    buildPiece(
      id: 'j_270',
      cells: [(0, 0), (0, 1), (0, 2), (1, 2)],
      colorIndex: 3,
      weight: 8,
    ),

    // Large 3x3 corner L (4 rotations) (color 7 - Plum Magenta)
    buildPiece(
      id: 'corner_3_0',
      cells: [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2)],
      colorIndex: 7,
      weight: 5,
    ),
    buildPiece(
      id: 'corner_3_90',
      cells: [(0, 0), (0, 1), (0, 2), (1, 0), (2, 0)],
      colorIndex: 7,
      weight: 5,
    ),
    buildPiece(
      id: 'corner_3_180',
      cells: [(0, 0), (0, 1), (0, 2), (1, 2), (2, 2)],
      colorIndex: 7,
      weight: 5,
    ),
    buildPiece(
      id: 'corner_3_270',
      cells: [(0, 2), (1, 2), (2, 0), (2, 1), (2, 2)],
      colorIndex: 7,
      weight: 5,
    ),

    // T shapes (4 rotations) (color 7 - Plum Magenta)
    buildPiece(
      id: 't_0',
      cells: [(0, 0), (0, 1), (0, 2), (1, 1)],
      colorIndex: 7,
      weight: 8,
    ),
    buildPiece(
      id: 't_90',
      cells: [(0, 1), (1, 0), (1, 1), (2, 1)],
      colorIndex: 7,
      weight: 8,
    ),
    buildPiece(
      id: 't_180',
      cells: [(0, 1), (1, 0), (1, 1), (1, 2)],
      colorIndex: 7,
      weight: 8,
    ),
    buildPiece(
      id: 't_270',
      cells: [(0, 0), (1, 0), (1, 1), (2, 0)],
      colorIndex: 7,
      weight: 8,
    ),

    // Z and S shapes (4 orientations) (color 5 - Emerald Leaf, color 2 - Mint Teal)
    buildPiece(
      id: 'z_h',
      cells: [(0, 0), (0, 1), (1, 1), (1, 2)],
      colorIndex: 5,
      weight: 7,
    ),
    buildPiece(
      id: 'z_v',
      cells: [(0, 1), (1, 0), (1, 1), (2, 0)],
      colorIndex: 5,
      weight: 7,
    ),
    buildPiece(
      id: 's_h',
      cells: [(0, 1), (0, 2), (1, 0), (1, 1)],
      colorIndex: 2,
      weight: 7,
    ),
    buildPiece(
      id: 's_v',
      cells: [(0, 0), (1, 0), (1, 1), (2, 1)],
      colorIndex: 2,
      weight: 7,
    ),
  ]);

  static final Map<String, Piece> _byId = {for (final p in all) p.id: p};

  /// Looks up a piece by catalog ID. Returns `null` if unknown.
  static Piece? byId(String id) => _byId[id];
}
