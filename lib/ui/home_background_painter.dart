import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/palette.dart';

enum _FlowAxis { right, left, up, down }

enum _ArrowTint { primary, keyTeal, lockBlue, pivotAmber }

class _FlowArrowSpec {
  final _FlowAxis axis;
  final _ArrowTint tint;
  final double lane; // normalized cross-axis position (0..1)
  final double phase; // normalized starting position (0..1)
  final double speed; // logical pixels / second
  final double length; // logical pixels
  final double strokeWidth;
  final double opacity;
  final double trailMultiplier;
  final double wobbleAmp;
  final double wobbleFreq;

  const _FlowArrowSpec({
    required this.axis,
    required this.tint,
    required this.lane,
    required this.phase,
    required this.speed,
    required this.length,
    required this.strokeWidth,
    required this.opacity,
    required this.trailMultiplier,
    required this.wobbleAmp,
    required this.wobbleFreq,
  });
}

/// Rive-style live motion canvas rendered entirely via `CustomPainter` with
/// zero per-frame widget rebuilds and cached paints/paths.
class HomeBackgroundPainter extends CustomPainter {
  final ValueListenable<double> timeNotifier;
  final ValueListenable<double> boostNotifier;
  final ArrowPalette palette;

  final Paint _dotPaint = Paint()..style = PaintingStyle.fill;
  final Paint _arrowPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _trailPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;
  final Path _headPath = Path();

  static final List<_FlowArrowSpec> _arrows = _buildSpecs();

  HomeBackgroundPainter({
    required this.timeNotifier,
    required this.boostNotifier,
    required this.palette,
  }) : super(repaint: Listenable.merge([timeNotifier, boostNotifier]));

  static List<_FlowArrowSpec> _buildSpecs() {
    final rng = math.Random(42019);
    final specs = <_FlowArrowSpec>[];

    // 22 arrows across 3 parallax depth planes (9 far, 8 mid, 5 near).
    for (var i = 0; i < 22; i++) {
      final layer = i < 9 ? 0 : (i < 17 ? 1 : 2);
      final axis = _FlowAxis.values[(i + (layer == 1 ? 1 : 0)) % 4];

      final _ArrowTint tint;
      if (i % 7 == 2) {
        tint = _ArrowTint.keyTeal;
      } else if (i % 9 == 5) {
        tint = _ArrowTint.lockBlue;
      } else if (i % 11 == 8) {
        tint = _ArrowTint.pivotAmber;
      } else {
        tint = _ArrowTint.primary;
      }

      final baseSpeed = switch (layer) {
        0 => 18.0 + rng.nextDouble() * 14.0,
        1 => 34.0 + rng.nextDouble() * 20.0,
        _ => 56.0 + rng.nextDouble() * 26.0,
      };
      final length = switch (layer) {
        0 => 16.0 + rng.nextDouble() * 8.0,
        1 => 24.0 + rng.nextDouble() * 10.0,
        _ => 32.0 + rng.nextDouble() * 10.0,
      };
      final strokeWidth = switch (layer) {
        0 => 1.8 + rng.nextDouble() * 0.5,
        1 => 2.5 + rng.nextDouble() * 0.6,
        _ => 3.2 + rng.nextDouble() * 0.7,
      };
      final opacity = switch (layer) {
        0 => 0.06 + rng.nextDouble() * 0.04,
        1 => 0.10 + rng.nextDouble() * 0.05,
        _ => 0.15 + rng.nextDouble() * 0.07,
      };
      final trailMultiplier = switch (layer) {
        0 => 1.6,
        1 => 2.3,
        _ => 3.0,
      };

      // Keep lanes distributed cleanly across the viewport with subtle jitter.
      final slot = (i + 0.5) / 22.0;
      final lane = (slot + (rng.nextDouble() - 0.5) * 0.06).clamp(0.05, 0.95);

      specs.add(
        _FlowArrowSpec(
          axis: axis,
          tint: tint,
          lane: lane,
          phase: rng.nextDouble(),
          speed: baseSpeed,
          length: length,
          strokeWidth: strokeWidth,
          opacity: opacity,
          trailMultiplier: trailMultiplier,
          wobbleAmp: 0.01 + rng.nextDouble() * 0.025,
          wobbleFreq: 0.4 + rng.nextDouble() * 0.5,
        ),
      );
    }
    return specs;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = timeNotifier.value;
    final boost = boostNotifier.value;
    final bg = palette.background;
    canvas.drawRect(Offset.zero & size, _glowPaint..color = bg);

    _drawAmbientGlow(canvas, size, t, boost);
    _drawBreathingDotGrid(canvas, size, t);
    _drawFlowArrows(canvas, size, t, boost);
  }

  void _drawAmbientGlow(Canvas canvas, Size size, double t, double boost) {
    final centerX = size.width * 0.5 + math.sin(t * 0.28) * 18.0;
    final centerY = size.height * 0.37 + math.cos(t * 0.21) * 14.0;
    final radius = math.min(size.width, size.height) * 0.62;
    final pulse = 0.5 + 0.5 * math.sin(t * 0.65);
    final alphaBase = palette.isDark ? 0.09 : 0.065;
    final glowAlpha = alphaBase + pulse * 0.04 + boost * 0.04;

    final rect = Rect.fromCircle(
      center: Offset(centerX, centerY),
      radius: radius,
    );
    _glowPaint.shader = RadialGradient(
      colors: [
        palette.accent.withValues(alpha: glowAlpha),
        palette.accent.withValues(alpha: glowAlpha * 0.32),
        palette.accent.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.46, 1.0],
    ).createShader(rect);
    canvas.drawCircle(Offset(centerX, centerY), radius, _glowPaint);
    _glowPaint.shader = null;
  }

  void _drawBreathingDotGrid(Canvas canvas, Size size, double t) {
    const spacing = 36.0;
    final driftX = (t * 4.5) % spacing;
    final driftY = (t * 2.2) % spacing;
    final baseAlpha = palette.isDark ? 0.20 : 0.34;
    final dotColor = palette.gridDot;

    final cols = (size.width / spacing).ceil() + 2;
    final rows = (size.height / spacing).ceil() + 2;

    for (var r = -1; r < rows; r++) {
      final y = r * spacing + driftY;
      for (var c = -1; c < cols; c++) {
        final x = c * spacing + driftX;
        final wave = 0.5 + 0.5 * math.sin(t * 1.15 + r * 0.45 + c * 0.35);
        final alpha = baseAlpha + wave * (palette.isDark ? 0.16 : 0.18);
        _dotPaint.color = dotColor.withValues(alpha: alpha);
        canvas.drawCircle(Offset(x, y), 1.2 + wave * 0.45, _dotPaint);
      }
    }
  }

  void _drawFlowArrows(Canvas canvas, Size size, double t, double boost) {
    final margin = 120.0;
    final speedBoost = 1.0 + boost * 3.8;

    for (final spec in _arrows) {
      final color = _resolveTint(spec.tint);
      final breath = 1.0 + math.sin(t * spec.wobbleFreq + spec.phase * 6.28318) * spec.wobbleAmp;
      final baseAlpha = (spec.opacity * (1.0 - boost * 0.25)).clamp(0.0, 1.0);
      final halfLen = spec.length * 0.5;
      final headBack = halfLen - spec.length * 0.34;
      final headSpread = spec.length * 0.30;
      final trailLen = spec.length * spec.trailMultiplier * (1.0 + boost * 0.9);

      final isHorizontal = spec.axis == _FlowAxis.right || spec.axis == _FlowAxis.left;
      final span = (isHorizontal ? size.width : size.height) + margin * 2;
      final travel = ((spec.phase * span) + t * spec.speed * speedBoost) % span;

      final double cx;
      final double cy;
      final double angle;

      switch (spec.axis) {
        case _FlowAxis.right:
          cx = -margin + travel;
          cy = spec.lane * size.height;
          angle = 0.0;
        case _FlowAxis.left:
          cx = size.width + margin - travel;
          cy = spec.lane * size.height;
          angle = math.pi;
        case _FlowAxis.down:
          cx = spec.lane * size.width;
          cy = -margin + travel;
          angle = math.pi * 0.5;
        case _FlowAxis.up:
          cx = spec.lane * size.width;
          cy = size.height + margin - travel;
          angle = -math.pi * 0.5;
      }

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(angle);
      if (breath != 1.0) {
        canvas.scale(breath, breath);
      }

      // Soft dual-segment organic trail fading behind the arrow shaft.
      _trailPaint
        ..color = color.withValues(alpha: baseAlpha * 0.42)
        ..strokeWidth = spec.strokeWidth * 0.85;
      canvas.drawLine(
        Offset(-halfLen - trailLen * 0.55, 0),
        Offset(-halfLen - 2.0, 0),
        _trailPaint,
      );

      _trailPaint
        ..color = color.withValues(alpha: baseAlpha * 0.18)
        ..strokeWidth = spec.strokeWidth * 0.52;
      canvas.drawLine(
        Offset(-halfLen - trailLen, 0),
        Offset(-halfLen - trailLen * 0.42, 0),
        _trailPaint,
      );

      // Rounded vector arrow shaft + chevron head matching gameplay geometry.
      _arrowPaint
        ..color = color.withValues(alpha: baseAlpha)
        ..strokeWidth = spec.strokeWidth;
      canvas.drawLine(Offset(-halfLen, 0), Offset(halfLen, 0), _arrowPaint);

      _headPath
        ..reset()
        ..moveTo(headBack, -headSpread)
        ..lineTo(halfLen, 0)
        ..lineTo(headBack, headSpread);
      canvas.drawPath(_headPath, _arrowPaint);

      canvas.restore();
    }
  }

  Color _resolveTint(_ArrowTint tint) {
    return switch (tint) {
      _ArrowTint.primary => palette.ink,
      _ArrowTint.keyTeal => palette.accent,
      _ArrowTint.lockBlue => palette.pivot,
      _ArrowTint.pivotAmber => palette.keyLockColors.first,
    };
  }

  @override
  bool shouldRepaint(covariant HomeBackgroundPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.timeNotifier != timeNotifier ||
        oldDelegate.boostNotifier != boostNotifier;
  }
}
