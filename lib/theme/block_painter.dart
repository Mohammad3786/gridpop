import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'gridpop_theme.dart';

/// Shared tactile tile renderer used by both the Flame 8x8 board and the
/// Flutter 3-piece tray / drag overlay so pieces match pixel-for-pixel.
class BlockPainter {
  BlockPainter._();

  /// Draws a single bevelled rounded block inside [rect].
  ///
  /// When [colorBlindPatterns] is enabled, each of the 8 colors also renders a
  /// distinct high-contrast geometric glyph so color is never the only cue.
  static void drawBlock(
    Canvas canvas,
    Rect rect,
    int colorIndex, {
    required bool colorBlindPatterns,
    double opacity = 1.0,
    double radiusFactor = 0.20,
    bool highlightGlow = false,
  }) {
    final inset = rect.width * 0.04;
    final outer = rect.deflate(inset);
    final radius = Radius.circular(outer.width * radiusFactor);
    final rrect = RRect.fromRectAndRadius(outer, radius);

    final base = GridPopColors.baseAt(colorIndex).withValues(alpha: opacity);
    final light = GridPopColors.lightAt(colorIndex).withValues(alpha: opacity);
    final dark = GridPopColors.darkAt(colorIndex).withValues(alpha: opacity);

    // Tactile bottom lip (gives gentle ceramic depth without heavy shadows).
    final lipOffset = math.max(1.8, outer.height * 0.085);
    final lipPaint = Paint()..color = dark;
    canvas.drawRRect(rrect, lipPaint);

    // Raised face shifted slightly upward to reveal bottom lip.
    final faceRect = Rect.fromLTRB(
      outer.left,
      outer.top,
      outer.right,
      outer.bottom - lipOffset,
    );
    final faceRRect = RRect.fromRectAndRadius(faceRect, radius);
    final facePaint = Paint()..color = base;
    canvas.drawRRect(faceRRect, facePaint);

    // Soft top inner highlight sheen.
    final shineRect = Rect.fromLTRB(
      faceRect.left + faceRect.width * 0.11,
      faceRect.top + faceRect.height * 0.09,
      faceRect.right - faceRect.width * 0.11,
      faceRect.top + faceRect.height * 0.30,
    );
    if (shineRect.height > 1.2) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          shineRect,
          Radius.circular(shineRect.height * 0.5),
        ),
        Paint()..color = light.withValues(alpha: opacity * 0.55),
      );
    }

    // Crisp line-clear preview halo when a drag completes this line.
    if (highlightGlow) {
      final glowPaint = Paint()
        ..color = GridPopColors.clearGlow.withValues(alpha: 0.92 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, outer.width * 0.08);
      canvas.drawRRect(rrect, glowPaint);
    }

    // High-contrast accessible pattern overlay (never rely solely on hue).
    if (colorBlindPatterns) {
      _drawPattern(canvas, faceRect, colorIndex % 8, opacity);
    }
  }

  /// Draws a subtle empty cell socket inside [rect].
  static void drawEmptyCell(
    Canvas canvas,
    Rect rect, {
    bool highlight = false,
  }) {
    final inset = rect.width * 0.045;
    final cell = rect.deflate(inset);
    final radius = Radius.circular(cell.width * 0.18);
    final rrect = RRect.fromRectAndRadius(cell, radius);
    final paint = Paint()
      ..color = highlight
          ? GridPopColors.cellEmptyHighlight
          : GridPopColors.cellEmpty;
    canvas.drawRRect(rrect, paint);
  }

  /// Draws a ghost preview cell when dragging a piece over a valid board spot.
  static void drawGhostCell(
    Canvas canvas,
    Rect rect,
    int colorIndex, {
    required bool colorBlindPatterns,
  }) {
    drawBlock(
      canvas,
      rect,
      colorIndex,
      colorBlindPatterns: colorBlindPatterns,
      opacity: 0.42,
    );
    final borderRect = rect.deflate(rect.width * 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        borderRect,
        Radius.circular(borderRect.width * 0.19),
      ),
      Paint()
        ..color = GridPopColors.baseAt(colorIndex).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  static void _drawPattern(
    Canvas canvas,
    Rect rect,
    int index,
    double opacity,
  ) {
    final c = rect.center;
    final s = rect.width * 0.24;
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.88 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, rect.width * 0.075)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = Colors.white.withValues(alpha: 0.88 * opacity)
      ..style = PaintingStyle.fill;

    switch (index) {
      case 0: // Solid circle dot
        canvas.drawCircle(c, s * 0.72, fill);
      case 1: // Diagonal stripes
        canvas.drawLine(
          Offset(c.dx - s, c.dy + s * 0.3),
          Offset(c.dx + s * 0.3, c.dy - s),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx - s * 0.3, c.dy + s),
          Offset(c.dx + s, c.dy - s * 0.3),
          stroke,
        );
      case 2: // Diamond
        final path = Path()
          ..moveTo(c.dx, c.dy - s)
          ..lineTo(c.dx + s, c.dy)
          ..lineTo(c.dx, c.dy + s)
          ..lineTo(c.dx - s, c.dy)
          ..close();
        canvas.drawPath(path, stroke);
      case 3: // Plus / cross
        canvas.drawLine(
          Offset(c.dx - s * 0.9, c.dy),
          Offset(c.dx + s * 0.9, c.dy),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx, c.dy - s * 0.9),
          Offset(c.dx, c.dy + s * 0.9),
          stroke,
        );
      case 4: // Hollow ring
        canvas.drawCircle(c, s * 0.82, stroke);
      case 5: // Two horizontal bars
        canvas.drawLine(
          Offset(c.dx - s, c.dy - s * 0.42),
          Offset(c.dx + s, c.dy - s * 0.42),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx - s, c.dy + s * 0.42),
          Offset(c.dx + s, c.dy + s * 0.42),
          stroke,
        );
      case 6: // Upward triangle
        final path = Path()
          ..moveTo(c.dx, c.dy - s * 0.9)
          ..lineTo(c.dx + s * 0.95, c.dy + s * 0.75)
          ..lineTo(c.dx - s * 0.95, c.dy + s * 0.75)
          ..close();
        canvas.drawPath(path, stroke);
      case 7: // Square
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s * 1.45, height: s * 1.45),
          stroke,
        );
    }
  }
}
