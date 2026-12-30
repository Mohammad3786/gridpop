import 'package:flutter/material.dart';

import '../core/core.dart';
import '../theme/block_painter.dart';

/// Renders a [Piece] using the exact same tactile ceramic style and optional
/// color-blind patterns as the Flame 8x8 board.
class PiecePreview extends StatelessWidget {
  const PiecePreview({
    super.key,
    required this.piece,
    required this.cellSize,
    required this.colorBlindPatterns,
    this.opacity = 1.0,
  });

  final Piece piece;
  final double cellSize;
  final bool colorBlindPatterns;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final width = piece.width * cellSize;
    final height = piece.height * cellSize;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _PiecePainter(
          piece: piece,
          cellSize: cellSize,
          colorBlindPatterns: colorBlindPatterns,
          opacity: opacity,
        ),
      ),
    );
  }
}

class _PiecePainter extends CustomPainter {
  _PiecePainter({
    required this.piece,
    required this.cellSize,
    required this.colorBlindPatterns,
    required this.opacity,
  });

  final Piece piece;
  final double cellSize;
  final bool colorBlindPatterns;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (dr, dc) in piece.cells) {
      final rect = Rect.fromLTWH(
        dc * cellSize,
        dr * cellSize,
        cellSize,
        cellSize,
      );
      BlockPainter.drawBlock(
        canvas,
        rect,
        piece.colorIndex,
        colorBlindPatterns: colorBlindPatterns,
        opacity: opacity,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PiecePainter oldDelegate) =>
      oldDelegate.piece != piece ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.colorBlindPatterns != colorBlindPatterns ||
      oldDelegate.opacity != opacity;
}
