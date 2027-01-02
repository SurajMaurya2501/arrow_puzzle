import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/arrow_flow_game.dart';
import '../game/logic/arrow_model.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'home_background_painter.dart';
import 'overlays/arrow_shop_overlay.dart';
import 'overlays/daily_calendar_overlay.dart';
import 'overlays/how_to_play_overlay.dart';
import 'overlays/leaderboard_overlay.dart';
import 'overlays/milestones_overlay.dart';
import 'overlays/stats_overlay.dart';
import 'widgets/animated_theme_background.dart';
import 'widgets/auth_gate_sheet.dart';
import 'widgets/settings_sheet.dart';

/// Live animated home overlay powered by [HomeBackgroundPainter] inside a
/// [RepaintBoundary] with staggered entrance, breathing CTA, and smooth exit.
class HomeOverlay extends StatefulWidget {
  final ArrowFlowGame game;

  const HomeOverlay({super.key, required this.game});

  @override
  State<HomeOverlay> createState() => _HomeOverlayState();
}

class _HomeOverlayState extends State<HomeOverlay>
    with TickerProviderStateMixin {
  late final Ticker _ticker;
  late final ValueNotifier<double> _timeNotifier;
  late final ValueNotifier<double> _boostNotifier;

  late final AnimationController _entranceController;
  late final AnimationController _pulseController;
  late final AnimationController _markController;
  late final AnimationController _exitController;

  bool _isExiting = false;
  bool _isGuideOpen = false;
  bool _ctaPressed = false;
  Timer? _authGateTimer;
  Duration _lastTick = Duration.zero;
  double _elapsedSeconds = 0.0;

  @override
  void initState() {
    super.initState();
    _timeNotifier = ValueNotifier<double>(0.0);
    _boostNotifier = ValueNotifier<double>(0.0);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _markController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(() {
        _boostNotifier.value = Curves.easeInCubic.transform(_exitController.value);
      });

    _ticker = createTicker((elapsed) {
      final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
      _lastTick = elapsed;
      _elapsedSeconds += dt;
      _timeNotifier.value = _elapsedSeconds;
    })..start();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        widget.game.requestNotificationPermissionOnFirstHomeEntry();
      });
      _authGateTimer = Timer(const Duration(milliseconds: 650), () {
        if (!mounted || _isExiting) return;
        final storage = widget.game.storage;
        if (storage.isInitialized &&
            !storage.hasChosenGuestMode &&
            !widget.game.cloudSync.isSignedIn) {
          showAuthGateSheet(
            context: context,
            game: widget.game,
            isFirstLaunchPrompt: true,
          );
        }
      });
    });
  }

  @override
  void dispose() {
    _authGateTimer?.cancel();
    _ticker.dispose();
    _timeNotifier.dispose();
    _boostNotifier.dispose();
    _entranceController.dispose();
    _pulseController.dispose();
    _markController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  Future<void> _openGuide() async {
    if (_isGuideOpen || _isExiting) return;
    _isGuideOpen = true;
    try {
      await HapticFeedback.selectionClick();
      if (!mounted) return;
      await showHowToPlayCarousel(
        context: context,
        palette: widget.game.palette,
        finalButtonLabel: 'Got it',
      );
    } finally {
      _isGuideOpen = false;
    }
  }

  Future<void> _launchGame({
    GameMode? mode,
    int? levelOverride,
    bool forceRestart = false,
  }) async {
    if (_isExiting || _isGuideOpen || widget.game.isUiTransitioning) return;

    if (!widget.game.storage.hasSeenGuide) {
      _isGuideOpen = true;
      bool completed = false;
      try {
        await widget.game.storage.setHasSeenGuide(true);
        if (!mounted) return;
        completed = await showHowToPlayCarousel(
          context: context,
          palette: widget.game.palette,
          finalButtonLabel: "Let's Play",
        );
      } finally {
        _isGuideOpen = false;
      }
      if (!mounted) return;
      if (completed) {
        await widget.game.markAllMechanicsSeen();
      } else {
        widget.game.suppressTipsForNextLoad();
      }
    }

    _isExiting = true;
    await HapticFeedback.lightImpact();

    await _exitController.forward();
    if (!mounted) return;
    widget.game.startGame(
      selectedMode: mode,
      levelOverride: levelOverride,
      forceRestart: forceRestart,
    );
  }

  Future<void> _launchDailyPuzzle() async {
    if (_isExiting || _isGuideOpen || widget.game.isUiTransitioning) return;
    _isExiting = true;
    await HapticFeedback.lightImpact();

    await _exitController.forward();
    if (!mounted) return;
    await widget.game.startDailyPuzzle();
  }

  void _openDailyCalendar() {
    if (_isExiting || _isGuideOpen) return;
    HapticFeedback.selectionClick();
    showDailyCalendarOverlay(
      context: context,
      game: widget.game,
      onPlayToday: _launchDailyPuzzle,
    );
  }

  void _openStats() {
    if (_isExiting || _isGuideOpen) return;
    HapticFeedback.selectionClick();
    showStatsOverlay(
      context: context,
      game: widget.game,
    );
  }

  void _openShop() {
    if (_isExiting || _isGuideOpen) return;
    showArrowShopOverlay(
      context: context,
      game: widget.game,
    );
  }

  void _openMilestones() {
    if (_isExiting || _isGuideOpen) return;
    HapticFeedback.selectionClick();
    showMilestonesOverlay(
      context: context,
      game: widget.game,
    );
  }

  void _openLeaderboard() {
    if (_isExiting || _isGuideOpen) return;
    HapticFeedback.selectionClick();
    showLeaderboardOverlay(
      context: context,
      game: widget.game,
    );
  }

  void _openAuthGate() {
    if (_isExiting || _isGuideOpen) return;
    HapticFeedback.selectionClick();
    showAuthGateSheet(
      context: context,
      game: widget.game,
    );
  }

  void _openLevelSelect(HudSnapshot hud) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _LevelSelectSheet(
        palette: ArrowPalette.obsidianFlow,
        currentLevel: hud.levelNumber,
        maxUnlockedLevel: hud.maxUnlockedLevel,
        levelStars: hud.levelStars,
        totalStars: hud.totalStars,
        perfectLevelsCount: hud.perfectLevelsCount,
        onSelectLevel: (lvl) {
          Navigator.of(ctx).pop();
          _launchGame(mode: hud.mode, levelOverride: lvl, forceRestart: true);
        },
      ),
    );
  }

  Animation<double> _staggerFade(double start, double end) {
    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: widget.game.hudNotifier,
      builder: (context, hud, _) {
        // Home screen always keeps the fixed default visual theme; selected
        // themes apply exclusively inside gameplay.
        final palette = ArrowPalette.obsidianFlow;
        final bestValue = hud.mode == GameMode.blitz
            ? hud.bestBlitzScore
            : hud.highScore;

        return AnimatedBuilder(
          animation: _exitController,
          builder: (context, child) {
            final exitVal = Curves.easeInCubic.transform(_exitController.value);
            return Opacity(
              opacity: (1.0 - exitVal).clamp(0.0, 1.0),
              child: child,
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Opaque fixed default theme background so the preloaded Flame
              // board never shows through the Home screen.
              const Positioned.fill(
                child: AnimatedThemeBackground(theme: ArrowTheme.obsidianFlow),
              ),

              // Isolated 60/120fps live motion canvas.
              RepaintBoundary(
                child: CustomPaint(
                  painter: HomeBackgroundPainter(
                    timeNotifier: _timeNotifier,
                    boostNotifier: _boostNotifier,
                    palette: palette,
                  ),
                ),
              ),

              // Airy minimalist foreground UI.
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                  child: Column(
                    children: [
                      // Minimal top bar: coins & best score on left, Help & Settings on right.
                      _StaggeredSlot(
                        animation: _staggerFade(0.0, 0.45),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _CoinPill(
                                      palette: palette,
                                      coins: hud.totalCoins,
                                      onTap: _openShop,
                                    ),
                                    if (bestValue > 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.surface.withValues(alpha: 0.72),
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: palette.boardBorder.withValues(alpha: 0.8),
                                          ),
                                        ),
                                        child: Text(
                                          'BEST  $bestValue',
                                          style: TextStyle(
                                            color: palette.inkMuted,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.6,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _UtilityIconButton(
                                  palette: palette,
                                  icon: Icons.leaderboard_rounded,
                                  tooltip: 'Leaderboard',
                                  active: true,
                                  onTap: _openLeaderboard,
                                ),
                                const SizedBox(width: 6),
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    _UtilityIconButton(
                                      palette: palette,
                                      icon: Icons.workspace_premium_rounded,
                                      tooltip: 'Milestones',
                                      active: true,
                                      onTap: _openMilestones,
                                    ),
                                    if (hud.hasUnclaimedMilestones)
                                      Positioned(
                                        right: 6,
                                        top: 6,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: palette.starGold,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: palette.surface,
                                              width: 1.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 6),
                                _UtilityIconButton(
                                  palette: palette,
                                  icon: Icons.help_outline_rounded,
                                  tooltip: 'How to Play',
                                  active: true,
                                  onTap: _openGuide,
                                ),
                                const SizedBox(width: 6),
                                _UtilityIconButton(
                                  palette: palette,
                                  icon: Icons.settings_rounded,
                                  tooltip: 'Settings',
                                  active: true,
                                  onTap: () => showSettingsSheet(
                                    context: context,
                                    game: widget.game,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 3),

                      // Animated brand mark + title wordmark.
                      _StaggeredSlot(
                        animation: _staggerFade(0.10, 0.65),
                        offsetY: 22,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _AnimatedBrandMark(
                              palette: palette,
                              animation: _markController,
                            ),
                            const SizedBox(height: 22),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ArrowFlow',
                                  style: TextStyle(
                                    color: palette.ink,
                                    fontSize: 44,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -1.6,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Clear the path. Find the flow.',
                              style: TextStyle(
                                color: palette.inkMuted,
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.2,
                              ),
                            ),
                            if (!hud.isCloudSignedIn) ...[
                              const SizedBox(height: 14),
                              _SignInToSaveBadge(
                                palette: palette,
                                onTap: _openAuthGate,
                              ),
                            ],
                          ],
                        ),
                      ),

                      const Spacer(flex: 3),

                      // Zone 3: Mode selector + Primary breathing CTA.
                      _StaggeredSlot(
                        animation: _staggerFade(0.30, 0.82),
                        offsetY: 24,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ModeSelector(
                              palette: palette,
                              mode: hud.mode,
                              onChanged: (mode) {
                                HapticFeedback.selectionClick();
                                widget.game.setMode(mode);
                              },
                            ),
                            const SizedBox(height: 16),
                            Builder(
                              builder: (context) {
                                final canResume = hud.hasSavedBoard &&
                                    hud.savedBoardMode == hud.mode;
                                final ctaLabel = canResume
                                    ? 'Resume · Level ${hud.levelNumber}'
                                    : (hud.mode == GameMode.blitz
                                        ? 'Start Blitz · 60s'
                                        : (hud.levelNumber > 1
                                            ? 'Continue · Level ${hud.levelNumber}'
                                            : 'Start'));
                                final ctaSubtitle = canResume
                                    ? '${hud.savedArrowsLeft} arrow${hud.savedArrowsLeft == 1 ? '' : 's'} left'
                                    : null;

                                return _PrimaryActionButton(
                                  palette: palette,
                                  pulseAnimation: _pulseController,
                                  pressed: _ctaPressed,
                                  label: ctaLabel,
                                  subtitle: ctaSubtitle,
                                  onPressChanged: (down) {
                                    if (_ctaPressed != down) {
                                      setState(() => _ctaPressed = down);
                                    }
                                  },
                                  onTap: () => _launchGame(mode: hud.mode),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 2),

                      // Floating 4-item game navigation dock.
                      _StaggeredSlot(
                        animation: _staggerFade(0.46, 1.0),
                        offsetY: 18,
                        child: _HomeBottomDock(
                          palette: palette,
                          isDailyCompleted: hud.isTodayDailyCompleted,
                          dailyStreak: hud.currentDailyStreak,
                          onLevels: () => _openLevelSelect(hud),
                          onDaily: _openDailyCalendar,
                          onShop: _openShop,
                          onStats: _openStats,
                        ),
                      ),

                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StaggeredSlot extends StatelessWidget {
  final Animation<double> animation;
  final double offsetY;
  final Widget child;

  const _StaggeredSlot({
    required this.animation,
    this.offsetY = 14,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final v = animation.value;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, (1.0 - v) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _AnimatedBrandMark extends StatelessWidget {
  final ArrowPalette palette;
  final Animation<double> animation;

  const _AnimatedBrandMark({
    required this.palette,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(
        color: palette.boardSurface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: palette.boardBorder,
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withValues(alpha: palette.isDark ? 0.16 : 0.10),
            blurRadius: 28,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AnimatedLogoPainter(
            palette: palette,
            animation: animation,
          ),
        ),
      ),
    );
  }
}

class _AnimatedLogoPainter extends CustomPainter {
  final ArrowPalette palette;
  final Animation<double> animation;

  _AnimatedLogoPainter({
    required this.palette,
    required this.animation,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final phase = animation.value * math.pi * 2;
    // Gentle counter-sliding pulse every ~3.4s.
    final slide = math.sin(phase) * 3.8;
    final accentAlpha = 0.85 + 0.15 * math.sin(phase);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4.6;

    // Upper teal arrow gliding right.
    paint.color = palette.accent.withValues(alpha: accentAlpha);
    canvas.drawLine(
      Offset(cx - 15 + slide, cy - 10),
      Offset(cx + 15 + slide, cy - 10),
      paint,
    );
    final topHead = Path()
      ..moveTo(cx + 6 + slide, cy - 17.5)
      ..lineTo(cx + 15 + slide, cy - 10)
      ..lineTo(cx + 6 + slide, cy - 2.5);
    canvas.drawPath(topHead, paint);

    // Lower ink/cream arrow gliding left.
    paint.color = palette.ink;
    canvas.drawLine(
      Offset(cx + 15 - slide, cy + 10),
      Offset(cx - 15 - slide, cy + 10),
      paint,
    );
    final botHead = Path()
      ..moveTo(cx - 6 - slide, cy + 2.5)
      ..lineTo(cx - 15 - slide, cy + 10)
      ..lineTo(cx - 6 - slide, cy + 17.5);
    canvas.drawPath(botHead, paint);
  }

  @override
  bool shouldRepaint(covariant _AnimatedLogoPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.animation != animation;
}

class _PrimaryActionButton extends StatelessWidget {
  final ArrowPalette palette;
  final Animation<double> pulseAnimation;
  final bool pressed;
  final String label;
  final String? subtitle;
  final ValueChanged<bool> onPressChanged;
  final VoidCallback onTap;

  const _PrimaryActionButton({
    required this.palette,
    required this.pulseAnimation,
    required this.pressed,
    required this.label,
    this.subtitle,
    required this.onPressChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) {
        final breath = Curves.easeInOutSine.transform(pulseAnimation.value);
        final idleScale = 1.0 + breath * 0.03;
        final glowAlpha = (palette.isDark ? 0.22 : 0.16) + breath * 0.14;
        return Transform.scale(
          scale: pressed ? 0.95 : idleScale,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 320),
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: palette.accent.withValues(alpha: glowAlpha),
                  blurRadius: 24 + breath * 8,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTapDown: (_) => onPressChanged(true),
        onTapCancel: () => onPressChanged(false),
        onTapUp: (_) {
          onPressChanged(false);
          onTap();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.ink,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: palette.accent.withValues(alpha: 0.55),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: palette.background,
                        fontSize: subtitle != null ? 16.5 : 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        height: 1.1,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: palette.background.withValues(alpha: 0.72),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 21,
                  color: palette.background,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final ArrowPalette palette;
  final GameMode mode;
  final ValueChanged<GameMode> onChanged;

  const _ModeSelector({
    required this.palette,
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Row(
        children: [
          _segment('Zen', Icons.spa_rounded, GameMode.zen),
          _segment('Blitz 60s', Icons.bolt_rounded, GameMode.blitz),
        ],
      ),
    );
  }

  Widget _segment(String label, IconData icon, GameMode target) {
    final active = mode == target;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(target),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: active ? palette.accent : palette.inkMuted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: active ? palette.ink : palette.inkMuted,
                  fontSize: 13.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeBottomDock extends StatelessWidget {
  final ArrowPalette palette;
  final bool isDailyCompleted;
  final int dailyStreak;
  final VoidCallback onLevels;
  final VoidCallback onDaily;
  final VoidCallback onShop;
  final VoidCallback onStats;

  const _HomeBottomDock({
    required this.palette,
    required this.isDailyCompleted,
    required this.dailyStreak,
    required this.onLevels,
    required this.onDaily,
    required this.onShop,
    required this.onStats,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: palette.boardBorder.withValues(alpha: 0.95),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _HomeDockTab(
              palette: palette,
              icon: Icons.grid_view_rounded,
              label: 'Levels',
              onTap: onLevels,
            ),
          ),
          Expanded(
            child: _HomeDockTab(
              palette: palette,
              icon: isDailyCompleted
                  ? Icons.check_circle_rounded
                  : Icons.calendar_today_rounded,
              label: 'Daily',
              accentIcon: isDailyCompleted,
              showDot: !isDailyCompleted,
              streakCount: dailyStreak,
              onTap: onDaily,
            ),
          ),
          Expanded(
            child: _HomeDockTab(
              palette: palette,
              icon: Icons.storefront_rounded,
              label: 'Shop',
              onTap: onShop,
            ),
          ),
          Expanded(
            child: _HomeDockTab(
              palette: palette,
              icon: Icons.emoji_events_rounded,
              label: 'Stats',
              onTap: onStats,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeDockTab extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String label;
  final bool accentIcon;
  final bool showDot;
  final int? streakCount;
  final VoidCallback onTap;

  const _HomeDockTab({
    required this.palette,
    required this.icon,
    required this.label,
    this.accentIcon = false,
    this.showDot = false,
    this.streakCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: accentIcon ? palette.accent : palette.ink,
                  ),
                  if (showDot)
                    Positioned(
                      right: -3,
                      top: -2,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  if (streakCount != null)
                    Positioned(
                      right: -24,
                      top: -7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: streakCount! > 0
                              ? const Color(0xFFF59E0B).withValues(
                                  alpha: palette.isDark ? 0.20 : 0.16,
                                )
                              : palette.surfaceElevated.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: streakCount! > 0
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.58)
                                : palette.boardBorder,
                          ),
                        ),
                        child: Text(
                          '🔥 $streakCount',
                          style: TextStyle(
                            color: streakCount! > 0
                                ? const Color(0xFFFBBF24)
                                : palette.inkSubtle,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: palette.inkMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  final ArrowPalette palette;
  final int coins;
  final VoidCallback onTap;

  const _CoinPill({
    required this.palette,
    required this.coins,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: palette.starGold.withValues(
              alpha: palette.isDark ? 0.16 : 0.14,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: palette.starGold.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🪙', style: TextStyle(fontSize: 12.5)),
              const SizedBox(width: 5),
              Text(
                '$coins',
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UtilityIconButton extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _UtilityIconButton({
    required this.palette,
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: palette.surface.withValues(alpha: 0.78),
        foregroundColor: active ? palette.ink : palette.inkSubtle,
        side: BorderSide(color: palette.boardBorder),
        minimumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(icon, size: 19),
    );
  }
}

class _LevelSelectSheet extends StatelessWidget {
  final ArrowPalette palette;
  final int currentLevel;
  final int maxUnlockedLevel;
  final Map<int, int> levelStars;
  final int totalStars;
  final int perfectLevelsCount;
  final ValueChanged<int> onSelectLevel;

  const _LevelSelectSheet({
    required this.palette,
    required this.currentLevel,
    required this.maxUnlockedLevel,
    required this.levelStars,
    required this.totalStars,
    required this.perfectLevelsCount,
    required this.onSelectLevel,
  });

  @override
  Widget build(BuildContext context) {
    final totalShown = math.max(15, ((maxUnlockedLevel + 4) ~/ 5) * 5);
    final totalPossibleStars = totalShown * 3;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.boardBorder, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 28,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.boardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Select Level',
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Unlocked $maxUnlockedLevel',
                  style: TextStyle(
                    color: palette.inkSubtle,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Compact mastery summary bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: palette.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.boardBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: palette.starGold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$totalStars / $totalPossibleStars',
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Perfect: $perfectLevelsCount',
                    style: TextStyle(
                      color: perfectLevelsCount > 0
                          ? palette.starGold
                          : palette.inkMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: totalShown,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.90,
                ),
                itemBuilder: (context, index) {
                  final lvl = index + 1;
                  final unlocked = lvl <= maxUnlockedLevel;
                  final isCurrent = lvl == currentLevel;
                  final stars = levelStars[lvl] ?? 0;
                  final isPerfect = stars >= 3;

                  final bgColor = isCurrent
                      ? palette.accentSoft
                      : (isPerfect
                          ? palette.starGold.withValues(
                              alpha: palette.isDark ? 0.12 : 0.10,
                            )
                          : (unlocked
                              ? palette.surfaceElevated
                              : Colors.transparent));

                  final borderColor = isPerfect
                      ? palette.starGold.withValues(alpha: 0.72)
                      : (isCurrent
                          ? palette.accent
                          : (unlocked
                              ? palette.boardBorder
                              : palette.boardBorder.withValues(alpha: 0.45)));

                  final borderWidth = (isCurrent || isPerfect) ? 1.6 : 1.0;

                  return Material(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: unlocked ? () => onSelectLevel(lvl) : null,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: borderColor,
                            width: borderWidth,
                          ),
                        ),
                        child: Center(
                          child: unlocked
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$lvl',
                                      style: TextStyle(
                                        color: isCurrent
                                            ? palette.accent
                                            : (isPerfect
                                                ? palette.starGold
                                                : palette.ink),
                                        fontSize: 15,
                                        fontWeight: (isCurrent || isPerfect)
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(3, (sIdx) {
                                        final earned = sIdx < stars;
                                        return Icon(
                                          earned
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          size: 11,
                                          color: earned
                                              ? palette.starGold
                                              : palette.starEmpty,
                                        );
                                      }),
                                    ),
                                  ],
                                )
                              : Icon(
                                  Icons.lock_rounded,
                                  size: 14,
                                  color:
                                      palette.inkSubtle.withValues(alpha: 0.55),
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInToSaveBadge extends StatelessWidget {
  final ArrowPalette palette;
  final VoidCallback onTap;

  const _SignInToSaveBadge({
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: palette.accent.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_upload_outlined,
                size: 14,
                color: palette.accent,
              ),
              const SizedBox(width: 6),
              Text(
                'Sign in to Save',
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
