import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../theme/gridpop_theme.dart';

class _Particle {
  _Particle({
    required this.pos,
    required this.vel,
    required this.size,
    required this.color,
    required this.life,
    required this.rotation,
    required this.rotSpeed,
  }) : maxLife = life;

  Offset pos;
  Offset vel;
  double size;
  Color color;
  double life;
  final double maxLife;
  double rotation;
  double rotSpeed;
}

class _FloatingText {
  _FloatingText({
    required this.text,
    required this.pos,
    required this.color,
    required this.fontSize,
    required this.life,
  }) : maxLife = life;

  final String text;
  Offset pos;
  final Color color;
  final double fontSize;
  double life;
  final double maxLife;
}

class _Shockwave {
  _Shockwave({
    required this.center,
    required this.maxRadius,
    required this.color,
    required this.life,
  }) : maxLife = life;

  final Offset center;
  final double maxRadius;
  final Color color;
  double life;
  final double maxLife;
}

/// Lightweight 60fps particle, shockwave, and floating combo/score popup layer.
class EffectsComponent extends Component {
  final math.Random _rng = math.Random();
  final List<_Particle> _particles = [];
  final List<_FloatingText> _texts = [];
  final List<_Shockwave> _waves = [];

  void spawnCellBurst(Offset center, double cellSize, int colorIndex) {
    final base = GridPopColors.baseAt(colorIndex);
    final light = GridPopColors.lightAt(colorIndex);
    for (var i = 0; i < 6; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = cellSize * (1.8 + _rng.nextDouble() * 3.8);
      _particles.add(
        _Particle(
          pos: center,
          vel: Offset(
            math.cos(angle) * speed,
            math.sin(angle) * speed - cellSize * 0.8,
          ),
          size: cellSize * (0.14 + _rng.nextDouble() * 0.16),
          color: i.isEven ? base : light,
          life: 0.42 + _rng.nextDouble() * 0.25,
          rotation: _rng.nextDouble() * math.pi,
          rotSpeed: (_rng.nextDouble() - 0.5) * 9,
        ),
      );
    }
  }

  void spawnFloatingText({
    required String text,
    required Offset position,
    required Color color,
    double fontSize = 22,
    double duration = 0.95,
  }) {
    _texts.add(
      _FloatingText(
        text: text,
        pos: position,
        color: color,
        fontSize: fontSize,
        life: duration,
      ),
    );
  }

  void spawnShockwave({
    required Offset center,
    required double maxRadius,
    required Color color,
    double duration = 0.55,
  }) {
    _waves.add(
      _Shockwave(
        center: center,
        maxRadius: maxRadius,
        color: color,
        life: duration,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    final gravity = 320.0;

    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
        continue;
      }
      p.vel = Offset(p.vel.dx * 0.96, p.vel.dy + gravity * dt);
      p.pos += p.vel * dt;
      p.rotation += p.rotSpeed * dt;
    }

    for (var i = _texts.length - 1; i >= 0; i--) {
      final t = _texts[i];
      t.life -= dt;
      if (t.life <= 0) {
        _texts.removeAt(i);
        continue;
      }
      t.pos += Offset(0, -46 * dt);
    }

    for (var i = _waves.length - 1; i >= 0; i--) {
      final w = _waves[i];
      w.life -= dt;
      if (w.life <= 0) {
        _waves.removeAt(i);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    for (final w in _waves) {
      final t = 1.0 - (w.life / w.maxLife).clamp(0.0, 1.0);
      final radius = w.maxRadius * Curves.easeOutCubic.transform(t);
      final alpha = (1.0 - t) * 0.7;
      canvas.drawCircle(
        w.center,
        radius,
        Paint()
          ..color = w.color.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0 * (1.0 - t * 0.7),
      );
    }

    for (final p in _particles) {
      final ratio = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(p.pos.dx, p.pos.dy);
      canvas.rotate(p.rotation);
      final s = p.size * (0.4 + 0.6 * ratio);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          Radius.circular(s * 0.24),
        ),
        Paint()..color = p.color.withValues(alpha: ratio),
      );
      canvas.restore();
    }

    for (final t in _texts) {
      final ratio = (t.life / t.maxLife).clamp(0.0, 1.0);
      final pop = ratio > 0.8 ? 1.0 + (ratio - 0.8) * 1.1 : 1.0;
      final painter = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            fontSize: t.fontSize * pop,
            fontWeight: FontWeight.w900,
            color: t.color.withValues(alpha: math.min(1.0, ratio * 1.8)),
            shadows: [
              Shadow(
                color: Colors.white.withValues(
                  alpha: math.min(0.95, ratio * 1.5),
                ),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(t.pos.dx - painter.width / 2, t.pos.dy - painter.height / 2),
      );
    }
  }
}
