import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/services/feedback_service.dart';
import '../../theme/palette.dart';

/// Opens a sleek minimalist bottom sheet for selecting ArrowFlow's arrow-exit
/// sound effect with live audio previews and quick Sound/Haptics toggles.
Future<void> showSoundPickerSheet({
  required BuildContext context,
  required ArrowFlowGame game,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _SoundPickerSheet(game: game),
  );
}

IconData _iconForSoundStyle(ArrowSoundStyle style) {
  return switch (style) {
    ArrowSoundStyle.zip => Icons.bolt_rounded,
    ArrowSoundStyle.snap => Icons.flash_on_rounded,
    ArrowSoundStyle.bubble => Icons.bubble_chart_rounded,
    ArrowSoundStyle.laser => Icons.graphic_eq_rounded,
    ArrowSoundStyle.whistle => Icons.waves_rounded,
    ArrowSoundStyle.boing => Icons.sports_basketball_rounded,
    ArrowSoundStyle.zipZing => Icons.auto_awesome_rounded,
    ArrowSoundStyle.plop => Icons.water_drop_rounded,
    ArrowSoundStyle.twang => Icons.music_note_rounded,
  };
}

class _SoundPickerSheet extends StatelessWidget {
  final ArrowFlowGame game;

  const _SoundPickerSheet({required this.game});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.72;

    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final selected = hud.soundStyle;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(maxHeight: maxHeight),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                // Grabber handle
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.boardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),

                // Header
                Row(
                  children: [
                    Icon(
                      Icons.music_note_rounded,
                      size: 20,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Exit Sound',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${ArrowSoundStyle.values.length} styles',
                      style: TextStyle(
                        color: palette.inkSubtle,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Compact Master Sound & Haptics toggle pills
                Row(
                  children: [
                    Expanded(
                      child: _QuickTogglePill(
                        palette: palette,
                        icon: hud.soundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        label: hud.soundEnabled ? 'Sound On' : 'Sound Off',
                        enabled: hud.soundEnabled,
                        onTap: () {
                          if (hud.hapticsEnabled) {
                            HapticFeedback.selectionClick();
                          }
                          game.toggleSound();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickTogglePill(
                        palette: palette,
                        icon: hud.hapticsEnabled
                            ? Icons.vibration_rounded
                            : Icons.smartphone_rounded,
                        label: hud.hapticsEnabled
                            ? 'Haptics On'
                            : 'Haptics Off',
                        enabled: hud.hapticsEnabled,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          game.toggleHaptics();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Scrollable sound style list
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: ArrowSoundStyle.values.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final style = ArrowSoundStyle.values[index];
                      final isSelected = style == selected;
                      return _SoundStyleCard(
                        style: style,
                        palette: palette,
                        selected: isSelected,
                        muted: !hud.soundEnabled,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          game.selectSoundStyle(style, preview: true);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickTogglePill extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _QuickTogglePill({
    required this.palette,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = enabled
        ? palette.accent.withValues(alpha: palette.isDark ? 0.16 : 0.12)
        : palette.surfaceElevated.withValues(alpha: 0.65);
    final borderColor = enabled
        ? palette.accent.withValues(alpha: 0.7)
        : palette.boardBorder;
    final fgColor = enabled ? palette.accent : palette.inkSubtle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fgColor),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled ? palette.ink : palette.inkSubtle,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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

class _SoundStyleCard extends StatelessWidget {
  final ArrowSoundStyle style;
  final ArrowPalette palette;
  final bool selected;
  final bool muted;
  final VoidCallback onTap;

  const _SoundStyleCard({
    required this.style,
    required this.palette,
    required this.selected,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = palette.accent;
    final borderColor = selected
        ? accent
        : palette.boardBorder.withValues(alpha: 0.9);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: palette.isDark ? 0.14 : 0.10)
                : palette.surfaceElevated.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: selected ? 1.8 : 1.0),
          ),
          child: Row(
            children: [
              // Clean icon badge
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: palette.isDark ? 0.24 : 0.16)
                      : palette.boardSurface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: selected
                        ? accent.withValues(alpha: 0.55)
                        : palette.boardBorder.withValues(alpha: 0.8),
                  ),
                ),
                child: Icon(
                  _iconForSoundStyle(style),
                  size: 19,
                  color: selected
                      ? accent
                      : (muted ? palette.inkSubtle : palette.inkMuted),
                ),
              ),
              const SizedBox(width: 12),

              // Label + short subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      style.label,
                      style: TextStyle(
                        color: muted && !selected
                            ? palette.inkMuted
                            : palette.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.15,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      muted ? '${style.subtitle} · Muted' : style.subtitle,
                      style: TextStyle(
                        color: palette.inkMuted,
                        fontSize: 11.8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // Checkmark indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? accent : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? accent
                        : palette.inkSubtle.withValues(alpha: 0.45),
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: palette.isDark
                            ? const Color(0xFF0E1216)
                            : Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
