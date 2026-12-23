import 'dart:math';

import 'arrow_model.dart';
import 'level_generator.dart';

/// Deterministic offline Daily Puzzle generator and streak calculator.
///
/// Uses the player's local calendar date (`YYYYMMDD`) to seed [Random] so
/// every player receives the exact same solvable board for a given day with
/// zero network or server calls required.
class DailyPuzzleService {
  /// Fixed launch epoch used to compute human-friendly daily numbers
  /// (`Daily #1`, `Daily #2`, ...).
  static final DateTime launchEpoch = DateTime(2026, 12, 1);

  /// Clean standard grid sizes rotated deterministically by the day's seed.
  /// Stored as `(rows, cols)`.
  static const List<(int rows, int cols)> _gridVariants = [
    (6, 6),
    (8, 6),
    (9, 7),
  ];

  const DailyPuzzleService();

  /// Normalizes [date] to local midnight (strips time-of-day components).
  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Formats [date] as a canonical `'YYYY-MM-DD'` storage key.
  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a `'YYYY-MM-DD'` key back into a local midnight [DateTime].
  /// Returns `null` if the string is malformed.
  static DateTime? parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final parsed = DateTime(y, m, d);
    // Reject overflow dates like 2026-02-31.
    if (parsed.year != y || parsed.month != m || parsed.day != d) return null;
    return parsed;
  }

  /// Returns a deterministic integer hash derived from local `YYYYMMDD`.
  static int dateSeed(DateTime date) {
    final normalized = normalizeDate(date);
    final yyyymmdd =
        normalized.year * 10000 + normalized.month * 100 + normalized.day;
    // Lightweight avalanche mix (positive 31-bit integer safe for Dart Random).
    var h = yyyymmdd;
    h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0x7fffffff;
    h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0x7fffffff;
    h = (h ^ (h >> 16)) & 0x7fffffff;
    return h;
  }

  /// Returns the 1-indexed human-friendly Daily number counting days since
  /// [launchEpoch]. Clamps to at least `1` for dates before launch.
  static int dailyNumber(DateTime date) {
    final normalized = normalizeDate(date);
    final diff = normalized.difference(launchEpoch).inDays;
    return max(1, diff + 1);
  }

  /// Generates the deterministic, guaranteed-solvable Daily Puzzle for [date]
  /// (defaults to local today).
  LevelData generateDailyPuzzle({
    DateTime? date,
    LevelGenerator generator = const LevelGenerator(),
  }) {
    final localDate = normalizeDate(date ?? DateTime.now());
    final number = dailyNumber(localDate);
    final seed = dateSeed(localDate);
    final rng = Random(seed);

    final (rows, cols) = _gridVariants[rng.nextInt(_gridVariants.length)];
    final isLarge = rows * cols >= 48;

    // Satisfying mid-to-hard mix of all ArrowFlow mechanics.
    final density = isLarge
        ? 0.62 + rng.nextDouble() * 0.08
        : 0.64 + rng.nextDouble() * 0.08;
    final deflectorCount = isLarge ? 2 + rng.nextInt(2) : 2;
    final twinPairCount = isLarge ? 1 + rng.nextInt(2) : 1;
    final keyLockPairs = isLarge ? 1 + rng.nextInt(2) : 1;
    final pivotCount = isLarge ? 2 + rng.nextInt(2) : 2;

    return generator.generateSeededLevel(
      levelNumber: number,
      rows: rows,
      cols: cols,
      rng: rng,
      density: density,
      deflectorCount: deflectorCount,
      twinPairCount: twinPairCount,
      keyLockPairs: keyLockPairs,
      pivotCount: pivotCount,
      title: 'Daily #$number',
    );
  }

  /// Computes the active daily streak ending today or yesterday.
  ///
  /// If today is completed, counts consecutive days back starting at today.
  /// If today is NOT yet completed, keeps the streak alive if yesterday was
  /// completed so the streak never prematurely shows `0`.
  static int computeCurrentStreak(
    Iterable<String> completedDates, {
    DateTime? now,
  }) {
    final set = completedDates.toSet();
    if (set.isEmpty) return 0;

    final today = normalizeDate(now ?? DateTime.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    DateTime cursor;
    if (set.contains(dateKey(today))) {
      cursor = today;
    } else if (set.contains(dateKey(yesterday))) {
      cursor = yesterday;
    } else {
      return 0;
    }

    var streak = 0;
    while (set.contains(dateKey(cursor))) {
      streak += 1;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  /// Computes the longest consecutive-day streak across [completedDates].
  static int computeLongestStreak(Iterable<String> completedDates) {
    final dates = <DateTime>[];
    final seen = <String>{};
    for (final raw in completedDates) {
      if (!seen.add(raw)) continue;
      final parsed = parseDateKey(raw);
      if (parsed != null) dates.add(parsed);
    }
    if (dates.isEmpty) return 0;

    dates.sort();
    var longest = 1;
    var run = 1;
    for (var i = 1; i < dates.length; i++) {
      final prev = dates[i - 1];
      final expectedNext = DateTime(prev.year, prev.month, prev.day + 1);
      if (dates[i].year == expectedNext.year &&
          dates[i].month == expectedNext.month &&
          dates[i].day == expectedNext.day) {
        run += 1;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }
    return longest;
  }

  /// Formats a crisp shareable summary string for the clipboard.
  static String formatShareSummary({
    required int dailyNumber,
    required int stars,
    required int mistakes,
    required int maxFlowCombo,
  }) {
    final mistakeLabel = mistakes == 1 ? '1 Mistake' : '$mistakes Mistakes';
    return 'ArrowFlow Daily #$dailyNumber — $stars★ | $mistakeLabel | ${maxFlowCombo}x Flow';
  }
}
