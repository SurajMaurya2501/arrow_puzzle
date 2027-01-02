import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Non-blocking two-layer visual feedback played whenever the player loses a
/// heart on a blocked arrow tap:
/// 1. A crisp vector heart near the upper-center / just below the HUD splitting
///    cleanly into two halves (`-18°` down-left, `+18°` down-right) with a
///    cracked-seam flash and 5 subtle coral shard particles (~550ms).
/// 2. A brief, soft coral edge vignette pulse around the screen border (~180ms,
///    low opacity `~0.18`).
class HeartLossFeedbackOverlay extends StatefulWidget {
  final ValueListenable<int> triggerListenable;
  final ArrowPalette palette;
  final Rect boardRect;

  const HeartLossFeedbackOverlay({
    super.key,
    required this.triggerListenable,
    required this.palette,
    this.boardRect = Rect.zero,
  });

  @override
  State<HeartLossFeedbackOverlay> createState() =>
      _HeartLossFeedbackOverlayState();
}

class _HeartLossFeedbackOverlayState extends State<HeartLossFeedbackOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _heartController;
  late final AnimationController _vignetteController;
  int _lastTrigger = 0;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _vignetteController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _lastTrigger = widget.triggerListenable.value;
    widget.triggerListenable.addListener(_onTriggered);
  }

  @override
  void didUpdateWidget(covariant HeartLossFeedbackOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.triggerListenable != widget.triggerListenable) {
      oldWidget.triggerListenable.removeListener(_onTriggered);
      _lastTrigger = widget.triggerListenable.value;
      widget.triggerListenable.addListener(_onTriggered);
    }
  }

  @override
  void dispose() {
    widget.triggerListenable.removeListener(_onTriggered);
    _heartController.dispose();
    _vignetteController.dispose();
    super.dispose();
  }

  void _onTriggered() {
    final next = widget.triggerListenable.value;
    if (next == _lastTrigger) return;
    _lastTrigger = next;
    _heartController.forward(from: 0.0);
    _vignetteController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final boardRect = widget.boardRect;
    const popWidth = 180.0;
    const popHeight = 140.0;

    final Widget heartPop = SizedBox(
      width: popWidth,
      height: popHeight,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BrokenHeartPainter(
            progress: _heartController,
            heartColor: palette.heart,
            flashColor: palette.isDark
                ? const Color(0xFFFFF1EF)
                : const Color(0xFFFFFFFF),
          ),
        ),
      ),
    );

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft coral edge vignette pulse around the board border (~180-220ms).
          RepaintBoundary(
            child: CustomPaint(
              painter: _EdgeVignettePainter(
                progress: _vignetteController,
                color: palette.heart,
              ),
            ),
          ),

          // Broken-heart split pop positioned squarely at the center of the board.
          if (boardRect.width > 0 && boardRect.height > 0)
            Positioned(
              left: boardRect.center.dx - popWidth * 0.5,
              top: boardRect.center.dy - popHeight * 0.46,
              child: heartPop,
            )
          else
            Center(child: heartPop),
        ],
      ),
    );
  }
}

/// Draws a soft, low-opacity (`~0.18` peak) coral border vignette pulse.
class _EdgeVignettePainter extends CustomPainter {
  final Animation<double> progress;
  final Color color;

  _EdgeVignettePainter({
    required this.progress,
    required this.color,
  }) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0.0 || t >= 1.0) return;

    // Fast rise to peak around t=0.22, smooth decay to 0.
    final envelope = t < 0.22
        ? Curves.easeOutCubic.transform(t / 0.22)
        : (1.0 - Curves.easeInCubic.transform((t - 0.22) / 0.78));
    final alpha = 0.18 * envelope;
    if (alpha <= 0.002) return;

    final rect = Offset.zero & size;
    final gradient = RadialGradient(
      center: Alignment.center,
      radius: 0.92,
      colors: [
        color.withValues(alpha: 0.0),
        color.withValues(alpha: 0.0),
        color.withValues(alpha: alpha),
      ],
      stops: const [0.0, 0.62, 1.0],
    );

    final paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _EdgeVignettePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}

/// Renders a crisp vector heart splitting into left & right halves with a
/// jagged crack flash and 5 tiny fading shard particles.
class _BrokenHeartPainter extends CustomPainter {
  final Animation<double> progress;
  final Color heartColor;
  final Color flashColor;

  // 5 deterministic shard trajectories radiating near the split seam.
  static const List<_ShardSpec> _shards = [
    _ShardSpec(-26, -16, 3.0, -0.8),
    _ShardSpec(24, -18, 2.6, 0.7),
    _ShardSpec(-18, 24, 2.4, -1.2),
    _ShardSpec(20, 26, 2.8, 1.1),
    _ShardSpec(2, -28, 2.2, 0.2),
  ];

  _BrokenHeartPainter({
    required this.progress,
    required this.heartColor,
    required this.flashColor,
  }) : super(repaint: progress);

  Path _buildLeftHalf(double s) {
    // Heart centered at (0, 0), roughly width = s, height = s * 0.92.
    final hw = s * 0.5;
    final topY = -s * 0.16;
    final tipY = s * 0.44;
    final notchY = -s * 0.18;

    return Path()
      ..moveTo(0, notchY)
      ..cubicTo(-s * 0.12, -s * 0.48, -hw, -s * 0.42, -hw, topY + s * 0.10)
      ..cubicTo(-hw, s * 0.16, -s * 0.22, s * 0.30, 0, tipY)
      // Jagged crack seam going back up to the center notch.
      ..lineTo(-s * 0.055, s * 0.22)
      ..lineTo(s * 0.045, s * 0.08)
      ..lineTo(-s * 0.055, -s * 0.04)
      ..close();
  }

  Path _buildRightHalf(double s) {
    final hw = s * 0.5;
    final topY = -s * 0.16;
    final tipY = s * 0.44;
    final notchY = -s * 0.18;

    return Path()
      ..moveTo(0, notchY)
      ..cubicTo(s * 0.12, -s * 0.48, hw, -s * 0.42, hw, topY + s * 0.10)
      ..cubicTo(hw, s * 0.16, s * 0.22, s * 0.30, 0, tipY)
      // Matching jagged seam.
      ..lineTo(-s * 0.055, s * 0.22)
      ..lineTo(s * 0.045, s * 0.08)
      ..lineTo(-s * 0.055, -s * 0.04)
      ..close();
  }

  Path _buildSeamPath(double s) {
    return Path()
      ..moveTo(0, -s * 0.18)
      ..lineTo(-s * 0.055, -s * 0.04)
      ..lineTo(s * 0.045, s * 0.08)
      ..lineTo(-s * 0.055, s * 0.22)
      ..lineTo(0, s * 0.44);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0.0 || t >= 1.0) return;

    final cx = size.width * 0.5;
    final cy = size.height * 0.46;
    const heartSize = 66.0;

    // Pop scale: crisp 0.72 -> 1.15 -> 1.0.
    final popScale = t < 0.18
        ? 0.72 + 0.43 * Curves.easeOutBack.transform(t / 0.18)
        : 1.15 - 0.15 * Curves.easeOutCubic.transform(((t - 0.18) / 0.22).clamp(0.0, 1.0));

    // Split motion begins after brief crack anticipation (t >= 0.14).
    final splitT = ((t - 0.14) / 0.86).clamp(0.0, 1.0);
    final splitEase = Curves.easeOutCubic.transform(splitT);

    // Fade smoothly across the last ~55% of the animation.
    final fadeT = ((t - 0.42) / 0.58).clamp(0.0, 1.0);
    final heartAlpha = (1.0 - Curves.easeInCubic.transform(fadeT)).clamp(0.0, 1.0);

    final tiltRad = (18.0 * math.pi / 180.0) * splitEase;
    final driftX = 16.0 * splitEase;
    final driftY = 22.0 * splitEase * splitEase + 6.0 * splitEase;

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = heartColor.withValues(alpha: heartAlpha);

    final shadowPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = heartColor.withValues(alpha: heartAlpha * 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    // Left half: tilts -18° and drifts down-left.
    canvas.save();
    canvas.translate(cx - driftX, cy + driftY);
    canvas.rotate(-tiltRad);
    canvas.scale(popScale);
    final leftHalf = _buildLeftHalf(heartSize);
    canvas.drawPath(leftHalf, shadowPaint);
    canvas.drawPath(leftHalf, fillPaint);
    canvas.restore();

    // Right half: tilts +18° and drifts down-right.
    canvas.save();
    canvas.translate(cx + driftX, cy + driftY);
    canvas.rotate(tiltRad);
    canvas.scale(popScale);
    final rightHalf = _buildRightHalf(heartSize);
    canvas.drawPath(rightHalf, shadowPaint);
    canvas.drawPath(rightHalf, fillPaint);
    canvas.restore();

    // Tiny cracked-seam flash during the initial split moment.
    if (t < 0.34) {
      final flashT = (t / 0.34).clamp(0.0, 1.0);
      final flashAlpha = (1.0 - Curves.easeOutCubic.transform(flashT)) * 0.95;
      final seamPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * (1.0 - flashT * 0.4)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = flashColor.withValues(alpha: flashAlpha);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(popScale);
      canvas.drawPath(_buildSeamPath(heartSize), seamPaint);
      canvas.restore();
    }

    // 5 subtle coral/red shard particles drifting outward.
    if (t >= 0.12) {
      final pT = ((t - 0.12) / 0.88).clamp(0.0, 1.0);
      final pEase = Curves.easeOutCubic.transform(pT);
      final pAlpha = (1.0 - Curves.easeInQuad.transform(pT)).clamp(0.0, 1.0) * 0.85;
      final shardPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = heartColor.withValues(alpha: pAlpha);

      for (final shard in _shards) {
        final sx = cx + shard.dx * pEase;
        final sy = cy + shard.dy * pEase + 10.0 * pT * pT;
        final r = shard.radius * (1.0 - pT * 0.45);
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(shard.angle + pEase * 1.4);
        final diamond = Path()
          ..moveTo(0, -r * 1.25)
          ..lineTo(r * 0.78, 0)
          ..lineTo(0, r * 1.25)
          ..lineTo(-r * 0.78, 0)
          ..close();
        canvas.drawPath(diamond, shardPaint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BrokenHeartPainter oldDelegate) =>
      oldDelegate.heartColor != heartColor ||
      oldDelegate.flashColor != flashColor ||
      oldDelegate.progress != progress;
}

class _ShardSpec {
  final double dx;
  final double dy;
  final double radius;
  final double angle;

  const _ShardSpec(this.dx, this.dy, this.radius, this.angle);
}
