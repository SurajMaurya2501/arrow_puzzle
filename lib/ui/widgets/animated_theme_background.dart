import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Zero-lag animated background driven by a single [CustomPainter] wrapped in
/// a [RepaintBoundary]. Uses only cheap multi-stop [RadialGradient]s and a
/// capped count (12–24) of lightweight geometric primitives per frame — zero
/// `BackdropFilter`, `ImageFilter.blur`, or `MaskFilter.blur`.
class AnimatedThemeBackground extends StatefulWidget {
  final ArrowTheme theme;

  const AnimatedThemeBackground({
    super.key,
    required this.theme,
  });

  @override
  State<AnimatedThemeBackground> createState() =>
      _AnimatedThemeBackgroundState();
}

class _AnimatedThemeBackgroundState extends State<AnimatedThemeBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      // Pause animation while backgrounded to save battery and GPU cycles.
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        color: widget.theme.backgroundBaseColor,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              fit: StackFit.expand,
              children: [
                ...previousChildren,
                ?currentChild,
              ],
            );
          },
          child: CustomPaint(
            key: ValueKey(widget.theme.id),
            size: Size.infinite,
            isComplex: false,
            willChange: true,
            painter: _ThemeBackgroundPainter(
              theme: widget.theme,
              animation: _controller,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeBackgroundPainter extends CustomPainter {
  final ArrowTheme theme;
  final Animation<double> animation;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  // Precomputed deterministic seeds (no allocations in paint).
  static final List<_SparkSpec> _sparks = _buildSparks();
  static final List<_RingSpec> _rings = _buildRings();
  static final List<_LeafRibbonSpec> _ribbons = _buildRibbons();
  static final List<_OrbSpec> _orbs = _buildOrbs();

  _ThemeBackgroundPainter({
    required this.theme,
    required this.animation,
  }) : super(repaint: animation);

  static List<_OrbSpec> _buildOrbs() {
    // 3 faint ambient glow orbs for Obsidian Flow.
    return const [
      _OrbSpec(cx: 0.24, cy: 0.28, radiusFrac: 0.56, driftX: 0.08, driftY: 0.06, speed: 1.0, phase: 0.0, alpha: 0.095),
      _OrbSpec(cx: 0.78, cy: 0.72, radiusFrac: 0.50, driftX: -0.07, driftY: 0.05, speed: 1.0, phase: 2.1, alpha: 0.075),
      _OrbSpec(cx: 0.52, cy: 0.44, radiusFrac: 0.44, driftX: 0.05, driftY: -0.06, speed: 2.0, phase: 4.2, alpha: 0.055),
    ];
  }

  static List<_RingSpec> _buildRings() {
    // 10 calm floating translucent geometric arcs/rings for Paper & Ink.
    final rng = math.Random(104729);
    return List.generate(10, (i) {
      return _RingSpec(
        x: 0.08 + rng.nextDouble() * 0.84,
        y: 0.08 + rng.nextDouble() * 0.84,
        radiusFrac: 0.07 + rng.nextDouble() * 0.14,
        driftX: (rng.nextDouble() - 0.5) * 0.06,
        driftY: (rng.nextDouble() - 0.5) * 0.05,
        strokeWidth: 1.0 + rng.nextDouble() * 1.1,
        alpha: 0.045 + rng.nextDouble() * 0.045,
        phase: rng.nextDouble() * math.pi * 2,
        sweep: i.isEven ? math.pi * 2 : math.pi * (0.65 + rng.nextDouble() * 0.75),
        rotSpeed: (i.isEven ? 1 : -1) * (i % 3 == 0 ? 1.0 : 2.0),
      );
    });
  }

  static List<_SparkSpec> _buildSparks() {
    // 18 sparse warm sparks/bokeh circles for Sunset Embers.
    final rng = math.Random(77321);
    return List.generate(18, (i) {
      return _SparkSpec(
        x: 0.06 + rng.nextDouble() * 0.88,
        phase: rng.nextDouble(),
        speed: i < 6 ? 1.0 : (i < 13 ? 2.0 : 3.0), // integer loops for seamless 60s wrap
        radius: 2.2 + rng.nextDouble() * 5.8,
        swayAmp: 0.015 + rng.nextDouble() * 0.032,
        swayPhase: rng.nextDouble() * math.pi * 2,
        alpha: 0.08 + rng.nextDouble() * 0.12,
        useSecondary: i % 3 == 0,
      );
    });
  }

  static List<_LeafRibbonSpec> _buildRibbons() {
    // 14 minimal floating ovals / diagonal light ribbons for Matcha Breeze.
    final rng = math.Random(55109);
    return List.generate(14, (i) {
      final isRibbon = i < 4;
      return _LeafRibbonSpec(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        speed: isRibbon ? 1.0 : (i < 9 ? 1.0 : 2.0),
        phase: rng.nextDouble(),
        width: isRibbon ? 260.0 + rng.nextDouble() * 140.0 : 18.0 + rng.nextDouble() * 22.0,
        height: isRibbon ? 34.0 + rng.nextDouble() * 24.0 : 8.0 + rng.nextDouble() * 9.0,
        angle: -0.58 + (rng.nextDouble() - 0.5) * 0.28,
        alpha: isRibbon ? 0.055 : 0.065 + rng.nextDouble() * 0.045,
        isRibbon: isRibbon,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * math.pi * 2; // 0..2pi seamless cycle

    switch (theme.bgStyle) {
      case ThemeBgStyle.obsidianGlow:
        _paintObsidianFlow(canvas, size, t);
      case ThemeBgStyle.paperRings:
        _paintPaperAndInk(canvas, size, t);
      case ThemeBgStyle.midnightAurora:
        _paintMidnightAurora(canvas, size, t);
      case ThemeBgStyle.sunsetEmbers:
        _paintSunsetEmbers(canvas, size, t);
      case ThemeBgStyle.matchaBreeze:
        _paintMatchaBreeze(canvas, size, t);
    }
  }

  /// 1. Obsidian Flow: 3 drifting faint ambient radial glow orbs + subtle
  /// breathing dot cluster (capped strictly within lightweight primitive budget).
  void _paintObsidianFlow(Canvas canvas, Size size, double t) {
    final minDim = math.min(size.width, size.height);

    for (var i = 0; i < _orbs.length; i++) {
      final orb = _orbs[i];
      final color = i == 1 ? theme.secondaryBgAccent : theme.accentColor;
      final cx = (orb.cx + math.sin(t * orb.speed + orb.phase) * orb.driftX) * size.width;
      final cy = (orb.cy + math.cos(t * orb.speed + orb.phase) * orb.driftY) * size.height;
      final radius = minDim * orb.radiusFrac;
      final pulse = 0.85 + 0.15 * math.sin(t * 2.0 + orb.phase);

      _drawSoftRadialOrb(
        canvas: canvas,
        center: Offset(cx, cy),
        radius: radius,
        color: color,
        alpha: orb.alpha * pulse,
      );
    }

    // Sparse breathing accent dots (4x5 = 20 dots max).
    const cols = 4;
    const rows = 5;
    final stepX = size.width / (cols + 1);
    final stepY = size.height / (rows + 1);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final wave = 0.5 + 0.5 * math.sin(t * 3.0 + r * 0.9 + c * 1.1);
        final px = stepX * (c + 1) + math.sin(t + r) * 6.0;
        final py = stepY * (r + 1) + math.cos(t + c) * 6.0;
        _fillPaint
          ..shader = null
          ..color = theme.gridDotColor.withValues(alpha: 0.16 + wave * 0.24);
        canvas.drawCircle(Offset(px, py), 1.4 + wave * 0.8, _fillPaint);
      }
    }
  }

  /// 2. Paper & Ink: 10 slow floating translucent geometric arcs/rings.
  void _paintPaperAndInk(Canvas canvas, Size size, double t) {
    final minDim = math.min(size.width, size.height);

    // One ultra-soft warm wash for gentle depth.
    _drawSoftRadialOrb(
      canvas: canvas,
      center: Offset(
        size.width * (0.5 + 0.08 * math.sin(t)),
        size.height * (0.34 + 0.06 * math.cos(t)),
      ),
      radius: minDim * 0.65,
      color: theme.secondaryBgAccent,
      alpha: 0.05,
    );

    for (var i = 0; i < _rings.length; i++) {
      final ring = _rings[i];
      final cx = (ring.x + math.sin(t + ring.phase) * ring.driftX) * size.width;
      final cy = (ring.y + math.cos(t + ring.phase) * ring.driftY) * size.height;
      final r = minDim * ring.radiusFrac;
      final color = i % 3 == 0 ? theme.accentColor : theme.standardArrowColor;

      _strokePaint
        ..color = color.withValues(alpha: ring.alpha)
        ..strokeWidth = ring.strokeWidth;

      if (ring.sweep >= math.pi * 1.99) {
        canvas.drawCircle(Offset(cx, cy), r, _strokePaint);
      } else {
        final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
        final startAngle = ring.phase + t * ring.rotSpeed;
        canvas.drawArc(rect, startAngle, ring.sweep, false, _strokePaint);
      }
    }
  }

  /// 3. Midnight Aurora: Two large ultra-soft radial gradient blobs (teal &
  /// indigo) slowly drifting diagonally across the screen.
  void _paintMidnightAurora(Canvas canvas, Size size, double t) {
    final maxDim = math.max(size.width, size.height);

    // Teal aurora blob drifting diagonally.
    final c1 = Offset(
      size.width * (0.28 + 0.22 * math.sin(t)),
      size.height * (0.26 + 0.16 * math.cos(t)),
    );
    _drawSoftRadialOrb(
      canvas: canvas,
      center: c1,
      radius: maxDim * 0.56,
      color: theme.accentColor,
      alpha: 0.14 + 0.03 * math.sin(t * 2.0),
    );

    // Indigo aurora blob counter-drifting diagonally.
    final c2 = Offset(
      size.width * (0.76 - 0.24 * math.sin(t + 0.8)),
      size.height * (0.72 - 0.18 * math.cos(t + 0.8)),
    );
    _drawSoftRadialOrb(
      canvas: canvas,
      center: c2,
      radius: maxDim * 0.60,
      color: theme.secondaryBgAccent,
      alpha: 0.16 + 0.03 * math.cos(t * 2.0),
    );
  }

  /// 4. Sunset Embers: 18 sparse tiny warm sparks/bokeh circles slowly rising
  /// upward and gently fading out.
  void _paintSunsetEmbers(Canvas canvas, Size size, double t) {
    final minDim = math.min(size.width, size.height);

    // Subtle warm horizon glow at bottom edge.
    _drawSoftRadialOrb(
      canvas: canvas,
      center: Offset(
        size.width * (0.5 + 0.08 * math.sin(t)),
        size.height * 0.96,
      ),
      radius: minDim * 0.78,
      color: theme.secondaryBgAccent,
      alpha: 0.11,
    );

    final normT = t / (math.pi * 2);
    for (final spark in _sparks) {
      final progress = (spark.phase + normT * spark.speed) % 1.0;
      final y = size.height * (1.06 - progress * 1.14);
      final sway = math.sin(t * 2.0 + spark.swayPhase) * spark.swayAmp;
      final x = (spark.x + sway) * size.width;

      // Smooth fade-in near bottom and fade-out near top.
      final fade = math.sin(progress * math.pi).clamp(0.0, 1.0);
      final color = spark.useSecondary ? theme.secondaryBgAccent : theme.accentColor;

      _drawSoftRadialOrb(
        canvas: canvas,
        center: Offset(x, y),
        radius: spark.radius * 2.6,
        color: color,
        alpha: spark.alpha * fade,
      );
    }
  }

  /// 5. Matcha Breeze: 4 soft diagonal light ribbons + 10 minimal floating
  /// leaf ovals drifting smoothly across the canvas.
  void _paintMatchaBreeze(Canvas canvas, Size size, double t) {
    final normT = t / (math.pi * 2);

    for (final item in _ribbons) {
      final progress = (item.phase + normT * item.speed) % 1.0;
      final px = (item.x + progress * 0.32 - 0.16) * size.width;
      final py = ((item.y + progress) % 1.0) * size.height;

      // Wrap smoothly with soft alpha envelope.
      final envelope = math.sin(progress * math.pi).clamp(0.0, 1.0);
      final alpha = item.alpha * (0.35 + 0.65 * envelope);
      final color = item.isRibbon ? theme.secondaryBgAccent : theme.accentColor;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(item.angle + (item.isRibbon ? 0.0 : math.sin(t + item.phase * 6.0) * 0.18));

      _fillPaint
        ..shader = null
        ..color = color.withValues(alpha: alpha);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: item.width,
        height: item.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(item.height * 0.5)),
        _fillPaint,
      );
      canvas.restore();
    }
  }

  void _drawSoftRadialOrb({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required Color color,
    required double alpha,
  }) {
    if (alpha <= 0.002 || radius <= 1.0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    _fillPaint.shader = RadialGradient(
      colors: [
        color.withValues(alpha: alpha),
        color.withValues(alpha: alpha * 0.38),
        color.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.45, 1.0],
    ).createShader(rect);
    canvas.drawCircle(center, radius, _fillPaint);
    _fillPaint.shader = null;
  }

  @override
  bool shouldRepaint(covariant _ThemeBackgroundPainter oldDelegate) {
    return oldDelegate.theme != theme || oldDelegate.animation != animation;
  }
}

class _OrbSpec {
  final double cx;
  final double cy;
  final double radiusFrac;
  final double driftX;
  final double driftY;
  final double speed;
  final double phase;
  final double alpha;

  const _OrbSpec({
    required this.cx,
    required this.cy,
    required this.radiusFrac,
    required this.driftX,
    required this.driftY,
    required this.speed,
    required this.phase,
    required this.alpha,
  });
}

class _RingSpec {
  final double x;
  final double y;
  final double radiusFrac;
  final double driftX;
  final double driftY;
  final double strokeWidth;
  final double alpha;
  final double phase;
  final double sweep;
  final double rotSpeed;

  const _RingSpec({
    required this.x,
    required this.y,
    required this.radiusFrac,
    required this.driftX,
    required this.driftY,
    required this.strokeWidth,
    required this.alpha,
    required this.phase,
    required this.sweep,
    required this.rotSpeed,
  });
}

class _SparkSpec {
  final double x;
  final double phase;
  final double speed;
  final double radius;
  final double swayAmp;
  final double swayPhase;
  final double alpha;
  final bool useSecondary;

  const _SparkSpec({
    required this.x,
    required this.phase,
    required this.speed,
    required this.radius,
    required this.swayAmp,
    required this.swayPhase,
    required this.alpha,
    required this.useSecondary,
  });
}

class _LeafRibbonSpec {
  final double x;
  final double y;
  final double speed;
  final double phase;
  final double width;
  final double height;
  final double angle;
  final double alpha;
  final bool isRibbon;

  const _LeafRibbonSpec({
    required this.x,
    required this.y,
    required this.speed,
    required this.phase,
    required this.width,
    required this.height,
    required this.angle,
    required this.alpha,
    required this.isRibbon,
  });
}
