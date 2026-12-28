/// Pure logic for ArrowFlow's 3-Star Mastery rating system.
///
/// For Levels 1–7 (and default legacy calls):
/// - **3 Stars (Gold):** `mistakesMade == 0 && hintsUsed == 0`
/// - **2 Stars:** `(mistakesMade + hintsUsed) == 1`
/// - **1 Star:** Any other completed clear
///
/// For Level 8+ with Par tracking (`parMoves != null && currentMoves != null`):
/// - **1 Star:** Level cleared
/// - **2 Stars:** Cleared with zero mistakes (`mistakesMade == 0`)
/// - **3 Stars:** Cleared with zero mistakes **AND** `currentMoves <= parMoves`
class StarRating {
  static const int minStars = 1;
  static const int maxStars = 3;
  static const int parRuleStartLevel = 8;

  const StarRating._();

  /// Calculates the star rating (1..3) for a completed level attempt.
  static int calculate({
    required int mistakesMade,
    required int hintsUsed,
    int? currentMoves,
    int? parMoves,
    int? levelNumber,
  }) {
    final safeMistakes = mistakesMade < 0 ? 0 : mistakesMade;
    final safeHints = hintsUsed < 0 ? 0 : hintsUsed;

    final useParRule = (levelNumber ?? 0) >= parRuleStartLevel &&
        currentMoves != null &&
        parMoves != null &&
        parMoves > 0;

    if (useParRule) {
      if (safeMistakes == 0 && currentMoves <= parMoves) {
        return 3;
      }
      if (safeMistakes == 0) {
        return 2;
      }
      return 1;
    }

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
