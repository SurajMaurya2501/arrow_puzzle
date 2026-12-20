import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

class _Spark {
  double x;
  double y;
  double vx;
  double vy;
  double radius;
  double life;
  double maxLife;
  Color color;

  _Spark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.maxLife,
    required this.color,
  }) : life = 0;
}

/// Minimalist dot/spark burst rendered directly on the Flame Canvas.
///
/// Pre-allocates all particles on mount and removes itself once finished.
class ParticleBurstComponent extends PositionComponent {
  final List<_Spark> _sparks = [];
  final Paint _paint = Paint()..style = PaintingStyle.fill;
  final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  final bool showRing;
  final Color ringColor;
  final double ringMaxRadius;
  final double ringDuration;
  double _elapsed = 0;
  double _maxLifetime = 0.45;

  ParticleBurstComponent({
    required Vector2 origin,
    required Color color,
    int count = 10,
    double speedMin = 45,
    double speedMax = 145,
    double radiusMin = 2.0,
    double radiusMax = 4.2,
    double lifeMin = 0.25,
    double lifeMax = 0.48,
    double? directionalAngle,
    double spreadRadians = math.pi * 2,
    List<Color>? paletteColors,
    this.showRing = false,
    this.ringMaxRadius = 38,
    this.ringDuration = 0.34,
    math.Random? random,
  }) : ringColor = color,
       super(position: origin.clone(), anchor: Anchor.center, priority: 30) {
    final rng = random ?? math.Random();
    _maxLifetime = showRing ? ringDuration : 0;

    for (var i = 0; i < count; i++) {
      final angle = directionalAngle != null
          ? directionalAngle + (rng.nextDouble() - 0.5) * spreadRadians
          : rng.nextDouble() * math.pi * 2;
      final speed = speedMin + rng.nextDouble() * (speedMax - speedMin);
      final maxLife = lifeMin + rng.nextDouble() * (lifeMax - lifeMin);
      if (maxLife > _maxLifetime) _maxLifetime = maxLife;

      final sparkColor = paletteColors != null && paletteColors.isNotEmpty
          ? paletteColors[rng.nextInt(paletteColors.length)]
          : color;

      _sparks.add(
        _Spark(
          x: 0,
          y: 0,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          radius: radiusMin + rng.nextDouble() * (radiusMax - radiusMin),
          maxLife: maxLife,
          color: sparkColor,
        ),
      );
    }
  }

  /// Expanding minimalist ring + subtle sparks for Key unlock feedback.
  factory ParticleBurstComponent.unlockPulse({
    required Vector2 origin,
    required Color color,
    required double cellSize,
  }) {
    return ParticleBurstComponent(
      origin: origin,
      color: color,
      count: 10,
      speedMin: cellSize * 0.7,
      speedMax: cellSize * 1.9,
      radiusMin: 2.0,
      radiusMax: 3.8,
      lifeMin: 0.28,
      lifeMax: 0.45,
      showRing: true,
      ringMaxRadius: cellSize * 0.72,
      ringDuration: 0.38,
    );
  }

  /// Clean radial celebration burst when a level is cleared.
  factory ParticleBurstComponent.levelClear({
    required Vector2 origin,
    required List<Color> colors,
    required double boardSize,
  }) {
    return ParticleBurstComponent(
      origin: origin,
      color: colors.first,
      paletteColors: colors,
      count: 38,
      speedMin: boardSize * 0.26,
      speedMax: boardSize * 0.85,
      radiusMin: 2.8,
      radiusMax: 6.2,
      lifeMin: 0.55,
      lifeMax: 0.98,
      showRing: true,
      ringMaxRadius: boardSize * 0.48,
      ringDuration: 0.56,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= _maxLifetime) {
      removeFromParent();
      return;
    }

    final drag = math.pow(0.08, dt).toDouble();
    for (final s in _sparks) {
      if (s.life >= s.maxLife) continue;
      s.life += dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.vx *= drag;
      s.vy *= drag;
    }
  }

  @override
  void render(Canvas canvas) {
    if (showRing && _elapsed < ringDuration) {
      final t = (_elapsed / ringDuration).clamp(0.0, 1.0);
      final eased = 1.0 - math.pow(1.0 - t, 3).toDouble();
      final alpha = (1.0 - t).clamp(0.0, 1.0) * 0.55;
      _ringPaint
        ..color = ringColor.withValues(alpha: alpha)
        ..strokeWidth = (1.0 - t) * 3.0 + 1.0;
      canvas.drawCircle(Offset.zero, ringMaxRadius * eased, _ringPaint);
    }

    for (final s in _sparks) {
      if (s.life >= s.maxLife) continue;
      final t = (s.life / s.maxLife).clamp(0.0, 1.0);
      final alpha = (1.0 - t) * (1.0 - t);
      final r = s.radius * (1.0 - t * 0.45);
      _paint.color = s.color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(s.x, s.y), r, _paint);
    }
  }
}
