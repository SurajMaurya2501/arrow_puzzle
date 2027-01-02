import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Immutable UI state driving [GameTransitionLoader].
@immutable
class TransitionOverlayState {
  final bool isVisible;
  final String label;

  const TransitionOverlayState({
    required this.isVisible,
    required this.label,
  });

  const TransitionOverlayState.hidden()
      : isVisible = false,
        label = '';
}

/// Sleek, theme-aware loading/transition overlay rendered with crisp vector
/// chevrons so level generation, resets, Daily Puzzle loads, and navigation
/// never feel frozen.
class GameTransitionLoader extends StatefulWidget {
  final ValueListenable<TransitionOverlayState> stateListenable;
  final ArrowPalette palette;

  const GameTransitionLoader({
    super.key,
    required this.stateListenable,
    required this.palette,
  });

  @override
  State<GameTransitionLoader> createState() => _GameTransitionLoaderState();
}

class _GameTransitionLoaderState extends State<GameTransitionLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _chevronController;
  bool _isRendered = false;
  String _activeLabel = '';

  @override
  void initState() {
    super.initState();
    _chevronController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _syncFromState(widget.stateListenable.value, initial: true);
    widget.stateListenable.addListener(_onStateChanged);
  }

  @override
  void didUpdateWidget(covariant GameTransitionLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stateListenable != widget.stateListenable) {
      oldWidget.stateListenable.removeListener(_onStateChanged);
      widget.stateListenable.addListener(_onStateChanged);
      _syncFromState(widget.stateListenable.value);
    }
  }

  @override
  void dispose() {
    widget.stateListenable.removeListener(_onStateChanged);
    _chevronController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    _syncFromState(widget.stateListenable.value);
  }

  void _syncFromState(TransitionOverlayState state, {bool initial = false}) {
    if (state.isVisible) {
      _activeLabel = state.label;
      if (!_chevronController.isAnimating) {
        _chevronController.repeat();
      }
      if (!_isRendered) {
        _isRendered = true;
        if (!initial && mounted) setState(() {});
      } else if (!initial && mounted) {
        setState(() {});
      }
    } else if (!initial && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.stateListenable.value;
    final palette = widget.palette;
    final visible = state.isVisible;
    final displayLabel = visible ? state.label : _activeLabel;

    if (!visible && !_isRendered) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: AbsorbPointer(
        absorbing: visible,
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: Duration(milliseconds: visible ? 120 : 160),
            curve: visible ? Curves.easeOutCubic : Curves.easeInCubic,
            onEnd: () {
              if (!widget.stateListenable.value.isVisible && mounted) {
                _chevronController.stop();
                setState(() {
                  _isRendered = false;
                });
              }
            },
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
              child: ColoredBox(
                color: palette.background.withValues(
                  alpha: palette.isDark ? 0.62 : 0.56,
                ),
                child: Center(
                  child: AnimatedScale(
                    scale: visible ? 1.0 : 0.94,
                    duration: Duration(milliseconds: visible ? 140 : 160),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface.withValues(
                          alpha: palette.isDark ? 0.94 : 0.96,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: palette.boardBorder,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.shadow,
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                          BoxShadow(
                            color: palette.accent.withValues(
                              alpha: palette.isDark ? 0.14 : 0.09,
                            ),
                            blurRadius: 18,
                            spreadRadius: 0.5,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 34,
                            height: 20,
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _PulsingChevronsPainter(
                                  progress: _chevronController,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            displayLabel,
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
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

/// Draws 3 crisp vector chevrons gliding right with a smooth pulsing wave.
class _PulsingChevronsPainter extends CustomPainter {
  final Animation<double> progress;
  final Color color;

  _PulsingChevronsPainter({
    required this.progress,
    required this.color,
  }) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.5;
    final chevronW = 6.2;
    final chevronH = 6.4;
    final spacing = 9.0;
    final startX = (size.width - spacing * 2) * 0.5 - chevronW * 0.35;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final phase = progress.value * math.pi * 2;
    final drift = math.sin(phase) * 1.8;

    for (var i = 0; i < 3; i++) {
      // Staggered brightness wave traveling left → right.
      final wave = 0.5 + 0.5 * math.sin(phase - i * 0.95);
      final alpha = 0.25 + wave * 0.75;
      final x = startX + i * spacing + drift;

      paint.color = color.withValues(alpha: alpha);
      final path = Path()
        ..moveTo(x, cy - chevronH)
        ..lineTo(x + chevronW, cy)
        ..lineTo(x, cy + chevronH);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PulsingChevronsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}
