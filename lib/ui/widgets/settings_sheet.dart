import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/logic/seasonal_event.dart';
import '../../theme/palette.dart';
import '../overlays/how_to_play_overlay.dart';
import 'auth_gate_sheet.dart';
import 'sound_picker_sheet.dart';
import 'theme_picker_sheet.dart';

/// Opens the unified Settings bottom sheet grouping audio, appearance,
/// seasonal effects, reminders, and quick help in one clean gaming menu.
Future<void> showSettingsSheet({
  required BuildContext context,
  required ArrowFlowGame game,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _SettingsSheet(game: game),
  );
}

class _SettingsSheet extends StatelessWidget {
  final ArrowFlowGame game;

  const _SettingsSheet({required this.game});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.82;
    final event = SeasonalEvent.detect();
    final seasonalLabel = event == SeasonalEvent.none
        ? 'Seasonal Effects'
        : '${event.label} Effects';
    final seasonalSubtitle = event == SeasonalEvent.none
        ? 'Ambient drifting effects'
        : 'Flying icon & festive overlay';

    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.isOnHome ? ArrowPalette.obsidianFlow : hud.palette;
        final activeTheme = hud.palette;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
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
                      Icons.settings_rounded,
                      size: 20,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Settings',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Close',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        foregroundColor: palette.inkMuted,
                        backgroundColor:
                            palette.surfaceElevated.withValues(alpha: 0.7),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ACCOUNT & CLOUD SAVE
                        _SectionLabel(palette: palette, text: 'CLOUD SAVE'),
                        const SizedBox(height: 8),
                        _SettingsCard(
                          palette: palette,
                          children: [
                            if (!hud.isCloudSignedIn)
                              _SettingsNavRow(
                                palette: palette,
                                icon: Icons.cloud_upload_outlined,
                                title: 'Sign in to Save',
                                valueLabel: 'Guest',
                                valueAccent: true,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  showAuthGateSheet(
                                    context: context,
                                    game: game,
                                  );
                                },
                              )
                            else ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    _SettingsIconBadge(
                                      palette: palette,
                                      icon: Icons.cloud_done_rounded,
                                      active: true,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            hud.cloudDisplayName ??
                                                'Google Account',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: palette.ink,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            'Cloud Save active',
                                            style: TextStyle(
                                              color: palette.accent,
                                              fontSize: 11.8,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _RowDivider(palette: palette),
                              _SettingsNavRow(
                                palette: palette,
                                icon: Icons.logout_rounded,
                                title: 'Sign Out',
                                onTap: () async {
                                  HapticFeedback.selectionClick();
                                  await game.signOutFromCloud();
                                },
                              ),
                              _RowDivider(palette: palette),
                              _SettingsNavRow(
                                palette: palette,
                                icon: Icons.delete_outline_rounded,
                                title: 'Delete Account & Data',
                                onTap: () => _confirmDeleteAccount(
                                  context: context,
                                  game: game,
                                  palette: palette,
                                ),
                              ),
                            ],
                          ],
                        ),

                        const SizedBox(height: 16),

                        // AUDIO & FEEL
                        _SectionLabel(palette: palette, text: 'AUDIO & FEEL'),
                        const SizedBox(height: 8),
                        _SettingsCard(
                          palette: palette,
                          children: [
                            _SettingsToggleRow(
                              palette: palette,
                              icon: hud.soundEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              title: 'Sound Effects',
                              subtitle: hud.soundEnabled ? 'On' : 'Muted',
                              value: hud.soundEnabled,
                              onChanged: () {
                                if (hud.hapticsEnabled) {
                                  HapticFeedback.selectionClick();
                                }
                                game.toggleSound();
                              },
                            ),
                            _RowDivider(palette: palette),
                            _SettingsNavRow(
                              palette: palette,
                              icon: Icons.music_note_rounded,
                              title: 'Arrow Exit Sound',
                              valueLabel: hud.soundStyle.label,
                              onTap: () => showSoundPickerSheet(
                                context: context,
                                game: game,
                              ),
                            ),
                            _RowDivider(palette: palette),
                            _SettingsToggleRow(
                              palette: palette,
                              icon: hud.hapticsEnabled
                                  ? Icons.vibration_rounded
                                  : Icons.smartphone_rounded,
                              title: 'Haptics',
                              subtitle: hud.hapticsEnabled
                                  ? 'Subtle tap feedback'
                                  : 'Off',
                              value: hud.hapticsEnabled,
                              onChanged: () {
                                HapticFeedback.selectionClick();
                                game.toggleHaptics();
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // APPEARANCE
                        _SectionLabel(palette: palette, text: 'APPEARANCE'),
                        const SizedBox(height: 8),
                        _SettingsCard(
                          palette: palette,
                          children: [
                            _SettingsNavRow(
                              palette: palette,
                              icon: Icons.palette_outlined,
                              title: 'Theme',
                              valueLabel: activeTheme.name,
                              leadingDotColor: activeTheme.accent,
                              onTap: () => showThemePickerSheet(
                                context: context,
                                selectedThemeIdListenable: game.themeIdNotifier,
                                onSelectTheme: game.selectTheme,
                              ),
                            ),
                            _RowDivider(palette: palette),
                            _SettingsToggleRow(
                              palette: palette,
                              icon: hud.showSeasonalEffects
                                  ? Icons.auto_awesome_rounded
                                  : Icons.auto_awesome_outlined,
                              title: seasonalLabel,
                              subtitle: seasonalSubtitle,
                              value: hud.showSeasonalEffects,
                              onChanged: () {
                                if (hud.hapticsEnabled) {
                                  HapticFeedback.selectionClick();
                                }
                                game.toggleSeasonalEffects();
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // GENERAL
                        _SectionLabel(palette: palette, text: 'GENERAL'),
                        const SizedBox(height: 8),
                        _SettingsCard(
                          palette: palette,
                          children: [
                            if (hud.hasPromptedReminders &&
                                !hud.notificationsPermitted) ...[
                              _SettingsNavRow(
                                palette: palette,
                                icon: Icons.notifications_active_outlined,
                                title: 'Daily Reminders',
                                valueLabel: 'Enable',
                                valueAccent: true,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  game.enableNotificationsFromHome();
                                },
                              ),
                              _RowDivider(palette: palette),
                            ],
                            _SettingsNavRow(
                              palette: palette,
                              icon: Icons.help_outline_rounded,
                              title: 'How to Play',
                              onTap: () {
                                HapticFeedback.selectionClick();
                                showHowToPlayCarousel(
                                  context: context,
                                  palette: palette,
                                  finalButtonLabel: 'Got it',
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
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

Future<void> _confirmDeleteAccount({
  required BuildContext context,
  required ArrowFlowGame game,
  required ArrowPalette palette,
}) async {
  HapticFeedback.selectionClick();
  final confirmed = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.56),
    builder: (ctx) => AlertDialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: palette.boardBorder),
      ),
      title: Text(
        'Delete Account & Data?',
        style: TextStyle(
          color: palette.ink,
          fontSize: 17.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        'This permanently deletes your cloud save and leaderboard entry from Firebase. Your local device progress will remain unless you clear app data.',
        style: TextStyle(
          color: palette.inkMuted,
          fontSize: 13.5,
          height: 1.38,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text('Cancel', style: TextStyle(color: palette.inkMuted)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: palette.error,
            foregroundColor: Colors.white,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    final ok = await game.deleteCloudAccountAndData();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Account and cloud data deleted.'
                : (game.cloudSync.state.lastError ??
                    'Could not delete account right now.'),
          ),
        ),
      );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final ArrowPalette palette;
  final String text;

  const _SectionLabel({
    required this.palette,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          color: palette.inkSubtle,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final ArrowPalette palette;
  final List<Widget> children;

  const _SettingsCard({
    required this.palette,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.boardBorder.withValues(alpha: 0.9),
          width: 1.1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  final ArrowPalette palette;

  const _RowDivider({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 56,
      endIndent: 14,
      color: palette.boardBorder.withValues(alpha: 0.65),
    );
  }
}

class _SettingsIconBadge extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final bool active;

  const _SettingsIconBadge({
    required this.palette,
    required this.icon,
    this.active = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: active
            ? palette.accent.withValues(alpha: palette.isDark ? 0.16 : 0.12)
            : palette.boardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? palette.accent.withValues(alpha: 0.35)
              : palette.boardBorder.withValues(alpha: 0.8),
        ),
      ),
      child: Icon(
        icon,
        size: 18,
        color: active ? palette.accent : palette.inkSubtle,
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final VoidCallback onChanged;

  const _SettingsToggleRow({
    required this.palette,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onChanged,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              _SettingsIconBadge(
                palette: palette,
                icon: icon,
                active: value,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: palette.inkMuted,
                          fontSize: 11.8,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: value,
                onChanged: (_) => onChanged(),
                activeThumbColor: palette.accent,
                activeTrackColor: palette.accent.withValues(alpha: 0.35),
                inactiveThumbColor: palette.inkSubtle,
                inactiveTrackColor: palette.boardBorder.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String title;
  final String? valueLabel;
  final bool valueAccent;
  final Color? leadingDotColor;
  final VoidCallback onTap;

  const _SettingsNavRow({
    required this.palette,
    required this.icon,
    required this.title,
    this.valueLabel,
    this.valueAccent = false,
    this.leadingDotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              _SettingsIconBadge(
                palette: palette,
                icon: icon,
                active: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (leadingDotColor != null) ...[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: leadingDotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (valueLabel != null)
                Text(
                  valueLabel!,
                  style: TextStyle(
                    color: valueAccent ? palette.accent : palette.inkMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: palette.inkSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
