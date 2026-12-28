import 'package:arrow_puzzle/game/services/milestone_service.dart';
import 'package:arrow_puzzle/game/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Daily Streak Counter', () {
    test('increments on consecutive days, stays same on same day, resets on gap', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.initialize();

      // First completion sets streak = 1.
      await storage.recordDailyCompletion('2026-12-26', 2);
      expect(storage.storedDailyStreakCount, 1);
      expect(storage.lastDailyCompletedDate, '2026-12-26');

      // Replaying same day keeps streak unchanged.
      await storage.recordDailyCompletion('2026-12-26', 3);
      expect(storage.storedDailyStreakCount, 1);
      expect(storage.lastDailyCompletedDate, '2026-12-26');

      // Next consecutive day increments to 2.
      await storage.recordDailyCompletion('2026-12-27', 2);
      expect(storage.storedDailyStreakCount, 2);
      expect(storage.lastDailyCompletedDate, '2026-12-27');

      // Active streak stays alive when queried today (yesterday completed).
      expect(
        storage.getActiveDailyStreak(now: DateTime(2026, 12, 28)),
        2,
      );

      // Active streak displays 0 when last completion is older than yesterday.
      expect(
        storage.getActiveDailyStreak(now: DateTime(2026, 12, 29)),
        0,
      );

      // Gap of 2+ days resets streak back to 1.
      await storage.recordDailyCompletion('2026-12-30', 3);
      expect(storage.storedDailyStreakCount, 1);
      expect(storage.lastDailyCompletedDate, '2026-12-30');
    });
  });

  group('MilestoneService', () {
    test('evaluates all 7 milestones and awards coins only once on claim', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.initialize();

      final initial = MilestoneService.evaluate(storage);
      expect(initial.length, 7);
      expect(MilestoneService.hasUnclaimed(initial), isFalse);

      // Trigger Flow Master (8x Flow Combo).
      await storage.recordFlowCombo(8);
      // Trigger Collector (3 skins unlocked: classic_slate + 2).
      await storage.unlockArrowSkin('cyber_chevron');
      await storage.unlockArrowSkin('neon_pulse');

      final evaluated = MilestoneService.evaluate(storage);
      final flowMaster = evaluated.firstWhere((m) => m.id == MilestoneService.idFlowMaster);
      final collector = evaluated.firstWhere((m) => m.id == MilestoneService.idCollector);

      expect(flowMaster.isUnlocked, isTrue);
      expect(flowMaster.isClaimable, isTrue);
      expect(collector.isUnlocked, isTrue);
      expect(MilestoneService.unclaimedCount(evaluated), 2);

      // Claiming Flow Master awards +120 coins once.
      final firstClaim = await MilestoneService.claimMilestone(
        storage,
        MilestoneService.idFlowMaster,
      );
      expect(firstClaim, 120);
      expect(storage.totalCoins, 120);

      // Double-claim is strictly a no-op.
      final secondClaim = await MilestoneService.claimMilestone(
        storage,
        MilestoneService.idFlowMaster,
      );
      expect(secondClaim, 0);
      expect(storage.totalCoins, 120);

      final afterClaim = MilestoneService.evaluate(storage);
      expect(
        afterClaim.firstWhere((m) => m.id == MilestoneService.idFlowMaster).isClaimed,
        isTrue,
      );
      expect(MilestoneService.unclaimedCount(afterClaim), 1);
    });
  });
}
