import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/palette.dart';

/// Metadata describing a single slide inside the How to Play guide.
@immutable
class _GuideSlideData {
  final String key;
  final String title;
  final String description;
  final String badgeLabel;
  final int index;

  const _GuideSlideData({
    required this.key,
    required this.title,
    required this.description,
    required this.badgeLabel,
    required this.index,
  });
}

const List<_GuideSlideData> _kGuideSlides = [
  _GuideSlideData(
    key: 'standard',
    title: 'Clear the Path',
    description: 'Tap an arrow with an open path to escape.',
    badgeLabel: 'BASICS',
    index: 0,
  ),
  _GuideSlideData(
    key: 'key_lock',
    title: 'Key & Lock',
    description: 'Free the Key arrow first to unlock its pair.',
    badgeLabel: 'MECHANIC',
    index: 1,
  ),
  _GuideSlideData(
    key: 'pivot',
    title: 'Pivot Arrows',
    description: 'Tap to rotate 90° safely, then escape.',
    badgeLabel: 'MECHANIC',
    index: 2,
  ),
  _GuideSlideData(
    key: 'deflector',
    title: 'Deflector Mirrors',
    description: 'Arrows bounce 90° off angled mirrors.',
    badgeLabel: 'MECHANIC',
    index: 3,
  ),
  _GuideSlideData(
    key: 'twin',
    title: 'Twin Arrows',
    description: 'Linked pairs launch together when both are clear.',
    badgeLabel: 'MECHANIC',
    index: 4,
  ),
];

const List<_GuideSlideData> _kExtraMechanicSlides = [
  _GuideSlideData(
    key: 'fragile_mirror',
    title: 'Fragile Mirrors',
    description: 'Cracked ice mirrors bounce one arrow, then shatter.',
    badgeLabel: 'MECHANIC',
    index: 5,
  ),
  _GuideSlideData(
    key: 'toggle_gates',
    title: 'Toggle Gates',
    description: 'Free a tagged arrow to flip Blue and Amber gates.',
    badgeLabel: 'MECHANIC',
    index: 6,
  ),
];

/// Returns the slide metadata matching a mechanic key, or `null` if unknown.
_GuideSlideData? _slideForMechanic(String mechanicKey) {
  for (final slide in _kGuideSlides) {
    if (slide.key == mechanicKey) return slide;
  }
  for (final slide in _kExtraMechanicSlides) {
    if (slide.key == mechanicKey) return slide;
  }
  return null;
}

/// Returns the slide index matching a mechanic key, or `null` if unknown.
int? _slideIndexForMechanic(String mechanicKey) =>
    _slideForMechanic(mechanicKey)?.index;

/// Presents the full 5-slide animated "How to Play" carousel modal.
/// Returns `true` if the user completed the carousel via the final button,
/// or `false` if they skipped or dismissed it.
Future<bool> showHowToPlayCarousel({
  required BuildContext context,
  required ArrowPalette palette,
  int initialPage = 0,
  String finalButtonLabel = "Let's Play",
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss How to Play',
    barrierColor: Colors.black.withValues(alpha: palette.isDark ? 0.68 : 0.45),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return HowToPlayOverlay(
        palette: palette,
        initialPage: initialPage.clamp(0, _kGuideSlides.length - 1),
        finalButtonLabel: finalButtonLabel,
        onClose: ({bool completed = false}) =>
            Navigator.of(ctx).pop(completed),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}

/// Presents a single contextual mechanic card modal with a "Got it" button.
Future<void> showMechanicTipModal({
  required BuildContext context,
  required ArrowPalette palette,
  required String mechanicKey,
}) {
  final slideIdx = _slideIndexForMechanic(mechanicKey);
  if (slideIdx == null) return Future<void>.value();

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss tip',
    barrierColor: Colors.black.withValues(alpha: palette.isDark ? 0.68 : 0.45),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return HowToPlayOverlay(
        palette: palette,
        singleMechanicKey: mechanicKey,
        onClose: ({bool completed = false}) => Navigator.of(ctx).pop(),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Sleek, rounded, theme-aware modal card hosting either the full 5-slide
/// animated "How to Play" carousel or a single first-encounter mechanic card.
class HowToPlayOverlay extends StatefulWidget {
  final ArrowPalette palette;
  final int initialPage;
  final String? singleMechanicKey;
  final String finalButtonLabel;
  final void Function({bool completed}) onClose;

  const HowToPlayOverlay({
    super.key,
    required this.palette,
    this.initialPage = 0,
    this.singleMechanicKey,
    this.finalButtonLabel = "Let's Play",
    required this.onClose,
  });

  @override
  State<HowToPlayOverlay> createState() => _HowToPlayOverlayState();
}

class _HowToPlayOverlayState extends State<HowToPlayOverlay> {
  PageController? _pageController;
  late int _currentPage;

  bool get _isSingleMode => widget.singleMechanicKey != null;

  _GuideSlideData get _singleSlide {
    return _slideForMechanic(widget.singleMechanicKey ?? '') ?? _kGuideSlides.first;
  }

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, _kGuideSlides.length - 1);
    if (!_isSingleMode) {
      _pageController = PageController(initialPage: _currentPage);
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    final target = index.clamp(0, _kGuideSlides.length - 1);
    if (target == _currentPage) return;
    HapticFeedback.selectionClick();
    _pageController?.animateToPage(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _handlePageChanged(int index) {
    if (_currentPage == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentPage = index);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final screenH = MediaQuery.sizeOf(context).height;
    final compact = screenH < 680;
    final cardPadding = compact ? 18.0 : 22.0;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 372,
              maxHeight: math.min(540.0, screenH - 48),
            ),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: palette.boardBorder,
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 32,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: palette.accent.withValues(
                        alpha: palette.isDark ? 0.12 : 0.08,
                      ),
                      blurRadius: 40,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: _isSingleMode
                    ? _buildSingleContent(palette, compact)
                    : _buildCarouselContent(palette, compact),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSingleContent(ArrowPalette palette, bool compact) {
    final slide = _singleSlide;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top row: New Mechanic badge + subtle close icon
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _BadgeChip(
              palette: palette,
              label: 'NEW MECHANIC',
              accentColor: _accentForSlide(palette, slide.key),
            ),
            IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                widget.onClose();
              },
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                foregroundColor: palette.inkMuted,
                minimumSize: const Size(34, 34),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
        SizedBox(height: compact ? 10 : 14),
        _GuideSlideCardBody(
          slide: slide,
          palette: palette,
          compact: compact,
        ),
        SizedBox(height: compact ? 16 : 22),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              widget.onClose();
            },
            style: FilledButton.styleFrom(
              backgroundColor: palette.ink,
              foregroundColor: palette.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              'Got it',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCarouselContent(ArrowPalette palette, bool compact) {
    final isFirst = _currentPage == 0;
    final isLast = _currentPage == _kGuideSlides.length - 1;
    final activeSlide = _kGuideSlides[_currentPage];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top header: title + Skip button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BadgeChip(
                  palette: palette,
                  label: activeSlide.badgeLabel,
                  accentColor: _accentForSlide(palette, activeSlide.key),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_currentPage + 1}/${_kGuideSlides.length}',
                  style: TextStyle(
                    color: palette.inkSubtle,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                widget.onClose();
              },
              style: TextButton.styleFrom(
                foregroundColor: palette.inkMuted,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: const Size(44, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Skip',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: compact ? 8 : 12),

        // Swipeable slides — sized cleanly via AspectRatio inside Flexible
        Flexible(
          child: SizedBox(
            height: compact ? 292 : 340,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _kGuideSlides.length,
              onPageChanged: _handlePageChanged,
              itemBuilder: (context, index) {
                return _GuideSlideCardBody(
                  slide: _kGuideSlides[index],
                  palette: palette,
                  compact: compact,
                );
              },
            ),
          ),
        ),

        SizedBox(height: compact ? 10 : 14),

        // Animated page indicator dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_kGuideSlides.length, (i) {
            final active = i == _currentPage;
            return GestureDetector(
              onTap: () => _goToPage(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: active ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: active
                        ? _accentForSlide(palette, _kGuideSlides[i].key)
                        : palette.boardBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            );
          }),
        ),

        SizedBox(height: compact ? 12 : 16),

        // Navigation buttons: Back | Next / Let's Play
        Row(
          children: [
            AnimatedOpacity(
              opacity: isFirst ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 180),
              child: IgnorePointer(
                ignoring: isFirst,
                child: OutlinedButton(
                  onPressed: () => _goToPage(_currentPage - 1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.inkMuted,
                    side: BorderSide(color: palette.boardBorder),
                    minimumSize: const Size(86, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 46,
                child: FilledButton(
                  onPressed: () {
                    if (isLast) {
                      HapticFeedback.lightImpact();
                      widget.onClose(completed: true);
                    } else {
                      _goToPage(_currentPage + 1);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.ink,
                    foregroundColor: palette.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isLast ? widget.finalButtonLabel : 'Next',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.15,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        isLast
                            ? Icons.play_arrow_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _accentForSlide(ArrowPalette palette, String key) {
    final theme = palette.theme;
    return switch (key) {
      'key_lock' => theme.keyArrowColor,
      'pivot' => theme.pivotArrowColor,
      'deflector' => theme.deflectorColor,
      'fragile_mirror' => const Color(0xFF7FD8FF),
      'toggle_gates' => const Color(0xFF42A5F5),
      'twin' => theme.twinLinkColor,
      _ => palette.accent,
    };
  }
}

class _BadgeChip extends StatelessWidget {
  final ArrowPalette palette;
  final String label;
  final Color accentColor;

  const _BadgeChip({
    required this.palette,
    required this.label,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: palette.isDark ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accentColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _GuideSlideCardBody extends StatelessWidget {
  final _GuideSlideData slide;
  final ArrowPalette palette;
  final bool compact;

  const _GuideSlideCardBody({
    required this.slide,
    required this.palette,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: AspectRatio(
            aspectRatio: compact ? 1.48 : 1.38,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: palette.boardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.boardBorder, width: 1.2),
              ),
              clipBehavior: Clip.antiAlias,
              child: _MiniMechanicCanvas(
                mechanicKey: slide.key,
                palette: palette,
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 12 : 16),
        Text(
          slide.title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.ink,
            fontSize: compact ? 19 : 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            slide.description,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.inkMuted,
              fontSize: compact ? 13 : 13.8,
              height: 1.35,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// Hosts an isolated 60fps looping [CustomPainter] wrapped in a [RepaintBoundary]
/// so animations never trigger parent widget rebuilds.
class _MiniMechanicCanvas extends StatefulWidget {
  final String mechanicKey;
  final ArrowPalette palette;

  const _MiniMechanicCanvas({
    required this.mechanicKey,
    required this.palette,
  });

  @override
  State<_MiniMechanicCanvas> createState() => _MiniMechanicCanvasState();
}

class _MiniMechanicCanvasState extends State<_MiniMechanicCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration _durationForKey(String key) => switch (key) {
        'standard' => const Duration(milliseconds: 3000),
        'key_lock' => const Duration(milliseconds: 3600),
        'pivot' => const Duration(milliseconds: 3400),
        'deflector' => const Duration(milliseconds: 3200),
        'twin' => const Duration(milliseconds: 2800),
        _ => const Duration(milliseconds: 3000),
      };

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForKey(widget.mechanicKey),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant _MiniMechanicCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mechanicKey != widget.mechanicKey) {
      _controller
        ..duration = _durationForKey(widget.mechanicKey)
        ..forward(from: 0)
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _MiniMechanicPainter(
          mechanicKey: widget.mechanicKey,
          palette: widget.palette,
          animation: _controller,
        ),
      ),
    );
  }
}

/// Renders each of the 5 looping mini-board tutorial demonstrations using the
/// active [ArrowPalette] / [ArrowTheme] colors.
class _MiniMechanicPainter extends CustomPainter {
  final String mechanicKey;
  final ArrowPalette palette;
  final Animation<double> animation;

  _MiniMechanicPainter({
    required this.mechanicKey,
    required this.palette,
    required this.animation,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final cell = math.min(size.width, size.height) / 3.9;
    final gridW = cell * 3;
    final gridH = cell * 3;
    final origin = Offset(
      (size.width - gridW) * 0.5,
      (size.height - gridH) * 0.5,
    );

    Offset cellCenter(int row, int col) => Offset(
          origin.dx + (col + 0.5) * cell,
          origin.dy + (row + 0.5) * cell,
        );

    // Subtle 3x3 dot grid matching the real ArrowFlow board.
    final dotPaint = Paint()
      ..color = palette.gridDot.withValues(alpha: 0.78)
      ..style = PaintingStyle.fill;
    final dotR = (cell * 0.055).clamp(2.0, 3.4);
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        canvas.drawCircle(cellCenter(r, c), dotR, dotPaint);
      }
    }

    switch (mechanicKey) {
      case 'standard':
        _paintStandard(canvas, size, cell, cellCenter, t);
      case 'key_lock':
        _paintKeyLock(canvas, size, cell, cellCenter, t);
      case 'pivot':
        _paintPivot(canvas, size, cell, cellCenter, t);
      case 'deflector':
        _paintDeflector(canvas, size, cell, cellCenter, t);
      case 'fragile_mirror':
        _paintFragileMirror(canvas, size, cell, cellCenter, t);
      case 'toggle_gates':
        _paintToggleGates(canvas, size, cell, cellCenter, t);
      case 'twin':
        _paintTwin(canvas, size, cell, cellCenter, t);
    }
  }

  // ---------------------------------------------------------------------------
  // Slide 1: Clear the Path (Standard Arrow)
  // ---------------------------------------------------------------------------
  void _paintStandard(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final clearHome = cellCenter(0, 0);
    final blockedHome = cellCenter(1, 1);
    final blockerHome = cellCenter(1, 2);

    // Static blocker arrow pointing UP at (1, 2).
    _drawArrow(
      canvas,
      center: blockerHome,
      cell: cell,
      angle: -math.pi / 2,
      color: palette.inkMuted.withValues(alpha: 0.75),
    );

    // Clear white/ink arrow at (0, 0) pointing RIGHT.
    double clearX = 0;
    double clearOpacity = 1;
    double clearScale = 1;
    double clearTrailAlpha = 0;
    if (t >= 0.14 && t < 0.56) {
      final p = ((t - 0.14) / 0.42).clamp(0.0, 1.0);
      final ease = Curves.easeInCubic.transform(p);
      clearX = ease * (size.width - clearHome.dx + cell * 0.9);
      clearOpacity = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);
      clearTrailAlpha = math.sin(p * math.pi) * 0.45;
    } else if (t >= 0.56 && t < 0.84) {
      clearOpacity = 0;
    } else if (t >= 0.84) {
      final p = ((t - 0.84) / 0.16).clamp(0.0, 1.0);
      clearScale = Curves.easeOutBack.transform(p);
      clearOpacity = p;
    }

    if (t >= 0.04 && t < 0.22) {
      final rp = (t - 0.04) / 0.18;
      _drawTapRing(canvas, clearHome, cell * (0.28 + rp * 0.34), palette.accent, 1.0 - rp);
    }

    final clearPos = clearHome + Offset(clearX, 0);
    if (clearTrailAlpha > 0.01) {
      _drawTrail(
        canvas,
        start: Offset(math.max(clearHome.dx, clearPos.dx - cell * 1.6), clearHome.dy),
        end: clearPos,
        color: palette.accent.withValues(alpha: clearTrailAlpha),
        strokeWidth: cell * 0.09,
      );
    }
    if (clearOpacity > 0.01) {
      _drawArrow(
        canvas,
        center: clearPos,
        cell: cell * clearScale,
        angle: 0,
        color: palette.theme.standardArrowColor.withValues(alpha: clearOpacity),
      );
    }

    // Blocked arrow at (1, 1) pointing RIGHT into blocker at (1, 2).
    double shakeX = 0;
    Color blockedColor = palette.theme.standardArrowColor;
    if (t >= 0.50 && t < 0.66) {
      final rp = (t - 0.50) / 0.16;
      _drawTapRing(canvas, blockedHome, cell * (0.26 + rp * 0.30), palette.error, (1.0 - rp) * 0.85);
    }
    if (t >= 0.56 && t < 0.82) {
      final p = (t - 0.56) / 0.26;
      shakeX = math.sin(p * math.pi * 5) * (1.0 - p) * cell * 0.13;
      final tint = math.sin(p * math.pi);
      blockedColor = Color.lerp(palette.theme.standardArrowColor, palette.error, tint * 0.92)!;
    }

    _drawArrow(
      canvas,
      center: blockedHome + Offset(shakeX, 0),
      cell: cell,
      angle: 0,
      color: blockedColor,
    );
  }

  // ---------------------------------------------------------------------------
  // Slide 2: Key & Lock Arrows
  // ---------------------------------------------------------------------------
  void _paintKeyLock(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final keyHome = cellCenter(1, 0);
    final lockHome = cellCenter(1, 2);
    final keyColor = palette.theme.keyArrowColor;
    final lockColor = palette.theme.lockedArrowColor;

    // 1. Key arrow escapes UP
    double keyY = 0;
    double keyOpacity = 1;
    double keyScale = 1;
    if (t >= 0.12 && t < 0.42) {
      final p = (t - 0.12) / 0.30;
      final ease = Curves.easeInCubic.transform(p);
      keyY = -ease * (keyHome.dy + cell * 0.85);
      keyOpacity = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);
      _drawTrail(
        canvas,
        start: Offset(keyHome.dx, math.min(keyHome.dy, keyHome.dy + keyY + cell * 1.4)),
        end: Offset(keyHome.dx, keyHome.dy + keyY),
        color: keyColor.withValues(alpha: math.sin(p * math.pi) * 0.45),
        strokeWidth: cell * 0.085,
      );
    } else if (t >= 0.42 && t < 0.90) {
      keyOpacity = 0;
    } else if (t >= 0.90) {
      final p = (t - 0.90) / 0.10;
      keyScale = Curves.easeOutBack.transform(p);
      keyOpacity = p;
    }

    if (t >= 0.03 && t < 0.18) {
      final rp = (t - 0.03) / 0.15;
      _drawTapRing(canvas, keyHome, cell * (0.28 + rp * 0.32), keyColor, 1.0 - rp);
    }

    if (keyOpacity > 0.01) {
      _drawArrow(
        canvas,
        center: keyHome + Offset(0, keyY),
        cell: cell * keyScale,
        angle: -math.pi / 2,
        color: keyColor.withValues(alpha: keyOpacity),
        isKey: true,
      );
    }

    // 2. Glowing pulse connecting Key -> Locked arrow
    if (t >= 0.34 && t < 0.62) {
      final p = (t - 0.34) / 0.28;
      final eased = Curves.easeInOutCubic.transform(p);
      final control = Offset((keyHome.dx + lockHome.dx) * 0.5, keyHome.dy - cell * 0.85);
      final pulsePos = _quadBezier(keyHome, control, lockHome, eased);
      final lineAlpha = math.sin(p * math.pi) * 0.55;

      final arcPath = Path()
        ..moveTo(keyHome.dx, keyHome.dy)
        ..quadraticBezierTo(control.dx, control.dy, lockHome.dx, lockHome.dy);
      canvas.drawPath(
        arcPath,
        Paint()
          ..color = keyColor.withValues(alpha: lineAlpha * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );

      canvas.drawCircle(
        pulsePos,
        cell * 0.13,
        Paint()
          ..color = keyColor.withValues(alpha: lineAlpha * 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawCircle(
        pulsePos,
        cell * 0.065,
        Paint()..color = Color.lerp(keyColor, Colors.white, 0.45)!.withValues(alpha: math.sin(p * math.pi)),
      );
    }

    // 3. Locked arrow unlocks & escapes RIGHT
    final isUnlocked = t >= 0.58 && t < 0.90;
    double lockX = 0;
    double lockOpacity = 1;
    double lockScale = 1;
    if (t >= 0.66 && t < 0.90) {
      final p = (t - 0.66) / 0.24;
      final ease = Curves.easeInCubic.transform(p);
      lockX = ease * (size.width - lockHome.dx + cell * 0.9);
      lockOpacity = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);
      _drawTrail(
        canvas,
        start: Offset(math.max(lockHome.dx, lockHome.dx + lockX - cell * 1.4), lockHome.dy),
        end: Offset(lockHome.dx + lockX, lockHome.dy),
        color: lockColor.withValues(alpha: math.sin(p * math.pi) * 0.45),
        strokeWidth: cell * 0.085,
      );
    } else if (t >= 0.90) {
      final p = (t - 0.90) / 0.10;
      lockScale = Curves.easeOutBack.transform(p);
      lockOpacity = p;
    }

    // Unlock pop ring
    if (t >= 0.54 && t < 0.72) {
      final rp = (t - 0.54) / 0.18;
      _drawTapRing(canvas, lockHome, cell * (0.28 + rp * 0.42), lockColor, 1.0 - rp);
    }

    if (lockOpacity > 0.01) {
      final pos = lockHome + Offset(lockX, 0);
      _drawArrow(
        canvas,
        center: pos,
        cell: cell * lockScale,
        angle: 0,
        color: lockColor.withValues(alpha: lockOpacity * (isUnlocked ? 1.0 : 0.72)),
      );
      if (t < 0.62) {
        final openProgress = t >= 0.52 ? ((t - 0.52) / 0.10).clamp(0.0, 1.0) : 0.0;
        _drawPadlock(
          canvas,
          center: pos + Offset(0, -cell * 0.34),
          size: cell * 0.24,
          color: lockColor,
          openProgress: openProgress,
          opacity: (1.0 - openProgress) * lockOpacity,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Slide 3: Rotational / Pivot Arrows
  // ---------------------------------------------------------------------------
  void _paintPivot(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final pivotHome = cellCenter(1, 1);
    final blockerHome = cellCenter(1, 2);
    final pivotColor = palette.theme.pivotArrowColor;

    // Static blocker at (1, 2) pointing LEFT/UP so right lane is blocked.
    _drawArrow(
      canvas,
      center: blockerHome,
      cell: cell,
      angle: -math.pi / 2,
      color: palette.inkMuted.withValues(alpha: 0.7),
    );

    // Pivot starts pointing RIGHT (0 rad), rotates 90° CW to DOWN (pi/2), then escapes DOWN.
    double angle = 0;
    double offsetY = 0;
    double opacity = 1;
    double scale = 1;

    if (t >= 0.12 && t < 0.26) {
      final rp = (t - 0.12) / 0.14;
      _drawTapRing(canvas, pivotHome, cell * (0.28 + rp * 0.32), pivotColor, 1.0 - rp);
    }

    if (t >= 0.16 && t < 0.42) {
      final p = (t - 0.16) / 0.26;
      angle = Curves.easeOutBack.transform(p) * (math.pi / 2);
    } else if (t >= 0.42 && t < 0.88) {
      angle = math.pi / 2;
    }

    if (t >= 0.46 && t < 0.60) {
      final rp = (t - 0.46) / 0.14;
      _drawTapRing(canvas, pivotHome, cell * (0.28 + rp * 0.32), palette.accent, 1.0 - rp);
    }

    if (t >= 0.54 && t < 0.86) {
      final p = (t - 0.54) / 0.32;
      final ease = Curves.easeInCubic.transform(p);
      offsetY = ease * (size.height - pivotHome.dy + cell * 0.85);
      opacity = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);
      _drawTrail(
        canvas,
        start: Offset(pivotHome.dx, math.max(pivotHome.dy, pivotHome.dy + offsetY - cell * 1.4)),
        end: Offset(pivotHome.dx, pivotHome.dy + offsetY),
        color: pivotColor.withValues(alpha: math.sin(p * math.pi) * 0.45),
        strokeWidth: cell * 0.085,
      );
    } else if (t >= 0.86 && t < 0.90) {
      opacity = 0;
    } else if (t >= 0.90) {
      final p = (t - 0.90) / 0.10;
      angle = 0;
      scale = Curves.easeOutBack.transform(p);
      opacity = p;
    }

    if (opacity > 0.01) {
      _drawArrow(
        canvas,
        center: pivotHome + Offset(0, offsetY),
        cell: cell * scale,
        angle: angle,
        color: pivotColor.withValues(alpha: opacity),
        isPivot: true,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Slide 4: Deflector Mirrors (`/` & `\`)
  // ---------------------------------------------------------------------------
  void _paintDeflector(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final start = cellCenter(2, 0);
    final mirror = cellCenter(2, 2);
    final deflColor = palette.theme.deflectorColor;
    final arrowColor = palette.theme.standardArrowColor;

    // Spark flash intensity when arrow hits the `/` mirror.
    double flash = 0;
    if (t >= 0.44 && t < 0.72) {
      flash = 1.0 - ((t - 0.44) / 0.28);
      flash = flash * flash;
    }

    // Draw `/` deflector mirror at (2, 2).
    _drawDeflectorSlash(canvas, mirror, cell, deflColor, flash);

    if (t >= 0.04 && t < 0.18) {
      final rp = (t - 0.04) / 0.14;
      _drawTapRing(canvas, start, cell * (0.28 + rp * 0.30), deflColor, 1.0 - rp);
    }

    // Arrow travels RIGHT -> mirror -> bounces 90° UP off the top edge.
    Offset pos = start;
    double angle = 0;
    double opacity = 1;
    double scale = 1;

    if (t >= 0.14 && t < 0.46) {
      final p = (t - 0.14) / 0.32;
      pos = Offset.lerp(start, mirror, p)!;
      angle = 0;
      _drawTrail(
        canvas,
        start: Offset(math.max(start.dx, pos.dx - cell * 1.4), start.dy),
        end: pos,
        color: deflColor.withValues(alpha: 0.42),
        strokeWidth: cell * 0.085,
      );
    } else if (t >= 0.46 && t < 0.84) {
      final p = (t - 0.46) / 0.38;
      final endY = -cell * 0.75;
      pos = Offset(mirror.dx, mirror.dy + (endY - mirror.dy) * p);
      angle = -math.pi / 2;
      opacity = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);

      // L-shaped fading glow trail around the bounce corner.
      final trailAlpha = (1.0 - p) * 0.52;
      final trailPath = Path()
        ..moveTo(start.dx, start.dy)
        ..lineTo(mirror.dx, mirror.dy)
        ..lineTo(pos.dx, pos.dy);
      canvas.drawPath(
        trailPath,
        Paint()
          ..color = deflColor.withValues(alpha: trailAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.08
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else if (t >= 0.84 && t < 0.90) {
      opacity = 0;
    } else if (t >= 0.90) {
      final p = (t - 0.90) / 0.10;
      scale = Curves.easeOutBack.transform(p);
      opacity = p;
    }

    // Crisp spark burst on bounce.
    if (flash > 0.02) {
      final sp = 1.0 - (t - 0.44) / 0.28;
      final r = (1.0 - sp) * cell * 0.48;
      final sparkPaint = Paint()
        ..color = Color.lerp(deflColor, Colors.white, 0.55)!.withValues(alpha: sp * 0.9)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 6; i++) {
        final a = i * (math.pi / 3) + 0.3;
        final p1 = mirror + Offset(math.cos(a) * r * 0.45, math.sin(a) * r * 0.45);
        final p2 = mirror + Offset(math.cos(a) * r, math.sin(a) * r);
        canvas.drawLine(p1, p2, sparkPaint);
      }
      _drawTapRing(canvas, mirror, cell * (0.18 + (1.0 - sp) * 0.36), deflColor, sp * 0.75);
    }

    if (opacity > 0.01) {
      _drawArrow(
        canvas,
        center: pos,
        cell: cell * scale,
        angle: angle,
        color: arrowColor.withValues(alpha: opacity),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Extra Slide: Fragile One-Time Mirror
  // ---------------------------------------------------------------------------
  void _paintFragileMirror(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final start = cellCenter(2, 0);
    final mirror = cellCenter(2, 2);
    const iceColor = Color(0xFF9BE7FF);

    if (t < 0.48) {
      final extent = cell * 0.30;
      final p1 = Offset(mirror.dx - extent, mirror.dy + extent);
      final p2 = Offset(mirror.dx + extent, mirror.dy - extent);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = iceColor.withValues(alpha: 0.85)
          ..strokeWidth = (cell * 0.095).clamp(3.0, 5.2)
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        mirror + Offset(-cell * 0.09, -cell * 0.09),
        mirror + Offset(cell * 0.09, cell * 0.09),
        Paint()
          ..color = const Color(0xFF1E5F7A).withValues(alpha: 0.72)
          ..strokeWidth = 1.6,
      );
    } else if (t < 0.82) {
      final sp = ((t - 0.48) / 0.34).clamp(0.0, 1.0);
      final alpha = 1.0 - sp;
      final shardPaint = Paint()..color = iceColor.withValues(alpha: alpha);
      for (var i = 0; i < 6; i++) {
        final a = i * (math.pi / 3) + 0.4;
        final d = sp * cell * 0.55;
        final pos = mirror + Offset(math.cos(a) * d, math.sin(a) * d);
        canvas.drawCircle(pos, (cell * 0.06).clamp(2.0, 4.0) * (1 - sp * 0.4), shardPaint);
      }
    }

    if (t < 0.86) {
      Offset pos = start;
      double angle = 0;
      double opacity = 1.0;
      if (t >= 0.14 && t < 0.48) {
        final p = (t - 0.14) / 0.34;
        pos = Offset.lerp(start, mirror, p)!;
      } else if (t >= 0.48) {
        final p = (t - 0.48) / 0.38;
        pos = Offset(mirror.dx, mirror.dy - p * (mirror.dy + cell * 0.6));
        angle = -math.pi / 2;
        opacity = (1.0 - p).clamp(0.0, 1.0);
      }
      _drawArrow(
        canvas,
        center: pos,
        cell: cell,
        angle: angle,
        color: palette.theme.standardArrowColor.withValues(alpha: opacity),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Extra Slide: Linked Toggle Gates (Blue / Amber)
  // ---------------------------------------------------------------------------
  void _paintToggleGates(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final triggerHome = cellCenter(1, 0);
    final gateHome = cellCenter(1, 2);
    const blue = Color(0xFF42A5F5);
    const amber = Color(0xFFFFB74D);

    final flipped = t >= 0.46;
    final gateRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: gateHome, width: cell * 0.68, height: cell * 0.34),
      Radius.circular(cell * 0.12),
    );
    canvas.drawRRect(
      gateRect,
      flipped
          ? (Paint()
            ..color = blue.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0)
          : (Paint()
            ..color = blue.withValues(alpha: 0.85)
            ..style = PaintingStyle.fill),
    );

    final amberHome = cellCenter(2, 2);
    final amberRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: amberHome, width: cell * 0.68, height: cell * 0.34),
      Radius.circular(cell * 0.12),
    );
    canvas.drawRRect(
      amberRect,
      !flipped
          ? (Paint()
            ..color = amber.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0)
          : (Paint()
            ..color = amber.withValues(alpha: 0.85)
            ..style = PaintingStyle.fill),
    );

    if (t < 0.56) {
      final p = t >= 0.14 ? ((t - 0.14) / 0.42).clamp(0.0, 1.0) : 0.0;
      final pos = triggerHome + Offset(0, -p * cell * 1.4);
      final opacity = (1.0 - p * 0.85).clamp(0.0, 1.0);
      _drawArrow(
        canvas,
        center: pos,
        cell: cell,
        angle: -math.pi / 2,
        color: palette.theme.standardArrowColor.withValues(alpha: opacity),
      );
      canvas.drawCircle(
        pos + Offset(cell * 0.22, -cell * 0.22),
        cell * 0.08,
        Paint()..color = blue.withValues(alpha: opacity),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Slide 5: Linked / Twin Arrows
  // ---------------------------------------------------------------------------
  void _paintTwin(
    Canvas canvas,
    Size size,
    double cell,
    Offset Function(int, int) cellCenter,
    double t,
  ) {
    final leftHome = cellCenter(1, 0);
    final rightHome = cellCenter(1, 2);
    final twinColor = palette.theme.twinLinkColor;

    double travel = 0;
    double opacity = 1;
    double scale = 1;
    double linkAlpha = 0.38;

    if (t >= 0.05 && t < 0.20) {
      final rp = (t - 0.05) / 0.15;
      _drawTapRing(canvas, leftHome, cell * (0.28 + rp * 0.32), twinColor, 1.0 - rp);
      _drawTapRing(canvas, rightHome, cell * (0.28 + rp * 0.32), twinColor, 1.0 - rp);
      linkAlpha = 0.38 + math.sin(rp * math.pi) * 0.50;
    }

    if (t >= 0.16 && t < 0.66) {
      final p = (t - 0.16) / 0.50;
      final ease = Curves.easeInCubic.transform(p);
      travel = ease * (leftHome.dx + cell * 0.9);
      opacity = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);
      linkAlpha = (1.0 - p) * 0.75;
    } else if (t >= 0.66 && t < 0.84) {
      opacity = 0;
      linkAlpha = 0;
    } else if (t >= 0.84) {
      final p = (t - 0.84) / 0.16;
      scale = Curves.easeOutBack.transform(p);
      opacity = p;
      linkAlpha = p * 0.38;
    }

    final leftPos = leftHome + Offset(-travel, 0);
    final rightPos = rightHome + Offset(travel, 0);

    // Faint dashed glowing link line connecting the twin pair.
    if (linkAlpha > 0.01) {
      _drawDashedLine(
        canvas,
        leftPos,
        rightPos,
        dash: cell * 0.14,
        gap: cell * 0.10,
        paint: Paint()
          ..color = twinColor.withValues(alpha: linkAlpha)
          ..strokeWidth = (cell * 0.048).clamp(1.8, 3.0)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Trails when launching in sync.
    if (travel > 2 && opacity > 0.01) {
      _drawTrail(
        canvas,
        start: Offset(math.min(leftHome.dx, leftPos.dx + cell * 1.1), leftHome.dy),
        end: leftPos,
        color: twinColor.withValues(alpha: opacity * 0.45),
        strokeWidth: cell * 0.08,
      );
      _drawTrail(
        canvas,
        start: Offset(math.max(rightHome.dx, rightPos.dx - cell * 1.1), rightHome.dy),
        end: rightPos,
        color: twinColor.withValues(alpha: opacity * 0.45),
        strokeWidth: cell * 0.08,
      );
    }

    if (opacity > 0.01) {
      _drawArrow(
        canvas,
        center: leftPos,
        cell: cell * scale,
        angle: math.pi,
        color: twinColor.withValues(alpha: opacity),
        isTwin: true,
      );
      _drawArrow(
        canvas,
        center: rightPos,
        cell: cell * scale,
        angle: 0,
        color: twinColor.withValues(alpha: opacity),
        isTwin: true,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Shared Vector Primitives
  // ---------------------------------------------------------------------------

  void _drawArrow(
    Canvas canvas, {
    required Offset center,
    required double cell,
    required double angle,
    required Color color,
    bool isKey = false,
    bool isPivot = false,
    bool isTwin = false,
  }) {
    if (cell <= 1) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);

    if (isTwin) {
      canvas.drawCircle(
        Offset.zero,
        cell * 0.38,
        Paint()
          ..color = color.withValues(alpha: color.a * 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cell * 0.045).clamp(1.6, 2.6),
      );
    }

    canvas.rotate(angle);

    final strokeW = (cell * 0.11).clamp(3.0, 5.4);
    final half = cell * 0.30;
    final head = cell * 0.19;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Shaft
    final shaftStart = isKey ? -half * 0.55 : -half;
    canvas.drawLine(Offset(shaftStart, 0), Offset(half, 0), paint);

    // Arrowhead
    final path = Path()
      ..moveTo(half - head, -head * 0.85)
      ..lineTo(half, 0)
      ..lineTo(half - head, head * 0.85);
    canvas.drawPath(path, paint);

    // Key ring bow at tail
    if (isKey) {
      canvas.drawCircle(
        Offset(-half * 0.78, 0),
        cell * 0.105,
        paint..strokeWidth = (strokeW * 0.72).clamp(2.0, 3.8),
      );
    }

    // Pivot center dot & subtle curved rotation arc
    if (isPivot) {
      canvas.drawCircle(
        Offset.zero,
        cell * 0.075,
        Paint()
          ..color = palette.boardSurface
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset.zero,
        cell * 0.075,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeW * 0.52).clamp(1.4, 2.4),
      );
      final arcRect = Rect.fromCircle(center: Offset.zero, radius: cell * 0.42);
      canvas.drawArc(
        arcRect,
        -math.pi * 0.82,
        math.pi * 0.48,
        false,
        Paint()
          ..color = color.withValues(alpha: color.a * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeW * 0.42).clamp(1.4, 2.2)
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  void _drawPadlock(
    Canvas canvas, {
    required Offset center,
    required double size,
    required Color color,
    required double openProgress,
    required double opacity,
  }) {
    final alpha = opacity.clamp(0.0, 1.0);
    if (alpha <= 0.01) return;

    final bodyW = size * 0.92;
    final bodyH = size * 0.68;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center + Offset(0, size * 0.14), width: bodyW, height: bodyH),
      Radius.circular(size * 0.18),
    );

    final shackleLift = openProgress * size * 0.28;
    final shackleRect = Rect.fromCenter(
      center: center + Offset(0, -size * 0.18 - shackleLift),
      width: bodyW * 0.58,
      height: bodyH * 0.86,
    );

    canvas.drawArc(
      shackleRect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (size * 0.16).clamp(1.6, 2.8)
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center + Offset(0, size * 0.14),
      size * 0.10,
      Paint()..color = palette.boardSurface.withValues(alpha: alpha),
    );
  }

  void _drawDeflectorSlash(
    Canvas canvas,
    Offset center,
    double cell,
    Color color,
    double flash,
  ) {
    final extent = cell * 0.30;
    final p1 = Offset(center.dx - extent, center.dy + extent);
    final p2 = Offset(center.dx + extent, center.dy - extent);
    final barW = (cell * 0.095).clamp(3.0, 5.2);

    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = color.withValues(alpha: 0.28 + flash * 0.52)
        ..strokeWidth = barW * (2.3 + flash * 0.9)
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.08),
    );
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = Color.lerp(color, Colors.white, flash * 0.55)!
        ..strokeWidth = barW
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38 + flash * 0.45)
        ..strokeWidth = (barW * 0.30).clamp(0.9, 1.6)
        ..strokeCap = StrokeCap.round,
    );
    final capPaint = Paint()..color = Color.lerp(color, Colors.white, 0.35 + flash * 0.45)!;
    canvas.drawCircle(p1, barW * 0.58, capPaint);
    canvas.drawCircle(p2, barW * 0.58, capPaint);
  }

  void _drawTapRing(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double opacity,
  ) {
    if (opacity <= 0.01) return;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: opacity.clamp(0.0, 1.0) * 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _drawTrail(
    Canvas canvas, {
    required Offset start,
    required Offset end,
    required Color color,
    required double strokeWidth,
  }) {
    if ((end - start).distance < 1.0) return;
    final grad = LinearGradient(
      colors: [color.withValues(alpha: 0.0), color],
    ).createShader(Rect.fromPoints(start, end));
    canvas.drawLine(
      start,
      end,
      Paint()
        ..shader = grad
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end, {
    required double dash,
    required double gap,
    required Paint paint,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.001) return;
    final ux = dx / dist;
    final uy = dy / dist;
    var walked = 0.0;
    while (walked < dist) {
      final segEnd = math.min(walked + dash, dist);
      canvas.drawLine(
        Offset(start.dx + ux * walked, start.dy + uy * walked),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      walked += dash + gap;
    }
  }

  Offset _quadBezier(Offset p0, Offset p1, Offset p2, double t) {
    final inv = 1.0 - t;
    return Offset(
      inv * inv * p0.dx + 2 * inv * t * p1.dx + t * t * p2.dx,
      inv * inv * p0.dy + 2 * inv * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniMechanicPainter oldDelegate) =>
      oldDelegate.mechanicKey != mechanicKey ||
      oldDelegate.palette != palette ||
      oldDelegate.animation != animation;
}
