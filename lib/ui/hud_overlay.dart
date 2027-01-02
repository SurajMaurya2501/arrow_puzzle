import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/arrow_flow_game.dart';
import '../game/logic/arrow_model.dart';
import '../theme/palette.dart';
import 'overlays/how_to_play_overlay.dart';
import 'widgets/game_confirm_dialog.dart';
import 'widgets/heart_loss_feedback.dart';
import 'widgets/theme_picker_sheet.dart';

/// Thin reactive HUD overlay rendered above the live Flame Canvas.
class HudOverlay extends StatefulWidget {
  final ArrowFlowGame game;

  const HudOverlay({super.key, required this.game});

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> {
  bool _isModalShowing = false;

  @override
  void initState() {
    super.initState();
    widget.game.pendingMechanicTipNotifier.addListener(_onPendingMechanicTip);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onPendingMechanicTip();
    });
  }

  @override
  void dispose() {
    widget.game.pendingMechanicTipNotifier.removeListener(_onPendingMechanicTip);
    super.dispose();
  }

  void _onPendingMechanicTip() {
    final key = widget.game.pendingMechanicTipNotifier.value;
    if (key == null || _isModalShowing || !mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _isModalShowing) return;
      final activeKey = widget.game.pendingMechanicTipNotifier.value;
      if (activeKey == null) return;

      _isModalShowing = true;
      await showMechanicTipModal(
        context: context,
        palette: widget.game.palette,
        mechanicKey: activeKey,
      );
      _isModalShowing = false;
      if (!mounted) return;
      widget.game.dismissMechanicTip(activeKey);
    });
  }

  Future<void> _openGuide() async {
    if (_isModalShowing || !mounted) return;
    HapticFeedback.selectionClick();
    _isModalShowing = true;
    widget.game.setGuidePaused(true);
    await showHowToPlayCarousel(
      context: context,
      palette: widget.game.palette,
      finalButtonLabel: 'Got it',
    );
    _isModalShowing = false;
    if (mounted && widget.game.pendingMechanicTipNotifier.value == null) {
      widget.game.setGuidePaused(false);
    }
  }

  Future<void> _confirmReturnHome(HudSnapshot hud) async {
    if (_isModalShowing || widget.game.isUiTransitioning || !mounted) return;
    HapticFeedback.selectionClick();
    _isModalShowing = true;
    widget.game.setGuidePaused(true);
    final shouldLeave = await showLeaveLevelDialog(
      context: context,
      palette: hud.palette,
      hud: hud,
    );
    _isModalShowing = false;
    if (!mounted) return;
    if (shouldLeave) {
      widget.game.saveActiveGameIfNeeded();
      widget.game.returnToHome();
    } else if (widget.game.pendingMechanicTipNotifier.value == null) {
      widget.game.setGuidePaused(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        return Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top bar: Home | Level badge | Lives / Timer
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          _CircleAction(
                            palette: palette,
                            icon: Icons.chevron_left_rounded,
                            tooltip: 'Home',
                            onTap: () => _confirmReturnHome(hud),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      hud.isDailyPuzzle
                                          ? 'Daily #${hud.dailyNumber}'
                                          : 'Level ${hud.levelNumber}',
                                      style: TextStyle(
                                        color: palette.ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    if (!hud.isDailyPuzzle && hud.isBossLevel) ...[
                                      const SizedBox(width: 7),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6.5,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.starGold.withValues(
                                            alpha: palette.isDark ? 0.22 : 0.16,
                                          ),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: palette.starGold.withValues(alpha: 0.72),
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          'MASTER',
                                          style: TextStyle(
                                            color: palette.starGold,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                      ),
                                    ] else if (!hud.isDailyPuzzle && hud.levelTitle != null) ...[
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          hud.levelTitle!,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: palette.inkSubtle,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                // Hairline progress indicator + subtle level score + Par pill
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 76,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: hud.progress,
                                            minHeight: 3.5,
                                            backgroundColor: palette.boardBorder,
                                            valueColor: AlwaysStoppedAnimation(
                                              hud.isBossLevel
                                                  ? palette.starGold
                                                  : palette.accent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      '${hud.levelScore}',
                                      style: TextStyle(
                                        color: palette.inkSubtle,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    if (hud.parMoves > 0) ...[
                                      const SizedBox(width: 7),
                                      _ParPill(
                                        palette: palette,
                                        currentMoves: hud.currentMoves,
                                        parMoves: hud.parMoves,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (hud.mode == GameMode.blitz) ...[
                            _BlitzTimerChip(
                              palette: palette,
                              secondsLeft: hud.blitzSecondsLeft,
                            ),
                            const SizedBox(width: 8),
                          ],
                          _LivesIndicator(
                            palette: palette,
                            lives: hud.lives,
                            maxLives: hud.maxLives,
                          ),
                          const SizedBox(width: 6),
                          _CircleAction(
                            palette: palette,
                            icon: Icons.help_outline_rounded,
                            tooltip: 'How to Play',
                            onTap: _openGuide,
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Dedicated fixed-height slot for tips and toasts.
                      SizedBox(
                        height: 28,
                        width: double.infinity,
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: hud.statusBanner != null
                                ? _StatusChip(
                                    key: ValueKey(hud.statusBanner),
                                    palette: palette,
                                    text: hud.statusBanner!,
                                  )
                                : const SizedBox.shrink(key: ValueKey('empty_tip')),
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Dedicated fixed-height slot for the Flow combo badge.
                      SizedBox(
                        height: 30,
                        width: double.infinity,
                        child: Center(
                          child: _ComboSlot(
                            palette: palette,
                            combo: hud.combo,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Bottom action bar (Undo, Hint, Restart, Theme, Sound)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 34,
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.25),
                                  end: Offset.zero,
                                ).animate(CurvedAnimation(
                                  parent: anim,
                                  curve: Curves.easeOutCubic,
                                )),
                                child: child,
                              ),
                            ),
                            child: hud.spotlightHint != null
                                ? _SpotlightPill(
                                    key: ValueKey(hud.spotlightHint),
                                    palette: palette,
                                    text: hud.spotlightHint!,
                                    mechanicKey: hud.spotlightMechanic,
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('empty_spotlight'),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _BottomDock(game: game, hud: hud),
                    ],
                  ),
                ],
              ),
            ),
          ),
            HeartLossFeedbackOverlay(
              triggerListenable: game.heartLossTriggerNotifier,
              palette: palette,
              boardRect: game.boardRect,
            ),
          ],
        );
      },
    );
  }
}

class _ParPill extends StatelessWidget {
  final ArrowPalette palette;
  final int currentMoves;
  final int parMoves;

  const _ParPill({
    required this.palette,
    required this.currentMoves,
    required this.parMoves,
  });

  @override
  Widget build(BuildContext context) {
    final isOver = currentMoves > parMoves;
    final isAtPar = currentMoves == parMoves;

    final Color bg;
    final Color fg;
    final Color border;
    if (isOver) {
      bg = palette.error.withValues(alpha: palette.isDark ? 0.16 : 0.12);
      fg = palette.error.withValues(alpha: 0.90);
      border = palette.error.withValues(alpha: 0.40);
    } else if (isAtPar) {
      bg = palette.starGold.withValues(alpha: palette.isDark ? 0.18 : 0.14);
      fg = palette.starGold;
      border = palette.starGold.withValues(alpha: 0.45);
    } else {
      bg = palette.surface;
      fg = palette.inkSubtle;
      border = palette.boardBorder;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Text(
        'Par $currentMoves/$parMoves',
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _LivesIndicator extends StatelessWidget {
  final ArrowPalette palette;
  final int lives;
  final int maxLives;

  const _LivesIndicator({
    required this.palette,
    required this.lives,
    required this.maxLives,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxLives, (idx) {
          final filled = idx < lives;
          return Padding(
            padding: EdgeInsets.only(left: idx == 0 ? 0 : 3),
            child: _HeartSlot(
              palette: palette,
              filled: filled,
            ),
          );
        }),
      ),
    );
  }
}

/// Individual HUD heart slot that plays a crisp shake + scale pop
/// (`1.0 → 1.25 → 0.85 → 1.0`) when transitioning from filled to empty.
class _HeartSlot extends StatefulWidget {
  final ArrowPalette palette;
  final bool filled;

  const _HeartSlot({
    required this.palette,
    required this.filled,
  });

  @override
  State<_HeartSlot> createState() => _HeartSlotState();
}

class _HeartSlotState extends State<_HeartSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool _showCrackFlash = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _showCrackFlash && mounted) {
          setState(() => _showCrackFlash = false);
        }
      });

    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.25)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 28,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.25, end: 0.85)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 34,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.85, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 38,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant _HeartSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filled && !widget.filled) {
      _showCrackFlash = true;
      _controller.forward(from: 0.0);
    } else if (!oldWidget.filled && widget.filled) {
      _showCrackFlash = false;
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // Quick damped horizontal shake during the heart-break pop.
        final shakeX = _controller.isAnimating
            ? math.sin(t * math.pi * 5.0) * 3.2 * (1.0 - t)
            : 0.0;
        final scale = _controller.isAnimating ? _scale.value : 1.0;
        final inCrackPhase = _showCrackFlash && t < 0.45;

        final IconData icon;
        final Color color;
        if (widget.filled) {
          icon = Icons.favorite_rounded;
          color = palette.heart;
        } else if (inCrackPhase) {
          icon = Icons.heart_broken_rounded;
          color = palette.heart;
        } else {
          icon = Icons.favorite_border_rounded;
          color = palette.heartEmpty;
        }

        return Transform.translate(
          offset: Offset(shakeX, 0),
          child: Transform.scale(
            scale: scale,
            child: Icon(
              icon,
              size: 16,
              color: color,
            ),
          ),
        );
      },
    );
  }
}

class _BlitzTimerChip extends StatelessWidget {
  final ArrowPalette palette;
  final double secondsLeft;

  const _BlitzTimerChip({
    required this.palette,
    required this.secondsLeft,
  });

  @override
  Widget build(BuildContext context) {
    final secs = secondsLeft.ceil();
    final low = secs <= 10;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: low ? palette.errorSoft : palette.accentSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: low
              ? palette.error.withValues(alpha: 0.45)
              : palette.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bolt_rounded,
            size: 14,
            color: low ? palette.error : palette.accent,
          ),
          const SizedBox(width: 2),
          Text(
            '${secs}s',
            style: TextStyle(
              color: low ? palette.error : palette.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComboSlot extends StatelessWidget {
  final ArrowPalette palette;
  final int combo;

  const _ComboSlot({
    required this.palette,
    required this.combo,
  });

  @override
  Widget build(BuildContext context) {
    final visible = combo >= 2;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 160),
        child: AnimatedScale(
          scale: visible ? 1.0 : 0.86,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accentSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
            ),
            child: Text(
              '${visible ? combo : 2}× Flow',
              style: TextStyle(
                color: palette.accent,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightPill extends StatelessWidget {
  final ArrowPalette palette;
  final String text;
  final String? mechanicKey;

  const _SpotlightPill({
    super.key,
    required this.palette,
    required this.text,
    this.mechanicKey,
  });

  Color _accentColor() {
    final theme = palette.theme;
    return switch (mechanicKey) {
      'key_lock' => theme.keyArrowColor,
      'pivot' => theme.pivotArrowColor,
      'deflector' => theme.deflectorColor,
      'fragile_mirror' => const Color(0xFF7FD8FF),
      'twin' => theme.twinLinkColor,
      _ => palette.accent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor();
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accent.withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: palette.isDark ? 0.22 : 0.16),
              blurRadius: 12,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              text,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12.2,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ArrowPalette palette;
  final String text;

  const _StatusChip({
    super.key,
    required this.palette,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: palette.inkMuted,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _BottomDock extends StatelessWidget {
  final ArrowFlowGame game;
  final HudSnapshot hud;

  const _BottomDock({
    required this.game,
    required this.hud,
  });

  @override
  Widget build(BuildContext context) {
    final palette = hud.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.boardBorder),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DockButton(
            palette: palette,
            icon: Icons.undo_rounded,
            label: 'Undo',
            enabled: hud.canUndo && !game.isUiTransitioning,
            onTap: game.triggerUndo,
          ),
          const SizedBox(width: 6),
          _HintDockButton(
            palette: palette,
            remainingHints: hud.remainingDailyHints,
            enabled: !game.isUiTransitioning,
            deniedTrigger: game.hintDeniedTriggerNotifier,
            onTap: game.triggerHint,
          ),
          const SizedBox(width: 6),
          _DockButton(
            palette: palette,
            icon: Icons.refresh_rounded,
            label: 'Reset',
            enabled: !game.isUiTransitioning,
            onTap: game.restartLevel,
          ),
          const SizedBox(width: 6),
          _DockButton(
            palette: palette,
            icon: Icons.palette_outlined,
            label: 'Theme',
            onTap: () => showThemePickerSheet(
              context: context,
              selectedThemeIdListenable: game.themeIdNotifier,
              onSelectTheme: game.selectTheme,
            ),
          ),
          const SizedBox(width: 6),
          _DockButton(
            palette: palette,
            icon: hud.soundEnabled
                ? Icons.volume_up_outlined
                : Icons.volume_off_outlined,
            label: 'Sound',
            enabled: true,
            muted: !hud.soundEnabled,
            onTap: game.toggleSound,
          ),
        ],
      ),
    );
  }
}

class _HintDockButton extends StatefulWidget {
  final ArrowPalette palette;
  final int remainingHints;
  final bool enabled;
  final ValueNotifier<int> deniedTrigger;
  final VoidCallback onTap;

  const _HintDockButton({
    required this.palette,
    required this.remainingHints,
    required this.enabled,
    required this.deniedTrigger,
    required this.onTap,
  });

  @override
  State<_HintDockButton> createState() => _HintDockButtonState();
}

class _HintDockButtonState extends State<_HintDockButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    widget.deniedTrigger.addListener(_onDenied);
  }

  @override
  void didUpdateWidget(covariant _HintDockButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deniedTrigger != widget.deniedTrigger) {
      oldWidget.deniedTrigger.removeListener(_onDenied);
      widget.deniedTrigger.addListener(_onDenied);
    }
  }

  @override
  void dispose() {
    widget.deniedTrigger.removeListener(_onDenied);
    _shakeController.dispose();
    super.dispose();
  }

  void _onDenied() {
    if (!mounted) return;
    _shakeController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final hasHints = widget.remainingHints > 0;
    final fg = !widget.enabled
        ? palette.inkSubtle.withValues(alpha: 0.45)
        : (hasHints
            ? palette.accent
            : palette.inkSubtle.withValues(alpha: 0.65));
    final bgColor = hasHints
        ? palette.accentSoft
        : palette.surfaceElevated.withValues(alpha: 0.55);

    final badgeBg = hasHints
        ? palette.accent
        : palette.inkSubtle.withValues(alpha: 0.35);
    final badgeFg = hasHints
        ? (palette.isDark ? const Color(0xFF0E1216) : Colors.white)
        : palette.ink;

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final shakeX = _shakeController.isAnimating
            ? math.sin(t * math.pi * 6.0) * 5.0 * (1.0 - t)
            : 0.0;
        return Transform.translate(
          offset: Offset(shakeX, 0),
          child: child,
        );
      },
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: widget.enabled ? widget.onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasHints
                          ? Icons.lightbulb_outline_rounded
                          : Icons.lightbulb_rounded,
                      size: 20,
                      color: fg,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hint',
                      style: TextStyle(
                        color: fg,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: -3,
                right: -3,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 19,
                  height: 19,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.surface,
                      width: 1.6,
                    ),
                    boxShadow: hasHints
                        ? [
                            BoxShadow(
                              color: palette.accent.withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      '${widget.remainingHints}',
                      style: TextStyle(
                        color: badgeFg,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String label;
  final bool enabled;
  final bool muted;
  final VoidCallback onTap;

  const _DockButton({
    required this.palette,
    required this.icon,
    required this.label,
    this.enabled = true,
    this.muted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? palette.inkSubtle.withValues(alpha: 0.45)
        : (muted ? palette.inkSubtle : palette.ink);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleAction({
    required this.palette,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: palette.surface,
        foregroundColor: palette.ink,
        side: BorderSide(color: palette.boardBorder),
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(icon, size: 22),
    );
  }
}
