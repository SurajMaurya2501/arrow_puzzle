/// Offline calendar-based seasonal events for ArrowFlow's subtle top flyby.
enum SeasonalEvent {
  /// Dec 15 – Dec 31 (and Jan 1–2 outside the New Year window).
  christmas('Christmas'),

  /// Late October – mid November (covers shifting lunar Diwali dates).
  diwali('Diwali'),

  /// Jan 1 – Jan 3.
  newYear('New Year'),

  /// Default calm year-round mini glowing comet arrow.
  none('Default');

  final String label;
  const SeasonalEvent(this.label);

  /// Optional debug override to preview a specific seasonal flyby immediately.
  /// Set back to `null` to restore automatic `DateTime.now()` detection.
  static SeasonalEvent? debugOverride = SeasonalEvent.christmas;

  /// Resolves the active seasonal event purely offline from [now] (defaults to
  /// `DateTime.now()`), respecting [debugOverride] when non-null.
  static SeasonalEvent detect({DateTime? now}) {
    if (debugOverride != null) return debugOverride!;

    final date = now ?? DateTime.now();
    final m = date.month;
    final d = date.day;

    // Jan 1 – Jan 3: subtle corner confetti & firework sparks.
    if (m == 1 && d >= 1 && d <= 3) {
      return SeasonalEvent.newYear;
    }

    // Dec 15 – Jan 2: Santa sleigh + reindeer silhouette & drifting snow.
    // (Jan 1–2 are handled by `newYear` above; Dec 15–31 show Christmas.)
    if ((m == 12 && d >= 15) || (m == 1 && d <= 2)) {
      return SeasonalEvent.christmas;
    }

    // Late Oct – mid Nov: warm golden floating sky lanterns.
    if ((m == 10 && d >= 20) || (m == 11 && d <= 18)) {
      return SeasonalEvent.diwali;
    }

    return SeasonalEvent.none;
  }

  /// Whether this event displays a gliding tappable bonus object across the
  /// top safe area.
  bool get hasGlidingBonusTarget => true;
}
