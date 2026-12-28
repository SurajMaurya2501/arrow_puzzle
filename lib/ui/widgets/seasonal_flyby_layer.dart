import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/logic/seasonal_event.dart';
import '../../game/services/economy_service.dart';
import '../../theme/palette.dart';

/// Lightweight, 100% offline animated seasonal flyby strip rendered in the top
/// safe margin above the playable Flame board.
///
/// Outside the small moving sprite hit target, all pointer events pass straight
/// through via [HitTestBehavior.deferToChild].
class SeasonalFlybyLayer extends StatefulWidget {
  final ArrowPalette palette;
  final bool enabled;
  final SeasonalEvent? eventOverride;
  final ValueListenable<int>? triggerListenable;
  final VoidCallback? onBonusTap;

  const SeasonalFlybyLayer({
    super.key,
    required this.palette,
    required this.enabled,
    this.eventOverride,
    this.triggerListenable,
    this.onBonusTap,
  });

  @override
  State<SeasonalFlybyLayer> createState() => _SeasonalFlybyLayerState();
}

class _SeasonalFlybyLayerState extends State<SeasonalFlybyLayer>
    with TickerProviderStateMixin {
  static const double _stripHeight = 56.0;
  static const double _topOffsetBelowSafeArea = 58.0;
  static const int _minPauseMs = 25000;
  static const int _maxPauseMs = 40000;

  final math.Random _rng = math.Random();

  late final AnimationController _glideController;
  late final AnimationController _sparkleController;
  late final AnimationController _popupController;

  Timer? _pauseTimer;
  bool _claimedThisPass = false;
  bool _isGliding = false;
  int _lastTriggerValue = 0;

  Offset _burstOrigin = Offset.zero;
  double _lastWidth = 390.0;
  int _passSeed = 0;
  int _glideDurationMs = 7000;

  SeasonalEvent get _activeEvent =>
      widget.eventOverride ?? SeasonalEvent.detect();

  double get _spriteWidth => switch (_activeEvent) {
        SeasonalEvent.christmas => 104.0,
        SeasonalEvent.diwali => 44.0,
        SeasonalEvent.newYear => 44.0,
        SeasonalEvent.none => 54.0,
      };

  double get _spriteHeight => 40.0;

  @override
  void initState() {
    super.initState();
    _lastTriggerValue = widget.triggerListenable?.value ?? 0;

    _glideController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _glideDurationMs),
    )..addStatusListener(_onGlideStatus);

    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );

    _popupController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );

    widget.triggerListenable?.addListener(_onExternalTrigger);

    if (widget.enabled) {
      // Launch the first pass shortly after mount so seasonal charm appears
      // smoothly without blocking frame 1.
      _scheduleNextPass(delay: const Duration(milliseconds: 1200));
    }
  }

  @override
  void didUpdateWidget(covariant SeasonalFlybyLayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.triggerListenable != widget.triggerListenable) {
      oldWidget.triggerListenable?.removeListener(_onExternalTrigger);
      _lastTriggerValue = widget.triggerListenable?.value ?? 0;
      widget.triggerListenable?.addListener(_onExternalTrigger);
    }

    if (oldWidget.enabled != widget.enabled) {
      if (widget.enabled) {
        _scheduleNextPass(delay: const Duration(milliseconds: 800));
      } else {
        _stopAll();
      }
    }
  }

  @override
  void dispose() {
    widget.triggerListenable?.removeListener(_onExternalTrigger);
    _pauseTimer?.cancel();
    _glideController.dispose();
    _sparkleController.dispose();
    _popupController.dispose();
    super.dispose();
  }

  void _onExternalTrigger() {
    final listenable = widget.triggerListenable;
    if (listenable == null || !widget.enabled) return;
    if (listenable.value == _lastTriggerValue) return;
    _lastTriggerValue = listenable.value;

    // Trigger an immediate celebratory pass if idle.
    if (!_isGliding) {
      _pauseTimer?.cancel();
      _startPass();
    }
  }

  void _stopAll() {
    _pauseTimer?.cancel();
    _pauseTimer = null;
    _glideController.stop();
    _glideController.reset();
    _sparkleController.stop();
    _popupController.stop();
    if (_isGliding && mounted) {
      setState(() => _isGliding = false);
    }
  }

  void _scheduleNextPass({Duration? delay}) {
    _pauseTimer?.cancel();
    if (!widget.enabled || !mounted) return;
    final wait = delay ??
        Duration(
          milliseconds:
              _minPauseMs + _rng.nextInt(_maxPauseMs - _minPauseMs + 1),
        );
    _pauseTimer = Timer(wait, () {
      if (mounted && widget.enabled) {
        _startPass();
      }
    });
  }

  void _startPass() {
    _pauseTimer?.cancel();
    if (!mounted || !widget.enabled) return;

    _claimedThisPass = false;
    _passSeed += 1;
    // Slight natural pacing variation between 6.2s and 7.8s.
    _glideDurationMs = 6200 + _rng.nextInt(1601);
    _glideController.duration = Duration(milliseconds: _glideDurationMs);

    setState(() => _isGliding = true);
    _glideController.forward(from: 0.0);
  }

  void _onGlideStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      if (mounted) {
        setState(() => _isGliding = false);
      }
      _scheduleNextPass();
    }
  }

  void _handleSpriteTap(Offset spriteCenter) {
    if (!_isGliding || _claimedThisPass) return;
    _claimedThisPass = true;
    _burstOrigin = spriteCenter;

    unawaited(HapticFeedback.lightImpact());
    widget.onBonusTap?.call();

    _sparkleController.forward(from: 0.0);
    _popupController.forward(from: 0.0);
  }

  double _spriteLeft(double progress, double width) {
    final sw = _spriteWidth;
    return -sw + progress * (width + sw * 2);
  }

  double _spriteTop(double progress) {
    final baseTop = (_stripHeight - _spriteHeight) * 0.42;
    final bobAmplitude = _activeEvent == SeasonalEvent.diwali ? 4.2 : 3.2;
    final cycles = _activeEvent == SeasonalEvent.christmas ? 2.4 : 2.0;
    return baseTop + math.sin(progress * math.pi * 2 * cycles) * bobAmplitude;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return const SizedBox.shrink();
    }

    final topPadding = MediaQuery.paddingOf(context).top;
    final event = _activeEvent;

    return Positioned(
      top: topPadding + _topOffsetBelowSafeArea,
      left: 0,
      right: 0,
      height: _stripHeight + 28,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          _lastWidth = width;

          return RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _glideController,
                _sparkleController,
                _popupController,
              ]),
              builder: (context, _) {
                final progress = _glideController.value;
                final sparkleT = _sparkleController.value;
                final popupT = _popupController.value;

                final showSparkle = sparkleT > 0.0 && sparkleT < 1.0;
                final showPopup = popupT > 0.0 && popupT < 1.0;

                final left = _spriteLeft(progress, width);
                final top = _spriteTop(progress);
                final spriteCenter = Offset(
                  left + _spriteWidth * 0.5,
                  top + _spriteHeight * 0.5,
                );

                return Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SeasonalFlybyPainter(
                          event: event,
                          palette: widget.palette,
                          progress: progress,
                          isGliding: _isGliding,
                          spriteCenter: spriteCenter,
                          spriteWidth: _spriteWidth,
                          spriteHeight: _spriteHeight,
                          claimed: _claimedThisPass,
                          passSeed: _passSeed,
                          sparkleProgress: showSparkle ? sparkleT : 0.0,
                          burstOrigin: _burstOrigin,
                        ),
                      ),
                    ),
                    if (_isGliding && !_claimedThisPass)
                      Positioned(
                        left: left - 6,
                        top: top - 6,
                        width: _spriteWidth + 12,
                        height: _spriteHeight + 12,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _handleSpriteTap(spriteCenter),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    if (showPopup)
                      _FloatingCoinPopup(
                        origin: _burstOrigin,
                        maxWidth: _lastWidth,
                        progress: popupT,
                        palette: widget.palette,
                        amount: EconomyService.seasonalFlybyBonusCoins,
                      ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _FloatingCoinPopup extends StatelessWidget {
  final Offset origin;
  final double maxWidth;
  final double progress;
  final ArrowPalette palette;
  final int amount;

  const _FloatingCoinPopup({
    required this.origin,
    required this.maxWidth,
    required this.progress,
    required this.palette,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = progress < 0.2
        ? (progress / 0.2)
        : (1.0 - ((progress - 0.2) / 0.8)).clamp(0.0, 1.0);
    final scale = progress < 0.18
        ? (0.72 + (progress / 0.18) * 0.34)
        : (1.06 - (progress - 0.18) * 0.10);

    final clampedX = origin.dx.clamp(42.0, math.max(42.0, maxWidth - 42.0));
    final y = origin.dy - 8 - eased * 24;

    return Positioned(
      left: clampedX - 36,
      top: y - 12,
      width: 72,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? const Color(0xD91A1F2E)
                      : const Color(0xEBFFFFFF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.starGold.withValues(alpha: 0.65),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  '+$amount 🪙',
                  style: TextStyle(
                    color: palette.starGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp minimalist vector silhouettes & trails rendered on a single canvas.
class _SeasonalFlybyPainter extends CustomPainter {
  final SeasonalEvent event;
  final ArrowPalette palette;
  final double progress;
  final bool isGliding;
  final Offset spriteCenter;
  final double spriteWidth;
  final double spriteHeight;
  final bool claimed;
  final int passSeed;
  final double sparkleProgress;
  final Offset burstOrigin;

  _SeasonalFlybyPainter({
    required this.event,
    required this.palette,
    required this.progress,
    required this.isGliding,
    required this.spriteCenter,
    required this.spriteWidth,
    required this.spriteHeight,
    required this.claimed,
    required this.passSeed,
    required this.sparkleProgress,
    required this.burstOrigin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (isGliding) {
      final fadeEdge = _edgeFade(progress);
      switch (event) {
        case SeasonalEvent.christmas:
          _paintChristmas(canvas, size, fadeEdge);
        case SeasonalEvent.diwali:
          _paintDiwali(canvas, size, fadeEdge);
        case SeasonalEvent.newYear:
          _paintNewYear(canvas, size, fadeEdge);
        case SeasonalEvent.none:
          _paintCometArrow(canvas, size, fadeEdge);
      }
    }

    if (sparkleProgress > 0.0 && sparkleProgress < 1.0) {
      _paintSparkleBurst(canvas, burstOrigin, sparkleProgress);
    }
  }

  double _edgeFade(double t) {
    if (t < 0.06) return (t / 0.06).clamp(0.0, 1.0);
    if (t > 0.94) return ((1.0 - t) / 0.06).clamp(0.0, 1.0);
    return 1.0;
  }

  // ---------------------------------------------------------------------------
  // Christmas: Santa Sleigh + Reindeer Silhouette + Cyan/Gold Trail + Snow
  // ---------------------------------------------------------------------------

  void _paintChristmas(Canvas canvas, Size size, double fadeEdge) {
    final isDark = palette.isDark;
    final bodyColor = (isDark ? const Color(0xFFF3F6FF) : palette.ink)
        .withValues(alpha: fadeEdge * (claimed ? 0.48 : 0.96));
    final cyanTrail = (isDark ? const Color(0xFF67E8F9) : palette.accent);
    final goldTrail = const Color(0xFFF5C76B);
    final sleighOrigin = Offset(
      spriteCenter.dx - spriteWidth * 0.5,
      spriteCenter.dy - spriteHeight * 0.5,
    );

    // 1. Faint drifting snowflakes (5 tiny motes across the top margin).
    final snowPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 5; i++) {
      final seed = (passSeed * 17 + i * 31) % 97;
      final fx = ((seed / 97.0) + math.sin(progress * math.pi * 2 + i) * 0.03) *
          size.width;
      final fy = ((progress * 1.15 + i * 0.21) % 1.0) * (size.height * 0.72);
      final r = 1.1 + (i % 3) * 0.55;
      final alpha = math.sin(((progress + i * 0.2) % 1.0) * math.pi) *
          0.42 *
          fadeEdge;
      snowPaint.color = (isDark ? Colors.white : palette.accent)
          .withValues(alpha: alpha.clamp(0.0, 0.5));
      canvas.drawCircle(Offset(fx, fy), r, snowPaint);
    }

    // 2. Cyan/gold magic shimmer trail streaming behind the sleigh.
    final tailStart = Offset(sleighOrigin.dx - 76, spriteCenter.dy + 2);
    final tailEnd = Offset(sleighOrigin.dx + 14, spriteCenter.dy + 1);
    final trailRect = Rect.fromPoints(tailStart, tailEnd);
    final trailPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6
      ..shader = LinearGradient(
        colors: [
          cyanTrail.withValues(alpha: 0.0),
          cyanTrail.withValues(alpha: 0.26 * fadeEdge),
          goldTrail.withValues(alpha: 0.42 * fadeEdge),
        ],
      ).createShader(trailRect);

    final trailPath = Path()
      ..moveTo(tailStart.dx, tailStart.dy)
      ..quadraticBezierTo(
        sleighOrigin.dx - 30,
        spriteCenter.dy + math.sin(progress * math.pi * 8) * 3.0,
        tailEnd.dx,
        tailEnd.dy,
      );
    canvas.drawPath(trailPath, trailPaint);

    // Subtle secondary dust trail.
    final dustPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 6; i++) {
      final frac = i / 5.0;
      final dx = sleighOrigin.dx + 4 - frac * 66;
      final dy = spriteCenter.dy +
          2 +
          math.sin(progress * math.pi * 10 + i * 1.3) * 4.5;
      final color = i.isEven ? goldTrail : cyanTrail;
      dustPaint.color = color.withValues(
        alpha: (1.0 - frac) * 0.46 * fadeEdge,
      );
      canvas.drawCircle(Offset(dx, dy), 1.0 + (1.0 - frac) * 0.9, dustPaint);
    }

    canvas.save();
    canvas.translate(sleighOrigin.dx, sleighOrigin.dy);

    final fill = Paint()
      ..color = bodyColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = bodyColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 3. Sleigh runner rail.
    stroke.strokeWidth = 1.7;
    final runner = Path()
      ..moveTo(6, 30)
      ..lineTo(36, 30)
      ..quadraticBezierTo(44, 30, 44, 24);
    canvas.drawPath(runner, stroke);

    // Runner struts.
    stroke.strokeWidth = 1.3;
    canvas.drawLine(const Offset(14, 30), const Offset(15, 25), stroke);
    canvas.drawLine(const Offset(31, 30), const Offset(31, 25), stroke);

    // Sleigh body silhouette.
    final sleighBody = Path()
      ..moveTo(8, 17)
      ..quadraticBezierTo(6, 25, 13, 26)
      ..lineTo(34, 26)
      ..quadraticBezierTo(41, 26, 40, 17)
      ..quadraticBezierTo(34, 19, 28, 18)
      ..quadraticBezierTo(20, 18, 14, 16)
      ..close();
    canvas.drawPath(sleighBody, fill);

    // Tiny gift sack on back of sleigh.
    canvas.drawOval(const Rect.fromLTWH(10, 12, 9, 8), fill);

    // Santa silhouette + curved cap + tiny pom-pom.
    canvas.drawCircle(const Offset(24.5, 12.2), 3.6, fill);
    final torso = Path()
      ..moveTo(19.5, 20)
      ..quadraticBezierTo(21.5, 14, 26, 15.5)
      ..quadraticBezierTo(29.5, 16.5, 29, 20)
      ..close();
    canvas.drawPath(torso, fill);

    final hat = Path()
      ..moveTo(21.5, 10.6)
      ..quadraticBezierTo(22.5, 5.8, 17.8, 8.8)
      ..quadraticBezierTo(21.0, 9.2, 26.8, 10.8)
      ..close();
    canvas.drawPath(hat, fill);
    canvas.drawCircle(
      const Offset(17.5, 8.8),
      1.3,
      Paint()..color = goldTrail.withValues(alpha: fadeEdge * 0.92),
    );

    // 4. Reins connecting sleigh to reindeer.
    stroke
      ..color = goldTrail.withValues(alpha: fadeEdge * 0.65)
      ..strokeWidth = 1.05;
    final reins = Path()
      ..moveTo(39, 19)
      ..quadraticBezierTo(56, 21 + math.sin(progress * math.pi * 12) * 1.4, 73, 16);
    canvas.drawPath(reins, stroke);

    // 5. Sleek leaping reindeer silhouette on the right.
    final gallop = math.sin(progress * math.pi * 16) * 2.1;
    canvas.save();
    canvas.translate(78, 19);

    // Body.
    final deerBody = Path()
      ..moveTo(-9, 1)
      ..quadraticBezierTo(-2, -3.5, 7, -1)
      ..quadraticBezierTo(11, 0, 9, 4)
      ..quadraticBezierTo(1, 6, -8, 4.5)
      ..close();
    canvas.drawPath(deerBody, fill);

    // Neck + head.
    final neck = Path()
      ..moveTo(5.5, -0.5)
      ..lineTo(9.5, -8.5)
      ..lineTo(13.2, -7.2)
      ..lineTo(10.0, 1.5)
      ..close();
    canvas.drawPath(neck, fill);
    canvas.drawOval(const Rect.fromLTWH(9.2, -10.8, 8.2, 4.8), fill);

    // Antlers.
    stroke
      ..color = bodyColor
      ..strokeWidth = 1.25;
    canvas.drawLine(const Offset(10.8, -10.2), const Offset(8.2, -15.8), stroke);
    canvas.drawLine(const Offset(9.4, -13.0), const Offset(6.2, -14.0), stroke);
    canvas.drawLine(const Offset(11.8, -10.2), const Offset(13.8, -15.5), stroke);
    canvas.drawLine(const Offset(12.8, -12.8), const Offset(15.6, -13.4), stroke);

    // Tiny leaping legs.
    stroke.strokeWidth = 1.5;
    canvas.drawLine(Offset(-6.5, 3.8), Offset(-11.5 - gallop * 0.5, 10.5), stroke);
    canvas.drawLine(Offset(-4.0, 4.2), Offset(-6.5 + gallop * 0.6, 11.2), stroke);
    canvas.drawLine(Offset(5.5, 3.5), Offset(10.5 + gallop * 0.7, 9.8), stroke);
    canvas.drawLine(Offset(7.5, 3.2), Offset(13.5 - gallop * 0.4, 7.6), stroke);

    // Subtle Rudolph nose glow.
    canvas.drawCircle(
      const Offset(17.4, -8.4),
      2.8,
      Paint()..color = const Color(0xFFFF6B6B).withValues(alpha: 0.28 * fadeEdge),
    );
    canvas.drawCircle(
      const Offset(17.4, -8.4),
      1.3,
      Paint()..color = const Color(0xFFFF7A7A).withValues(alpha: 0.92 * fadeEdge),
    );

    canvas.restore();
    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // Diwali: Warm Golden Floating Sky Lanterns + Faint Embers
  // ---------------------------------------------------------------------------

  void _paintDiwali(Canvas canvas, Size size, double fadeEdge) {
    final warmGold = const Color(0xFFFFC95C);
    final warmAmber = const Color(0xFFFF8F3F);
    final alphaScale = fadeEdge * (claimed ? 0.45 : 0.92);

    // Companion smaller drifting lanterns.
    _drawLantern(
      canvas,
      Offset(spriteCenter.dx - 52, spriteCenter.dy + 6 + math.sin(progress * math.pi * 4) * 3),
      scale: 0.58,
      alpha: alphaScale * 0.62,
    );
    _drawLantern(
      canvas,
      Offset(spriteCenter.dx + 46, spriteCenter.dy - 4 + math.cos(progress * math.pi * 4) * 2.5),
      scale: 0.48,
      alpha: alphaScale * 0.50,
    );

    // Faint warm drifting embers.
    final emberPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 6; i++) {
      final frac = i / 5.0;
      final ex = spriteCenter.dx - 16 - frac * 54 + math.sin(progress * math.pi * 6 + i) * 4;
      final ey = spriteCenter.dy + 8 + math.cos(progress * math.pi * 5 + i * 1.4) * 6;
      emberPaint.color = (i.isEven ? warmGold : warmAmber)
          .withValues(alpha: (1.0 - frac) * 0.45 * fadeEdge);
      canvas.drawCircle(Offset(ex, ey), 1.0 + (1.0 - frac) * 1.1, emberPaint);
    }

    // Hero tappable lantern.
    _drawLantern(canvas, spriteCenter, scale: 1.0, alpha: alphaScale);
  }

  void _drawLantern(
    Canvas canvas,
    Offset center, {
    required double scale,
    required double alpha,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    // Soft outer halo.
    canvas.drawCircle(
      Offset.zero,
      18,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFCF6E).withValues(alpha: 0.34 * alpha),
            const Color(0xFFFF8F3F).withValues(alpha: 0.0),
          ],
        ).createShader(const Rect.fromLTWH(-18, -18, 36, 36)),
    );

    // Paper lantern silhouette.
    final body = Path()
      ..moveTo(-9, -10)
      ..quadraticBezierTo(-13, -1, -8, 10)
      ..lineTo(8, 10)
      ..quadraticBezierTo(13, -1, 9, -10)
      ..quadraticBezierTo(0, -14, -9, -10)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFB24C).withValues(alpha: 0.90 * alpha),
            const Color(0xFFFFE082).withValues(alpha: 0.96 * alpha),
          ],
        ).createShader(const Rect.fromLTWH(-12, -13, 24, 24)),
    );

    // Inner vertical rib hint.
    canvas.drawLine(
      const Offset(0, -11),
      const Offset(0, 9.5),
      Paint()
        ..color = const Color(0xFFC46D1F).withValues(alpha: 0.25 * alpha)
        ..strokeWidth = 0.9,
    );

    // Base rim + warm core flame dot.
    canvas.drawLine(
      const Offset(-6.5, 10),
      const Offset(6.5, 10),
      Paint()
        ..color = const Color(0xFF9A5218).withValues(alpha: 0.65 * alpha)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(0, 6.2),
      2.6,
      Paint()..color = const Color(0xFFFFF8DC).withValues(alpha: 0.92 * alpha),
    );

    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // New Year: Subtle Mini Corner Firework Sparks + Gliding Sparkler Orb
  // ---------------------------------------------------------------------------

  void _paintNewYear(Canvas canvas, Size size, double fadeEdge) {
    // Subtle corner firework bursts popping gently near top corners.
    final leftPhase = (progress * 2.2) % 1.0;
    final rightPhase = ((progress * 2.2) + 0.5) % 1.0;
    _drawMiniFirework(
      canvas,
      const Offset(34, 20),
      leftPhase,
      const Color(0xFFF5C76B),
      fadeEdge,
    );
    _drawMiniFirework(
      canvas,
      Offset(size.width - 34, 22),
      rightPhase,
      palette.accent,
      fadeEdge,
    );

    // Gliding celebratory sparkler comet.
    final gold = const Color(0xFFF5C76B);
    final tailRect = Rect.fromPoints(
      Offset(spriteCenter.dx - 52, spriteCenter.dy),
      spriteCenter,
    );
    canvas.drawLine(
      Offset(spriteCenter.dx - 52, spriteCenter.dy),
      spriteCenter,
      Paint()
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            gold.withValues(alpha: 0.0),
            gold.withValues(alpha: 0.55 * fadeEdge),
          ],
        ).createShader(tailRect),
    );

    _drawFourPointStar(
      canvas,
      spriteCenter,
      radius: claimed ? 5.0 : 8.5,
      color: gold.withValues(alpha: fadeEdge * (claimed ? 0.4 : 0.95)),
    );
  }

  void _drawMiniFirework(
    Canvas canvas,
    Offset center,
    double phase,
    Color color,
    double fadeEdge,
  ) {
    final radius = 4.0 + Curves.easeOut.transform(phase) * 16.0;
    final alpha = (1.0 - phase) * 0.52 * fadeEdge;
    if (alpha <= 0.01) return;

    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    const rays = 8;
    for (var i = 0; i < rays; i++) {
      final angle = (i / rays) * math.pi * 2;
      final inner = radius * 0.35;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        ),
        paint,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Default (Year-Round): Calm Mini Glowing Comet Arrow
  // ---------------------------------------------------------------------------

  void _paintCometArrow(Canvas canvas, Size size, double fadeEdge) {
    final accent = palette.accent;
    final alpha = fadeEdge * (claimed ? 0.38 : 0.88);
    final tailLen = 58.0;

    final tailStart = Offset(spriteCenter.dx - tailLen, spriteCenter.dy);
    final tailEnd = Offset(spriteCenter.dx + 4, spriteCenter.dy);
    canvas.drawLine(
      tailStart,
      tailEnd,
      Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            accent.withValues(alpha: 0.0),
            accent.withValues(alpha: 0.50 * alpha),
          ],
        ).createShader(Rect.fromPoints(tailStart, tailEnd)),
    );

    // Sleek soft halo.
    canvas.drawCircle(
      Offset(spriteCenter.dx + 6, spriteCenter.dy),
      11,
      Paint()..color = accent.withValues(alpha: 0.14 * alpha),
    );

    // Crisp minimalist arrow head pointing right.
    final arrowPath = Path()
      ..moveTo(spriteCenter.dx + 14, spriteCenter.dy)
      ..lineTo(spriteCenter.dx + 1, spriteCenter.dy - 6.5)
      ..lineTo(spriteCenter.dx + 4.5, spriteCenter.dy)
      ..lineTo(spriteCenter.dx + 1, spriteCenter.dy + 6.5)
      ..close();
    canvas.drawPath(
      arrowPath,
      Paint()..color = accent.withValues(alpha: alpha),
    );
  }

  // ---------------------------------------------------------------------------
  // Tap Easter Egg Sparkle Burst
  // ---------------------------------------------------------------------------

  void _paintSparkleBurst(Canvas canvas, Offset origin, double t) {
    final eased = Curves.easeOutCubic.transform(t);
    final alpha = (1.0 - t).clamp(0.0, 1.0);
    final gold = const Color(0xFFF5C76B);
    final cyan = palette.accent;

    const count = 10;
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 + 0.25;
      final dist = 6.0 + eased * (22.0 + (i % 3) * 6.0);
      final pos = Offset(
        origin.dx + math.cos(angle) * dist,
        origin.dy + math.sin(angle) * dist,
      );
      final color = (i.isEven ? gold : cyan).withValues(alpha: alpha * 0.92);
      if (i % 2 == 0) {
        _drawFourPointStar(canvas, pos, radius: 3.4 * (1.0 - t * 0.5), color: color);
      } else {
        canvas.drawCircle(pos, 2.0 * (1.0 - t * 0.45), Paint()..color = color);
      }
    }
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center, {
    required double radius,
    required Color color,
  }) {
    final inner = radius * 0.34;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + inner, center.dy - inner)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + inner, center.dy + inner)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - inner, center.dy + inner)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - inner, center.dy - inner)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SeasonalFlybyPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isGliding != isGliding ||
        oldDelegate.claimed != claimed ||
        oldDelegate.sparkleProgress != sparkleProgress ||
        oldDelegate.event != event ||
        oldDelegate.palette.id != palette.id;
  }
}
