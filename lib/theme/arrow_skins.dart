import 'package:flutter/material.dart';

import 'palette.dart';

/// Vector geometry style for standard/basic arrows on the Flame canvas
/// and in the Arrow Shop live `CustomPainter` preview.
enum ArrowShapeStyle {
  classic,
  chevron,
  rounded,
  doubleTip,
  origami,
  neonBar,
}

/// Pure-vector skin definition for standard/basic arrows.
///
/// Special mechanics (Key/Lock, Pivot, Deflector, and Twin) keep their
/// distinct signifiers and readability across every skin.
@immutable
class ArrowSkin {
  final String id;
  final String name;
  final int price;
  final String description;
  final Color primaryColor;
  final Color glowColor;
  final Color trailColor;
  final ArrowShapeStyle shapeStyle;

  const ArrowSkin({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.primaryColor,
    required this.glowColor,
    required this.trailColor,
    required this.shapeStyle,
  });

  bool get isFree => price <= 0;

  /// Resolves the arrow body color against the active [ArrowPalette].
  /// The free `Classic Slate` skin always adapts to the active theme.
  Color resolvePrimaryColor(ArrowPalette palette) {
    if (id == classicSlate.id) {
      return palette.ink;
    }
    // Keep strong readability on light themes for very pale accents.
    if (!palette.isDark && id == neonPulse.id) {
      return const Color(0xFF6D4AFF);
    }
    if (!palette.isDark && id == solarGold.id) {
      return const Color(0xFFB87814);
    }
    return primaryColor;
  }

  /// Resolves the subtle glow/spark color against the active [ArrowPalette].
  Color resolveGlowColor(ArrowPalette palette) {
    if (id == classicSlate.id) {
      return palette.accent;
    }
    return glowColor;
  }

  /// Resolves the exit comet trail color against the active [ArrowPalette].
  Color resolveTrailColor(ArrowPalette palette) {
    if (id == classicSlate.id) {
      return palette.ink;
    }
    return trailColor;
  }

  /// 1. Classic Slate (Free / Default)
  static const ArrowSkin classicSlate = ArrowSkin(
    id: 'classic_slate',
    name: 'Classic Slate',
    price: 0,
    description: 'Crisp minimalist arrow synced to your active theme.',
    primaryColor: Color(0xFFF2EFE9),
    glowColor: Color(0xFF58C4BD),
    trailColor: Color(0xFFF2EFE9),
    shapeStyle: ArrowShapeStyle.classic,
  );

  /// 2. Cyber Chevron (300 Coins)
  static const ArrowSkin cyberChevron = ArrowSkin(
    id: 'cyber_chevron',
    name: 'Cyber Chevron',
    price: 300,
    description: 'Sharp double-V chevron head with a sleek cyan trail.',
    primaryColor: Color(0xFF38BDF8),
    glowColor: Color(0xFF22D3EE),
    trailColor: Color(0xFF06B6D4),
    shapeStyle: ArrowShapeStyle.chevron,
  );

  /// 3. Neon Pulse (450 Coins)
  static const ArrowSkin neonPulse = ArrowSkin(
    id: 'neon_pulse',
    name: 'Neon Pulse',
    price: 450,
    description: 'Electric violet-mint bar with a bright luminous comet trail.',
    primaryColor: Color(0xFF5EEAD4),
    glowColor: Color(0xFFA78BFA),
    trailColor: Color(0xFF8B5CF6),
    shapeStyle: ArrowShapeStyle.neonBar,
  );

  /// 4. Solar Gold (600 Coins)
  static const ArrowSkin solarGold = ArrowSkin(
    id: 'solar_gold',
    name: 'Solar Gold',
    price: 600,
    description: 'Warm metallic amber arrow with soft golden exit sparks.',
    primaryColor: Color(0xFFF5B942),
    glowColor: Color(0xFFFDE68A),
    trailColor: Color(0xFFD99A1E),
    shapeStyle: ArrowShapeStyle.rounded,
  );

  /// 5. Paper Origami (800 Coins)
  static const ArrowSkin paperOrigami = ArrowSkin(
    id: 'paper_origami',
    name: 'Paper Origami',
    price: 800,
    description: 'Folded geometric diamond dart with crisp flat shading.',
    primaryColor: Color(0xFF94A3B8),
    glowColor: Color(0xFFCBD5E1),
    trailColor: Color(0xFF64748B),
    shapeStyle: ArrowShapeStyle.origami,
  );

  /// 6. Crimson Dart (1000 Coins)
  static const ArrowSkin crimsonDart = ArrowSkin(
    id: 'crimson_dart',
    name: 'Crimson Dart',
    price: 1000,
    description: 'Tapered ruby speed-dart with parallel air-streak lines.',
    primaryColor: Color(0xFFFB7185),
    glowColor: Color(0xFFFDA4AF),
    trailColor: Color(0xFFE11D48),
    shapeStyle: ArrowShapeStyle.doubleTip,
  );

  static const List<ArrowSkin> all = [
    classicSlate,
    cyberChevron,
    neonPulse,
    solarGold,
    paperOrigami,
    crimsonDart,
  ];

  static ArrowSkin byId(String? id) {
    if (id == null || id.isEmpty) return classicSlate;
    for (final skin in all) {
      if (skin.id == id) return skin;
    }
    return classicSlate;
  }
}

/// Shared pure-vector renderer used by both Flame's `ArrowComponent` and
/// the Arrow Shop's live `CustomPainter` preview cards.
///
/// Draws the arrow centered at `(0, 0)` pointing right (`+x`).
void drawStandardArrowVector({
  required Canvas canvas,
  required double cellSize,
  required ArrowSkin skin,
  required ArrowPalette palette,
  required Color color,
  Color? glowOverride,
  double opacity = 1.0,
  bool isPreview = false,
}) {
  final shaftStart = -cellSize * 0.29;
  final shaftEnd = cellSize * 0.27;
  final headBack = cellSize * 0.06;
  final headSpread = cellSize * 0.20;
  final strokeW = (cellSize * 0.095).clamp(2.6, 7.2);

  final effectiveColor = opacity < 1.0 ? color.withValues(alpha: opacity) : color;
  final glowColor = (glowOverride ?? skin.resolveGlowColor(palette))
      .withValues(alpha: (palette.isDark ? 0.42 : 0.28) * opacity);

  final strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = effectiveColor
    ..strokeWidth = strokeW;

  final fillPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = effectiveColor;

  switch (skin.shapeStyle) {
    case ArrowShapeStyle.classic:
      canvas.drawLine(Offset(shaftStart, 0), Offset(shaftEnd, 0), strokePaint);
      final head = Path()
        ..moveTo(headBack, -headSpread)
        ..lineTo(shaftEnd, 0)
        ..lineTo(headBack, headSpread);
      canvas.drawPath(head, strokePaint);
      break;

    case ArrowShapeStyle.chevron:
      // Sleek shaft stopping short inside the double-V chevron head.
      final cyberShaftEnd = shaftEnd - cellSize * 0.08;
      strokePaint.strokeWidth = strokeW * 0.90;
      canvas.drawLine(
        Offset(shaftStart, 0),
        Offset(cyberShaftEnd, 0),
        strokePaint,
      );
      // Outer chevron
      final outerV = Path()
        ..moveTo(headBack, -headSpread * 1.05)
        ..lineTo(shaftEnd, 0)
        ..lineTo(headBack, headSpread * 1.05);
      canvas.drawPath(outerV, strokePaint);
      // Inner rear chevron accent
      final innerOffset = cellSize * 0.135;
      strokePaint
        ..color = glowColor.withValues(alpha: (opacity * 0.92).clamp(0.0, 1.0))
        ..strokeWidth = strokeW * 0.62;
      final innerV = Path()
        ..moveTo(headBack - innerOffset, -headSpread * 0.72)
        ..lineTo(shaftEnd - innerOffset, 0)
        ..lineTo(headBack - innerOffset, headSpread * 0.72);
      canvas.drawPath(innerV, strokePaint);
      break;

    case ArrowShapeStyle.neonBar:
      // Soft luminous outer aura for Neon Pulse.
      final auraPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = glowColor.withValues(
          alpha: (palette.isDark ? 0.50 : 0.30) * opacity,
        )
        ..strokeWidth = strokeW * (isPreview ? 2.1 : 1.9);
      canvas.drawLine(
        Offset(shaftStart + cellSize * 0.02, 0),
        Offset(shaftEnd - cellSize * 0.02, 0),
        auraPaint,
      );
      final neonHead = Path()
        ..moveTo(headBack, -headSpread)
        ..lineTo(shaftEnd, 0)
        ..lineTo(headBack, headSpread);
      canvas.drawPath(neonHead, auraPaint);

      // Crisp rounded core bar.
      strokePaint.strokeWidth = strokeW * 0.96;
      canvas.drawLine(
        Offset(shaftStart + cellSize * 0.02, 0),
        Offset(shaftEnd - cellSize * 0.01, 0),
        strokePaint,
      );
      canvas.drawPath(neonHead, strokePaint);

      // Bright inner spine dot at the tail for comet personality.
      final corePaint = Paint()
        ..style = PaintingStyle.fill
        ..color = (palette.isDark ? const Color(0xFFFFFFFF) : effectiveColor)
            .withValues(alpha: 0.78 * opacity);
      canvas.drawCircle(
        Offset(shaftStart + cellSize * 0.03, 0),
        strokeW * 0.30,
        corePaint,
      );
      break;

    case ArrowShapeStyle.rounded:
      // Solar Gold: warm rounded pill shaft + sculpted golden arrowhead.
      final glowLine = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = glowColor.withValues(alpha: 0.32 * opacity)
        ..strokeWidth = strokeW * 1.7;
      canvas.drawLine(
        Offset(shaftStart + cellSize * 0.02, 0),
        Offset(shaftEnd - cellSize * 0.06, 0),
        glowLine,
      );

      strokePaint.strokeWidth = strokeW * 1.02;
      canvas.drawLine(
        Offset(shaftStart + cellSize * 0.02, 0),
        Offset(shaftEnd - cellSize * 0.08, 0),
        strokePaint,
      );

      final roundedHead = Path()
        ..moveTo(headBack - cellSize * 0.02, -headSpread * 0.92)
        ..quadraticBezierTo(
          shaftEnd - cellSize * 0.03,
          -headSpread * 0.30,
          shaftEnd,
          0,
        )
        ..quadraticBezierTo(
          shaftEnd - cellSize * 0.03,
          headSpread * 0.30,
          headBack - cellSize * 0.02,
          headSpread * 0.92,
        )
        ..quadraticBezierTo(
          headBack + cellSize * 0.05,
          0,
          headBack - cellSize * 0.02,
          -headSpread * 0.92,
        )
        ..close();
      canvas.drawPath(roundedHead, fillPaint);

      // Subtle metallic specular sheen along the upper edge.
      final sheenPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFF7D6).withValues(alpha: 0.65 * opacity)
        ..strokeWidth = (strokeW * 0.28).clamp(1.0, 2.2);
      canvas.drawLine(
        Offset(shaftStart + cellSize * 0.07, -strokeW * 0.20),
        Offset(headBack + cellSize * 0.03, -strokeW * 0.20),
        sheenPaint,
      );
      break;

    case ArrowShapeStyle.origami:
      // Folded geometric paper dart with clean two-tone flat shading.
      final topWing = Path()
        ..moveTo(shaftEnd + cellSize * 0.02, 0)
        ..lineTo(shaftStart - cellSize * 0.01, -headSpread * 1.05)
        ..lineTo(shaftStart + cellSize * 0.14, 0)
        ..close();
      final bottomWing = Path()
        ..moveTo(shaftEnd + cellSize * 0.02, 0)
        ..lineTo(shaftStart - cellSize * 0.01, headSpread * 1.05)
        ..lineTo(shaftStart + cellSize * 0.14, 0)
        ..close();

      final lightShade = Color.lerp(
        effectiveColor,
        palette.isDark ? const Color(0xFFFFFFFF) : const Color(0xFFF8FAFC),
        palette.isDark ? 0.28 : 0.22,
      )!;
      final darkShade = Color.lerp(
        effectiveColor,
        palette.isDark ? const Color(0xFF0F172A) : const Color(0xFF334155),
        palette.isDark ? 0.28 : 0.26,
      )!;

      canvas.drawPath(topWing, Paint()..color = lightShade.withValues(alpha: opacity));
      canvas.drawPath(bottomWing, Paint()..color = darkShade.withValues(alpha: opacity));

      // Crisp center fold ridge line.
      final ridgePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = (cellSize * 0.028).clamp(1.0, 2.0)
        ..color = (palette.isDark ? const Color(0xFFFFFFFF) : const Color(0xFF0F172A))
            .withValues(alpha: 0.40 * opacity);
      canvas.drawLine(
        Offset(shaftStart + cellSize * 0.14, 0),
        Offset(shaftEnd + cellSize * 0.01, 0),
        ridgePaint,
      );
      break;

    case ArrowShapeStyle.doubleTip:
      // Crimson Dart: tapered speed-dart body + parallel air-streak lines.
      final streakPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = skin.resolveTrailColor(palette).withValues(alpha: 0.55 * opacity)
        ..strokeWidth = (cellSize * 0.032).clamp(1.1, 2.4);
      canvas.drawLine(
        Offset(shaftStart - cellSize * 0.05, -headSpread * 0.56),
        Offset(headBack - cellSize * 0.08, -headSpread * 0.56),
        streakPaint,
      );
      canvas.drawLine(
        Offset(shaftStart - cellSize * 0.05, headSpread * 0.56),
        Offset(headBack - cellSize * 0.08, headSpread * 0.56),
        streakPaint,
      );

      // Tapered ruby speed-dart silhouette.
      final dart = Path()
        ..moveTo(shaftEnd + cellSize * 0.03, 0)
        ..lineTo(headBack - cellSize * 0.05, -headSpread * 0.96)
        ..lineTo(headBack + cellSize * 0.03, -strokeW * 0.36)
        ..lineTo(shaftStart + cellSize * 0.02, 0)
        ..lineTo(headBack + cellSize * 0.03, strokeW * 0.36)
        ..lineTo(headBack - cellSize * 0.05, headSpread * 0.96)
        ..close();
      canvas.drawPath(dart, fillPaint);

      // Crisp inner highlight ridge.
      final tipHighlight = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = (cellSize * 0.03).clamp(1.0, 2.0)
        ..color = const Color(0xFFFFE4E6).withValues(alpha: 0.72 * opacity);
      canvas.drawLine(
        Offset(headBack - cellSize * 0.04, 0),
        Offset(shaftEnd - cellSize * 0.03, 0),
        tipHighlight,
      );
      break;
  }
}
