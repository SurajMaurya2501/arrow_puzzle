/// Pure logic for ArrowFlow's 3-Star Mastery rating system.
///
/// Rewards clean, mistake-free solving with zero timers or move limits:
/// - **3 Stars (Gold):** `mistakesMade == 0 && hintsUsed == 0`
/// - **2 Stars:** `(mistakesMade + hintsUsed) == 1`
/// - **1 Star:** Any other completed clear (2+ mistakes/hints combined)
class StarRating {
  static const int minStars = 1;
  static const int maxStars = 3;

  const StarRating._();

  /// Calculates the star rating (1..3) for a completed level attempt.
  static int calculate({
    required int mistakesMade,
    required int hintsUsed,
  }) {
    final safeMistakes = mistakesMade < 0 ? 0 : mistakesMade;
    final safeHints = hintsUsed < 0 ? 0 : hintsUsed;

    if (safeMistakes == 0 && safeHints == 0) {
      return 3;
    }
    if ((safeMistakes + safeHints) == 1) {
      return 2;
    }
    return 1;
  }

  /// Returns a crisp 1-line feedback breakdown for the Win overlay.
  static String breakdownMessage(int stars) {
    return switch (stars) {
      3 => 'Flawless Clear!',
      2 => 'Almost perfect — 1 mistake or hint',
      _ => 'Cleared — replay for 3★',
    };
  }
}
