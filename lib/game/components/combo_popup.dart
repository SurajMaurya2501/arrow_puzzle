import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/painting.dart'
    show FontWeight, LinearGradient, Shadow, TextDirection, TextPainter, TextSpan, TextStyle;

import '../../theme/palette.dart';

/// Resolved visual styling for a Candy Crush–style combo callout tier.
class ComboCalloutSpec {
  final String title;
  final String praise;
  final Color primaryColor;
  final Color secondaryColor;
  final Color glowColor;
  final int sparkCount;
  final double scaleBoost;
  final bool useGradient;

  const ComboCalloutSpec({
    required this.title,
    required this.praise,
    required this.primaryColor,
    required this.secondaryColor,
    required this.glowColor,
    required this.sparkCount,
    required this.scaleBoost,
    this.useGradient = false,
  });

  /// Maps a chain count (`combo >= 2`) to its escalating praise tier, adapting
  /// contrast cleanly for both dark and light [ArrowPalette] themes.
  static ComboCalloutSpec forCombo(int combo, ArrowPalette palette) {
    final isDark = palette.isDark;
    if (combo >= 10) {
      return ComboCalloutSpec(
        title: 'COMBO x10+',
        praise: 'UNSTOPPABLE!',
        primaryColor: isDark ? const Color(0xFFFFD166) : const Color(0xFFD97706),
        secondaryColor: isDark ? const Color(0xFFC084FC) : const Color(0xFF7C3AED),
        glowColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFF9333EA),
        sparkCount: 6,
        scaleBoost: 1.24,
        useGradient: true,
      );
    }
    if (combo >= 7) {
      return ComboCalloutSpec(
        title: 'COMBO x$combo',
        praise: 'Brilliant!',
        primaryColor: isDark ? const Color(0xFFD8B4FE) : const Color(0xFF7C3AED),
        secondaryColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
        glowColor: isDark ? const Color(0xFFC084FC) : const Color(0xFF8B5CF6),
        sparkCount: 5,
        scaleBoost: 1.18,
        useGradient: true,
      );
    }
    if (combo >= 5) {
      return ComboCalloutSpec(
        title: 'COMBO x$combo',
        praise: 'Awesome!',
        primaryColor: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
        secondaryColor: isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706),
        glowColor: isDark ? const Color(0xFFF59E0B) : const Color(0xFFF59E0B),
        sparkCount: 4,
        scaleBoost: 1.12,
      );
    }
    if (combo == 4) {
      return ComboCalloutSpec(
        title: 'COMBO x4',
        praise: 'Great!',
        primaryColor: isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
        secondaryColor: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488),
        glowColor: const Color(0xFF2DD4BF),
        sparkCount: 0,
        scaleBoost: 1.06,
      );
    }
    if (combo == 3) {
      return ComboCalloutSpec(
        title: 'COMBO x3',
        praise: 'Good!',
        primaryColor: isDark ? const Color(0xFF67E8F9) : const Color(0xFF0891B2),
        secondaryColor: isDark ? const Color(0xFF22D3EE) : const Color(0xFF06B6D4),
        glowColor: const Color(0xFF22D3EE),
        sparkCount: 0,
        scaleBoost: 1.02,
      );
    }
    return ComboCalloutSpec(
      title: 'COMBO x2',
      praise: 'Nice!',
      primaryColor: isDark ? const Color(0xFFE0F7FA) : const Color(0xFF0E7490),
      secondaryColor: isDark ? const Color(0xFF67E8F9) : const Color(0xFF0891B2),
      glowColor: isDark ? const Color(0xFF67E8F9) : const Color(0xFF06B6D4),
      sparkCount: 0,
      scaleBoost: 0.98,
    );
  }
}

/// Lightweight pooled Flame component displaying a Candy Crush–style floating
/// combo badge + praise callout with zero Flutter widget rebuilds.
class ComboPopupComponent extends PositionComponent {
  static const double totalDuration = 0.85;
  static const double floatDistance = 38.0;

  double _age = 0.0;
  bool _active = false;
  Vector2 _startPos = Vector2.zero();
  ComboCalloutSpec? _spec;
  ArrowPalette _palette = ArrowPalette.obsidianFlow;
  double _rotationBias = 0.0;

  final TextPainter _titlePainter = TextPainter(textDirection: TextDirection.ltr);
  final TextPainter _praisePainter = TextPainter(textDirection: TextDirection.ltr);
  final Paint _sparkPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;

  /// Optional callback invoked when the animation completes so the owner can
  /// return this component to a small object pool.
  final void Function(ComboPopupComponent component)? onComplete;

  ComboPopupComponent({this.onComplete}) : super(priority: 40);

  bool get isActive => _active;

  /// Configures and activates this popup for reuse without allocating a new
  /// component instance.
  void reset({
    required Vector2 spawnPosition,
    required int combo,
    required ArrowPalette palette,
    required double boardWidth,
    required Rect boardRect,
  }) {
    _age = 0.0;
    _active = true;
    _palette = palette;
    _spec = ComboCalloutSpec.forCombo(combo, palette);
    _rotationBias = ((combo % 3) - 1) * 0.045;

    final spec = _spec!;
    final isDark = palette.isDark;
    final outlineColor = isDark ? const Color(0xCC0B0D10) : const Color(0xCCF7F5F0);

    final titleSize = (combo >= 10 ? 13.5 : (combo >= 5 ? 12.5 : 11.5))
        .clamp(11.0, 14.0);
    final praiseSize = (combo >= 10 ? 22.0 : (combo >= 7 ? 20.0 : (combo >= 5 ? 19.0 : 17.0)))
        .clamp(16.0, 23.0);

    _titlePainter.text = TextSpan(
      text: spec.title,
      style: TextStyle(
        color: isDark
            ? const Color(0xFFFFFFFF).withValues(alpha: 0.92)
            : palette.ink.withValues(alpha: 0.88),
        fontSize: titleSize,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        shadows: [
          Shadow(color: outlineColor, blurRadius: 4, offset: const Offset(0, 1.5)),
        ],
      ),
    );
    _titlePainter.layout();

    _praisePainter.text = TextSpan(
      text: spec.praise,
      style: TextStyle(
        color: spec.useGradient ? const Color(0xFFFFFFFF) : spec.primaryColor,
        fontSize: praiseSize,
        fontWeight: FontWeight.w900,
        letterSpacing: combo >= 10 ? 0.8 : 0.2,
        shadows: [
          Shadow(color: outlineColor, blurRadius: 6, offset: const Offset(0, 2)),
          Shadow(
            color: spec.glowColor.withValues(alpha: isDark ? 0.55 : 0.28),
            blurRadius: combo >= 5 ? 12 : 6,
          ),
        ],
      ),
    );
    _praisePainter.layout();

    // Clamp spawn safely inside board bounds (accounting for peak 1.22x scale
    // and upward float of -38px) so text never clips off-screen or under HUD.
    final halfTextW =
        math.max(_titlePainter.width, _praisePainter.width) * 0.62 + 16.0;
    final minX = boardRect.left + math.min(halfTextW, boardWidth * 0.48);
    final maxX = boardRect.right - math.min(halfTextW, boardWidth * 0.48);
    final clampedX = maxX >= minX
        ? spawnPosition.x.clamp(minX, maxX)
        : boardRect.center.dx;

    final minY = boardRect.top + floatDistance + 22.0;
    final maxY = boardRect.bottom - 26.0;
    final clampedY = maxY >= minY
        ? spawnPosition.y.clamp(minY, maxY)
        : boardRect.center.dy;

    _startPos = Vector2(clampedX, clampedY);
    position.setFrom(_startPos);
  }

  @override
  void update(double dt) {
    if (!_active) return;
    _age += dt;
    if (_age >= totalDuration) {
      _active = false;
      onComplete?.call(this);
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    if (!_active || _spec == null) return;
    final spec = _spec!;
    final t = (_age / totalDuration).clamp(0.0, 1.0);

    // Pop-in scale: 0.5 -> 1.22 -> 1.0
    final double baseScale;
    if (t < 0.14) {
      final p = Curves.easeOutCubic.transform(t / 0.14);
      baseScale = 0.5 + (1.22 - 0.5) * p;
    } else if (t < 0.28) {
      final p = Curves.easeInOutCubic.transform((t - 0.14) / 0.14);
      baseScale = 1.22 + (1.0 - 1.22) * p;
    } else {
      baseScale = 1.0;
    }
    final finalScale = baseScale * spec.scaleBoost;

    // Smooth upward float (-38px).
    final floatOffset = -floatDistance * Curves.easeOutCubic.transform(t);

    // Smooth fade-out after holding crisp opacity until ~60% of duration.
    final double opacity;
    if (t < 0.60) {
      opacity = 1.0;
    } else {
      opacity = (1.0 - (t - 0.60) / 0.40).clamp(0.0, 1.0);
    }
    if (opacity <= 0.01) return;

    canvas.save();
    canvas.translate(0, floatOffset);
    canvas.rotate(_rotationBias * (1.0 - t * 0.4));
    canvas.scale(finalScale, finalScale);

    // Soft radial aura behind 5x+ praise callouts.
    if (spec.sparkCount > 0) {
      final auraAlpha = (opacity * (_palette.isDark ? 0.22 : 0.14)).clamp(0.0, 1.0);
      _glowPaint
        ..color = spec.glowColor.withValues(alpha: auraAlpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: _praisePainter.width * 1.15,
          height: _praisePainter.height * 1.65,
        ),
        _glowPaint,
      );
      _glowPaint.maskFilter = null;
    }

    // Tiny vector spark/star ticks bursting around 5x+ praise text.
    if (spec.sparkCount > 0) {
      final sparkProgress = (t / 0.65).clamp(0.0, 1.0);
      final sparkFade = (1.0 - sparkProgress) * opacity;
      if (sparkFade > 0.02) {
        final rx = _praisePainter.width * 0.56;
        final ry = _praisePainter.height * 0.72;
        final reach = 6.0 + 18.0 * Curves.easeOutCubic.transform(sparkProgress);
        final tickLen = 4.5 + 3.5 * (1.0 - sparkProgress);

        _sparkPaint.strokeWidth = 2.0;
        for (var i = 0; i < spec.sparkCount; i++) {
          final angle = (i / spec.sparkCount) * math.pi * 2 + 0.35;
          final cosA = math.cos(angle);
          final sinA = math.sin(angle);
          final innerX = cosA * (rx * 0.72 + reach * 0.45);
          final innerY = sinA * (ry * 0.72 + reach * 0.45);
          final outerX = cosA * (rx * 0.72 + reach * 0.45 + tickLen);
          final outerY = sinA * (ry * 0.72 + reach * 0.45 + tickLen);

          _sparkPaint.color = (i.isEven ? spec.primaryColor : spec.secondaryColor)
              .withValues(alpha: sparkFade);
          canvas.drawLine(
            Offset(innerX, innerY),
            Offset(outerX, outerY),
            _sparkPaint,
          );
        }
      }
    }

    final titleOffset = Offset(
      -_titlePainter.width * 0.5,
      -_praisePainter.height * 0.52 - _titlePainter.height * 0.68,
    );
    final praiseOffset = Offset(
      -_praisePainter.width * 0.5,
      -_praisePainter.height * 0.25,
    );

    if (opacity < 0.999) {
      final layerBounds = Rect.fromCenter(
        center: Offset.zero,
        width: math.max(_titlePainter.width, _praisePainter.width) + 64,
        height: _titlePainter.height + _praisePainter.height + 64,
      );
      canvas.saveLayer(
        layerBounds,
        Paint()..color = Color.fromARGB((opacity * 255).round().clamp(0, 255), 255, 255, 255),
      );
      _paintTexts(canvas, titleOffset, praiseOffset, spec);
      canvas.restore();
    } else {
      _paintTexts(canvas, titleOffset, praiseOffset, spec);
    }

    canvas.restore();
  }

  void _paintTexts(
    Canvas canvas,
    Offset titleOffset,
    Offset praiseOffset,
    ComboCalloutSpec spec,
  ) {
    _titlePainter.paint(canvas, titleOffset);

    if (spec.useGradient) {
      final bounds = Rect.fromLTWH(
        praiseOffset.dx,
        praiseOffset.dy,
        _praisePainter.width,
        _praisePainter.height,
      );
      final gradientPaint = Paint()
        ..shader = LinearGradient(
          colors: [spec.primaryColor, spec.secondaryColor],
        ).createShader(bounds);
      canvas.saveLayer(bounds.inflate(8), Paint());
      _praisePainter.paint(canvas, praiseOffset);
      gradientPaint.blendMode = BlendMode.srcIn;
      canvas.drawRect(bounds.inflate(8), gradientPaint);
      canvas.restore();
    } else {
      _praisePainter.paint(canvas, praiseOffset);
    }
  }
}
