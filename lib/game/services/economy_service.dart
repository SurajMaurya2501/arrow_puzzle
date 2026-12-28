import 'dart:math' as math;

/// Offline score & coin economy rules for ArrowFlow.
///
/// Formulas:
/// - Base arrow escape score: `10 + (flowCombo * 2)`
/// - Twin arrow simultaneous escape bonus: `+25`
/// - Level clear coin payouts:
///   - 1★ Clear: `+20` coins
///   - 2★ Clear: `+35` coins
///   - 3★ Clear (Perfect): `+60` coins
///   - Daily Puzzle Clear: `+50` bonus coins
/// - Replaying a level to upgrade stars (e.g. 1★/2★ → 3★) awards only the
///   star-tier difference so players are rewarded for mastery without farming.
class EconomyService {
  const EconomyService._();

  static const int baseArrowScore = 10;
  static const int comboScoreMultiplier = 2;
  static const int twinBonusScore = 25;

  static const int coinsForOneStar = 20;
  static const int coinsForTwoStars = 35;
  static const int coinsForThreeStars = 60;
  static const int dailyClearBonusCoins = 50;
  static const int seasonalFlybyBonusCoins = 5;

  /// Calculates score earned for an arrow (or twin pair) escape.
  static int scoreForEscape({
    required int flowCombo,
    required bool isTwinEscape,
  }) {
    final safeCombo = math.max(0, flowCombo);
    final escapeScore = baseArrowScore + (safeCombo * comboScoreMultiplier);
    return escapeScore + (isTwinEscape ? twinBonusScore : 0);
  }

  /// Returns the coin value associated with a given star rating (0–3).
  static int coinsForStars(int stars) {
    if (stars >= 3) return coinsForThreeStars;
    if (stars == 2) return coinsForTwoStars;
    if (stars == 1) return coinsForOneStar;
    return 0;
  }

  /// Computes the coins earned when clearing a level or Daily Puzzle.
  ///
  /// - First clear of a level (`previousStars == 0`): full star tier payout.
  /// - Replay with higher stars (`newStars > previousStars`): awards the
  ///   difference (`coinsForStars(newStars) - coinsForStars(previousStars)`).
  /// - Replay with equal or lower stars: `0` coins (prevents farming).
  /// - Daily Puzzle first clear (`isDaily && previousStars == 0`): adds `+50`
  ///   bonus coins on top of the star tier payout.
  /// - Boss / Master levels (`isBossLevel == true`): awards a `2×` coin payout.
  static int calculateLevelClearCoins({
    required int newStars,
    required int previousStars,
    bool isDaily = false,
    bool isBossLevel = false,
  }) {
    final clampedNew = newStars.clamp(1, 3);
    final clampedPrev = previousStars.clamp(0, 3);

    var payout = 0;
    if (clampedNew > clampedPrev) {
      payout += coinsForStars(clampedNew) - coinsForStars(clampedPrev);
    }
    if (isDaily && clampedPrev == 0) {
      payout += dailyClearBonusCoins;
    }
    if (isBossLevel && payout > 0) {
      payout *= 2;
    }
    return payout;
  }
}
