import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/logic/daily_puzzle_service.dart';
import '../../theme/palette.dart';

/// Opens the sleek Daily Puzzle & Streak Calendar modal with a smooth
/// scale/fade entrance (`Curves.easeOutCubic`).
Future<void> showDailyCalendarOverlay({
  required BuildContext context,
  required ArrowFlowGame game,
  required VoidCallback onPlayToday,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Daily Puzzle',
    barrierColor: Colors.black.withValues(alpha: 0.50),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return _DailyCalendarModal(
        game: game,
        onPlayToday: () {
          Navigator.of(ctx).pop();
          onPlayToday();
        },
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
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _DailyCalendarModal extends StatelessWidget {
  final ArrowFlowGame game;
  final VoidCallback onPlayToday;

  const _DailyCalendarModal({
    required this.game,
    required this.onPlayToday,
  });

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final today = DailyPuzzleService.normalizeDate(DateTime.now());
        final streak = hud.currentDailyStreak;
        final streakLabel = streak == 1 ? '1 day' : '$streak days';

        final isCompleted = hud.isTodayDailyCompleted;
        final todayStars = hud.todayDailyStars;
        final isPerfected = isCompleted && todayStars >= 3;

        final ctaText = !isCompleted
            ? "Play Today's Puzzle"
            : (isPerfected ? 'Completed ★ 3/3' : 'Replay for 3★');

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 360),
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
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
                    // Header: Title + Streak badge + Close button
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Daily Puzzle #${hud.todayDailyNumber}',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_monthNames[today.month - 1]} ${today.year}',
                                style: TextStyle(
                                  color: palette.inkMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: streak > 0
                                ? palette.starGold.withValues(
                                    alpha: palette.isDark ? 0.18 : 0.14,
                                  )
                                : palette.surfaceElevated,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: streak > 0
                                  ? palette.starGold.withValues(alpha: 0.45)
                                  : palette.boardBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '🔥',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: streak > 0 ? null : palette.inkSubtle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                streakLabel,
                                style: TextStyle(
                                  color: streak > 0
                                      ? (palette.isDark
                                          ? palette.starGold
                                          : palette.ink)
                                      : palette.inkMuted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Weekday headers
                    Row(
                      children: _weekdayLabels
                          .map(
                            (label) => Expanded(
                              child: Center(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: palette.inkSubtle,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),

                    // Compact monthly calendar grid
                    _MonthCalendarGrid(
                      palette: palette,
                      today: today,
                      completedDates: hud.completedDailyDates.toSet(),
                      dailyStars: hud.dailyStars,
                    ),

                    const SizedBox(height: 20),

                    // Primary Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: isPerfected
                          ? OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                onPlayToday();
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.accent,
                                side: BorderSide(
                                  color: palette.accent.withValues(alpha: 0.55),
                                  width: 1.4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: Icon(
                                Icons.check_circle_rounded,
                                size: 19,
                                color: palette.accent,
                              ),
                              label: Text(
                                ctaText,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : FilledButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                onPlayToday();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.ink,
                                foregroundColor: palette.background,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: Icon(
                                isCompleted
                                    ? Icons.star_rounded
                                    : Icons.play_arrow_rounded,
                                size: 20,
                                color: isCompleted
                                    ? palette.starGold
                                    : palette.background,
                              ),
                              label: Text(
                                ctaText,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                    ),

                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: palette.inkMuted,
                        minimumSize: const Size(88, 36),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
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

class _MonthCalendarGrid extends StatelessWidget {
  final ArrowPalette palette;
  final DateTime today;
  final Set<String> completedDates;
  final Map<String, int> dailyStars;

  const _MonthCalendarGrid({
    required this.palette,
    required this.today,
    required this.completedDates,
    required this.dailyStars,
  });

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(today.year, today.month, 1);
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    // Monday = 0 ... Sunday = 6
    final leadingBlanks = (firstOfMonth.weekday - 1) % 7;
    final totalSlots = leadingBlanks + daysInMonth;
    final rowCount = (totalSlots / 7).ceil();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: palette.isDark ? 0.65 : 0.75),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.boardBorder.withValues(alpha: 0.75)),
      ),
      child: Column(
        children: List.generate(rowCount, (rowIdx) {
          return Padding(
            padding: EdgeInsets.only(top: rowIdx == 0 ? 0 : 6),
            child: Row(
              children: List.generate(7, (colIdx) {
                final slot = rowIdx * 7 + colIdx;
                final day = slot - leadingBlanks + 1;
                if (day < 1 || day > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 36));
                }

                final date = DateTime(today.year, today.month, day);
                final key = DailyPuzzleService.dateKey(date);
                final isToday = day == today.day;
                final isFuture = date.isAfter(today);
                final isCompleted = completedDates.contains(key);
                final stars = dailyStars[key] ?? 0;

                return Expanded(
                  child: Center(
                    child: _CalendarDayCell(
                      palette: palette,
                      day: day,
                      isToday: isToday,
                      isFuture: isFuture,
                      isCompleted: isCompleted,
                      stars: stars,
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  final ArrowPalette palette;
  final int day;
  final bool isToday;
  final bool isFuture;
  final bool isCompleted;
  final int stars;

  const _CalendarDayCell({
    required this.palette,
    required this.day,
    required this.isToday,
    required this.isFuture,
    required this.isCompleted,
    required this.stars,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isCompleted
        ? palette.accent.withValues(alpha: palette.isDark ? 0.24 : 0.18)
        : Colors.transparent;

    final border = isToday
        ? Border.all(color: palette.accent, width: 1.8)
        : (isCompleted
            ? Border.all(
                color: palette.accent.withValues(alpha: 0.35),
                width: 1.0,
              )
            : null);

    final textColor = isCompleted
        ? palette.ink
        : (isToday
            ? palette.ink
            : (isFuture
                ? palette.inkSubtle.withValues(alpha: 0.42)
                : palette.inkMuted.withValues(alpha: 0.72)));

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: border,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            '$day',
            style: TextStyle(
              color: textColor,
              fontSize: 12.5,
              fontWeight: (isToday || isCompleted)
                  ? FontWeight.w700
                  : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (isCompleted)
            Positioned(
              bottom: 3,
              child: Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stars >= 3 ? palette.starGold : palette.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
