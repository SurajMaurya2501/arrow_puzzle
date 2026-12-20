import 'package:flutter/material.dart';

import '../game/arrow_flow_game.dart';
import '../game/logic/arrow_model.dart';
import '../theme/palette.dart';

/// Thin reactive HUD overlay rendered above the live Flame Canvas.
class HudOverlay extends StatelessWidget {
  final ArrowFlowGame game;

  const HudOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        return SafeArea(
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
                            onTap: game.returnToHome,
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
                                      'Level ${hud.levelNumber}',
                                      style: TextStyle(
                                        color: palette.ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    if (hud.levelTitle != null) ...[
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
                                // Hairline progress indicator
                                SizedBox(
                                  width: 120,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: hud.progress,
                                      minHeight: 3.5,
                                      backgroundColor: palette.boardBorder,
                                      valueColor: AlwaysStoppedAnimation(
                                        palette.accent,
                                      ),
                                    ),
                                  ),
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
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Subtle Combo badge & contextual status banner row
                      SizedBox(
                        height: 28,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (hud.combo >= 2)
                              _ComboBadge(
                                palette: palette,
                                combo: hud.combo,
                              ),
                            if (hud.combo >= 2 && hud.statusBanner != null)
                              const SizedBox(width: 8),
                            if (hud.statusBanner != null)
                              _StatusChip(
                                palette: palette,
                                text: hud.statusBanner!,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Bottom action bar (Undo, Hint, Restart, Theme, Sound)
                  _BottomDock(game: game, hud: hud),
                ],
              ),
            ),
          );
      },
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
            child: AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: filled ? 1.0 : 0.85,
              child: Icon(
                filled ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 16,
                color: filled ? palette.heart : palette.heartEmpty,
              ),
            ),
          );
        }),
      ),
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

class _ComboBadge extends StatelessWidget {
  final ArrowPalette palette;
  final int combo;

  const _ComboBadge({
    required this.palette,
    required this.combo,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      transitionBuilder: (child, anim) =>
          ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
      child: Container(
        key: ValueKey(combo),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(
          color: palette.accentSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
        ),
        child: Text(
          '$combo× Flow',
          style: TextStyle(
            color: palette.accent,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ArrowPalette palette;
  final String text;

  const _StatusChip({
    required this.palette,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Text(
        text,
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
            enabled: hud.canUndo,
            onTap: game.triggerUndo,
          ),
          const SizedBox(width: 6),
          _DockButton(
            palette: palette,
            icon: Icons.lightbulb_outline_rounded,
            label: 'Hint',
            accent: true,
            onTap: game.triggerHint,
          ),
          const SizedBox(width: 6),
          _DockButton(
            palette: palette,
            icon: Icons.refresh_rounded,
            label: 'Reset',
            onTap: game.restartLevel,
          ),
          const SizedBox(width: 6),
          _DockButton(
            palette: palette,
            icon: palette.isDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            label: 'Theme',
            onTap: game.cycleTheme,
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

class _DockButton extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String label;
  final bool enabled;
  final bool accent;
  final bool muted;
  final VoidCallback onTap;

  const _DockButton({
    required this.palette,
    required this.icon,
    required this.label,
    this.enabled = true,
    this.accent = false,
    this.muted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? palette.inkSubtle.withValues(alpha: 0.45)
        : (accent
            ? palette.accent
            : (muted ? palette.inkSubtle : palette.ink));

    return Material(
      color: accent ? palette.accentSoft : Colors.transparent,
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
