import 'package:flutter/foundation.dart';

import 'storage_service.dart';

/// Immutable offline achievement milestone with progress and coin payout.
@immutable
class Milestone {
  final String id;
  final String title;
  final String description;
  final int target;
  final int coinReward;
  final int progress;
  final bool isUnlocked;
  final bool isClaimed;

  const Milestone({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.coinReward,
    required this.progress,
    required this.isUnlocked,
    required this.isClaimed,
  });

  /// Normalized progress in `[0.0, 1.0]` for thin progress bars.
  double get normalizedProgress =>
      target <= 0 ? 1.0 : (progress / target).clamp(0.0, 1.0);

  /// Clamped display progress so UI reads e.g. `10 / 10` instead of `14 / 10`.
  int get displayProgress => progress.clamp(0, target);

  /// True when ready to be claimed right now.
  bool get isClaimable => isUnlocked && !isClaimed;
}

/// Evaluates and claims 100% offline milestone badges backed by
/// [StorageService] / `shared_preferences`.
class MilestoneService {
  const MilestoneService._();

  static const String idSteadyHands = 'steady_hands';
  static const String idFlowMaster = 'flow_master';
  static const String idCollector = 'collector';
  static const String idDailyHabit = 'daily_habit';
  static const String idDedicatedPlayer = 'dedicated_player';
  static const String idMasterTactician = 'master_tactician';
  static const String idSharpEye = 'sharp_eye';

  /// Builds the live evaluated list of all 7 offline milestones.
  static List<Milestone> evaluate(StorageService storage) {
    final claimed = storage.claimedMilestoneIds;
    final bestStreak = storage.longestDailyStreak;
    final activeStreak = storage.currentDailyStreak;
    final streakProgress = activeStreak > bestStreak ? activeStreak : bestStreak;

    final flawless = storage.flawlessLevelsCleared;
    final longestCombo = storage.longestFlowCombo;
    final unlockedSkins = storage.unlockedArrowSkins.length;
    final bossClears = storage.bossLevelsCleared;
    final threeStarLevels = storage.getPerfectLevelsCount();

    Milestone build({
      required String id,
      required String title,
      required String description,
      required int target,
      required int coinReward,
      required int progress,
    }) {
      return Milestone(
        id: id,
        title: title,
        description: description,
        target: target,
        coinReward: coinReward,
        progress: progress,
        isUnlocked: progress >= target,
        isClaimed: claimed.contains(id),
      );
    }

    return [
      build(
        id: idSteadyHands,
        title: 'Steady Hands',
        description: 'Clear 10 levels without a mistake',
        target: 10,
        coinReward: 100,
        progress: flawless,
      ),
      build(
        id: idFlowMaster,
        title: 'Flow Master',
        description: 'Hit an 8× Flow Combo',
        target: 8,
        coinReward: 120,
        progress: longestCombo,
      ),
      build(
        id: idCollector,
        title: 'Collector',
        description: 'Unlock 3 Arrow Skins in the Shop',
        target: 3,
        coinReward: 150,
        progress: unlockedSkins,
      ),
      build(
        id: idDailyHabit,
        title: 'Daily Habit',
        description: 'Reach a 3-day Daily Puzzle streak',
        target: 3,
        coinReward: 100,
        progress: streakProgress,
      ),
      build(
        id: idDedicatedPlayer,
        title: 'Dedicated Player',
        description: 'Reach a 7-day Daily Puzzle streak',
        target: 7,
        coinReward: 250,
        progress: streakProgress,
      ),
      build(
        id: idMasterTactician,
        title: 'Master Tactician',
        description: 'Clear your first Boss / Master Level (Level 10)',
        target: 1,
        coinReward: 150,
        progress: bossClears > 0 || storage.getLevelStars(10) > 0 ? 1 : 0,
      ),
      build(
        id: idSharpEye,
        title: 'Sharp Eye',
        description: 'Earn 3★ on 5 levels',
        target: 5,
        coinReward: 120,
        progress: threeStarLevels,
      ),
    ];
  }

  /// Returns `true` when at least one unlocked milestone has not been claimed.
  static bool hasUnclaimed(List<Milestone> milestones) =>
      milestones.any((m) => m.isClaimable);

  /// Returns the count of unlocked, unclaimed milestones.
  static int unclaimedCount(List<Milestone> milestones) =>
      milestones.where((m) => m.isClaimable).length;

  /// Claims the coin reward for [milestoneId] if unlocked and not yet claimed.
  ///
  /// Safe against double-taps: returns `0` if already claimed or locked.
  static Future<int> claimMilestone(
    StorageService storage,
    String milestoneId,
  ) async {
    if (storage.claimedMilestoneIds.contains(milestoneId)) {
      return 0;
    }
    final milestones = evaluate(storage);
    Milestone? target;
    for (final m in milestones) {
      if (m.id == milestoneId) {
        target = m;
        break;
      }
    }
    if (target == null || !target.isClaimable) {
      return 0;
    }

    await storage.markMilestoneClaimed(target.id);
    await storage.markMilestoneNotified(target.id);
    await storage.addCoins(target.coinReward);
    return target.coinReward;
  }

  /// Returns newly unlocked milestones that have not yet triggered an in-session
  /// toast banner.
  static List<Milestone> findUnnotifiedUnlocks(StorageService storage) {
    final notified = storage.notifiedMilestoneIds;
    return evaluate(storage)
        .where((m) => m.isClaimable && !notified.contains(m.id))
        .toList();
  }
}
