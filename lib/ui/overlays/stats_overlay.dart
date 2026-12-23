import 'package:flutter/material.dart';

import '../../game/arrow_flow_game.dart';
import '../../theme/palette.dart';

/// Opens the minimalist Personal Stats Card modal with a smooth scale/fade
/// entrance (`Curves.easeOutCubic`).
Future<void> showStatsOverlay({
  required BuildContext context,
  required ArrowFlowGame game,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Stats',
    barrierColor: Colors.black.withValues(alpha: 0.50),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return _PersonalStatsModal(game: game);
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
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PersonalStatsModal extends StatelessWidget {
  final ArrowFlowGame game;

  const _PersonalStatsModal({required this.game});

  static String _formatWithCommas(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final fromEnd = s.length - i;
      buffer.write(s[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final streakDays = hud.currentDailyStreak;
        final streakText = streakDays == 1 ? '1 day' : '$streakDays days';

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 360),
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: palette.boardBorder, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: palette.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.accent.withValues(alpha: 0.30),
                            ),
                          ),
                          child: Icon(
                            Icons.emoji_events_outlined,
                            size: 20,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Personal Stats',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Lifetime ArrowFlow progress',
                                style: TextStyle(
                                  color: palette.inkMuted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Crisp 2×3 Stat Grid
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            palette: palette,
                            label: 'LEVELS CLEARED',
                            value: '${hud.totalLevelsCleared}',
                            icon: Icons.layers_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            palette: palette,
                            label: 'TOTAL STARS',
                            value: '★ ${hud.totalStars}',
                            icon: Icons.star_rounded,
                            valueColor: palette.starGold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            palette: palette,
                            label: 'PERFECT BOARDS',
                            value: '${hud.perfectBoardsCount}',
                            icon: Icons.workspace_premium_outlined,
                            subtitle: '3★ clears',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            palette: palette,
                            label: 'BEST FLOW',
                            value: '${hud.longestFlowCombo}×',
                            icon: Icons.bolt_rounded,
                            valueColor: hud.longestFlowCombo > 0
                                ? palette.accent
                                : palette.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            palette: palette,
                            label: 'DAILY STREAK',
                            value: streakText,
                            icon: Icons.local_fire_department_outlined,
                            subtitle: 'Best: ${hud.longestDailyStreak}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            palette: palette,
                            label: 'ARROWS CLEARED',
                            value: _formatWithCommas(hud.totalArrowsCleared),
                            icon: Icons.north_east_rounded,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: palette.inkMuted,
                        minimumSize: const Size(100, 40),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final ArrowPalette palette;
  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;
  final Color? valueColor;

  const _StatTile({
    required this.palette,
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.boardBorder.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 14,
                color: palette.inkSubtle,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.inkSubtle,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.65,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? palette.ink,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyle(
                color: palette.inkMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
