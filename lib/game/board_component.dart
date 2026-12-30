import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../core/core.dart';
import '../theme/block_painter.dart';
import '../theme/gridpop_theme.dart';

/// Active drag preview projected onto the 8x8 board.
class DragPreviewState {
  const DragPreviewState({
    required this.piece,
    required this.row,
    required this.col,
    required this.lineClears,
  });

  final Piece piece;
  final int row;
  final int col;
  final LineClearResult lineClears;
}

/// Flame component responsible for rendering the 8x8 ceramic GridPop board,
/// placed tiles, ghost preview, line-clear highlight glow, tutorial target
/// pulse, and snappy placement/clear animations.
class BoardComponent extends PositionComponent {
  Board _board = Board.empty();
  bool _colorBlindPatterns = false;
  DragPreviewState? _preview;
  Piece? _tutorialPiece;
  int? _tutorialRow;
  int? _tutorialCol;

  // Lightweight per-cell pop-in timers (0 = settled).
  final List<double> _cellPopTimers = List<double>.filled(Board.cellCount, 0);

  // Brief line-clear golden flash overlay.
  int _flashMask = 0;
  double _flashTimer = 0;
  static const double _flashDuration = 0.28;

  // Gentle screen shake on multi-line clears or board clears.
  double _shakeTimer = 0;
  double _shakeIntensity = 0;

  // Continuous pulse clock for tutorial target glow.
  double _clock = 0;

  // Geometry derived on resize.
  double cellSize = 40;
  double boardPadding = 8;
  Rect boardRect = Rect.zero;

  void updateLayout(Vector2 viewportSize) {
    final maxSide = math.min(viewportSize.x, viewportSize.y);
    final pad = math.max(8.0, maxSide * 0.025);
    final innerSide = maxSide - pad * 2;
    cellSize = innerSide / Board.size;
    boardPadding = pad;
    final left = (viewportSize.x - maxSide) / 2;
    final top = (viewportSize.y - maxSide) / 2;
    boardRect = Rect.fromLTWH(left + pad, top + pad, innerSide, innerSide);
    position = Vector2(left, top);
    size = Vector2(maxSide, maxSide);
  }

  void setState({
    required Board board,
    required bool colorBlindPatterns,
    required DragPreviewState? preview,
    Piece? tutorialPiece,
    int? tutorialRow,
    int? tutorialCol,
  }) {
    _board = board;
    _colorBlindPatterns = colorBlindPatterns;
    _preview = preview;
    _tutorialPiece = tutorialPiece;
    _tutorialRow = tutorialRow;
    _tutorialCol = tutorialCol;
  }

  void triggerPlacePop(Piece piece, int row, int col) {
    for (final (dr, dc) in piece.cells) {
      final idx = (row + dr) * Board.size + (col + dc);
      if (idx >= 0 && idx < Board.cellCount) {
        _cellPopTimers[idx] = 0.16;
      }
    }
  }

  void triggerClearFlash(int mask, {required double shake}) {
    _flashMask |= mask;
    _flashTimer = _flashDuration;
    if (shake > 0) {
      _shakeIntensity = shake;
      _shakeTimer = 0.22;
    }
  }

  Offset cellCenter(int row, int col) => Offset(
    boardRect.left + (col + 0.5) * cellSize,
    boardRect.top + (row + 0.5) * cellSize,
  );

  Offset get centerPoint => boardRect.center;

  Rect _cellRect(int row, int col) => Rect.fromLTWH(
    boardRect.left + col * cellSize,
    boardRect.top + row * cellSize,
    cellSize,
    cellSize,
  );

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;

    for (var i = 0; i < _cellPopTimers.length; i++) {
      if (_cellPopTimers[i] > 0) {
        _cellPopTimers[i] = math.max(0, _cellPopTimers[i] - dt);
      }
    }

    if (_flashTimer > 0) {
      _flashTimer = math.max(0, _flashTimer - dt);
      if (_flashTimer == 0) _flashMask = 0;
    }

    if (_shakeTimer > 0) {
      _shakeTimer = math.max(0, _shakeTimer - dt);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (boardRect.isEmpty) return;

    canvas.save();
    if (_shakeTimer > 0) {
      final decay = _shakeTimer / 0.22;
      final dx = math.sin(_clock * 65) * _shakeIntensity * decay;
      final dy = math.cos(_clock * 55) * _shakeIntensity * decay * 0.6;
      canvas.translate(dx, dy);
    }

    // Outer ceramic board frame with soft drop lip.
    final frameRect = boardRect.inflate(boardPadding);
    final frameRadius = Radius.circular(math.max(14.0, boardPadding * 2.0));
    final lipRect = frameRect.shift(const Offset(0, 4));
    canvas.drawRRect(
      RRect.fromRectAndRadius(lipRect, frameRadius),
      Paint()..color = GridPopColors.boardInner,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(frameRect, frameRadius),
      Paint()..color = GridPopColors.boardFrame,
    );

    final preview = _preview;
    final clearMask = preview?.lineClears.clearMask ?? 0;

    // 1. Empty recessed cells + gentle checkerboard tint for quick spatial reading.
    for (var r = 0; r < Board.size; r++) {
      for (var c = 0; c < Board.size; c++) {
        BlockPainter.drawEmptyCell(
          canvas,
          _cellRect(r, c),
          highlight: ((r + c) & 1) == 0,
        );
      }
    }

    // 2. Tutorial guided target pulse (if active).
    if (_tutorialPiece != null &&
        _tutorialRow != null &&
        _tutorialCol != null) {
      final pulse = 0.45 + 0.35 * math.sin(_clock * 6.0);
      for (final (dr, dc) in _tutorialPiece!.cells) {
        final rr = _tutorialRow! + dr;
        final cc = _tutorialCol! + dc;
        if (rr < 0 || rr >= Board.size || cc < 0 || cc >= Board.size) continue;
        final rect = _cellRect(rr, cc).deflate(cellSize * 0.06);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(cellSize * 0.18)),
          Paint()
            ..color = GridPopColors.primary.withValues(alpha: pulse * 0.35),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(cellSize * 0.18)),
          Paint()
            ..color = GridPopColors.primary.withValues(alpha: pulse)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
      }
    }

    // 3. Placed blocks with optional line-clear highlight halo.
    for (var r = 0; r < Board.size; r++) {
      for (var c = 0; c < Board.size; c++) {
        final idx = r * Board.size + c;
        if (!_board.isOccupied(r, c)) continue;
        final colorIndex = _board.colors[idx];
        var rect = _cellRect(r, c);
        final pop = _cellPopTimers[idx];
        if (pop > 0) {
          final p = 1.0 - (pop / 0.16);
          final scale = 0.72 + 0.28 * Curves.easeOutBack.transform(p);
          rect = Rect.fromCenter(
            center: rect.center,
            width: rect.width * scale,
            height: rect.height * scale,
          );
        }
        final willClear = (clearMask & (1 << idx)) != 0;
        BlockPainter.drawBlock(
          canvas,
          rect,
          colorIndex,
          colorBlindPatterns: _colorBlindPatterns,
          highlightGlow: willClear,
        );
      }
    }

    // 4. Drag ghost preview.
    if (preview != null) {
      for (final (dr, dc) in preview.piece.cells) {
        final rr = preview.row + dr;
        final cc = preview.col + dc;
        if (rr < 0 || rr >= Board.size || cc < 0 || cc >= Board.size) continue;
        final idx = rr * Board.size + cc;
        final willClear = (clearMask & (1 << idx)) != 0;
        BlockPainter.drawGhostCell(
          canvas,
          _cellRect(rr, cc),
          preview.piece.colorIndex,
          colorBlindPatterns: _colorBlindPatterns,
        );
        if (willClear) {
          final r = _cellRect(rr, cc).deflate(cellSize * 0.05);
          canvas.drawRRect(
            RRect.fromRectAndRadius(r, Radius.circular(cellSize * 0.19)),
            Paint()
              ..color = GridPopColors.clearGlow.withValues(alpha: 0.9)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4,
          );
        }
      }
    }

    // 5. Golden sheen on lines about to clear when hovering a valid drop.
    if (clearMask != 0) {
      final sheen = 0.18 + 0.08 * math.sin(_clock * 10);
      for (var r = 0; r < Board.size; r++) {
        for (var c = 0; c < Board.size; c++) {
          if ((clearMask & (1 << (r * Board.size + c))) != 0) {
            final rect = _cellRect(r, c).deflate(cellSize * 0.04);
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(cellSize * 0.18)),
              Paint()..color = GridPopColors.clearGlow.withValues(alpha: sheen),
            );
          }
        }
      }
    }

    // 6. Active line-clear flash overlay.
    if (_flashTimer > 0 && _flashMask != 0) {
      final alpha = (_flashTimer / _flashDuration) * 0.85;
      for (var r = 0; r < Board.size; r++) {
        for (var c = 0; c < Board.size; c++) {
          if ((_flashMask & (1 << (r * Board.size + c))) != 0) {
            final rect = _cellRect(r, c).deflate(cellSize * 0.03);
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(cellSize * 0.2)),
              Paint()..color = Colors.white.withValues(alpha: alpha),
            );
          }
        }
      }
    }

    canvas.restore();
  }
}
