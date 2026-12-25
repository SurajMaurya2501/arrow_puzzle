import 'package:arrow_puzzle/game/services/economy_service.dart';
import 'package:arrow_puzzle/game/services/storage_service.dart';
import 'package:arrow_puzzle/theme/arrow_skins.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('EconomyService', () {
    test('scoreForEscape scales with flowCombo and adds twin bonus', () {
      expect(
        EconomyService.scoreForEscape(flowCombo: 0, isTwinEscape: false),
        10,
      );
      expect(
        EconomyService.scoreForEscape(flowCombo: 3, isTwinEscape: false),
        16,
      );
      expect(
        EconomyService.scoreForEscape(flowCombo: 3, isTwinEscape: true),
        41,
      );
    });

    test('calculateLevelClearCoins pays tier amount on first clear', () {
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 1, previousStars: 0),
        20,
      );
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 2, previousStars: 0),
        35,
      );
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 3, previousStars: 0),
        60,
      );
    });

    test('calculateLevelClearCoins pays difference on star upgrade and 0 otherwise', () {
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 3, previousStars: 1),
        40,
      );
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 3, previousStars: 2),
        25,
      );
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 2, previousStars: 2),
        0,
      );
      expect(
        EconomyService.calculateLevelClearCoins(newStars: 1, previousStars: 3),
        0,
      );
    });

    test('daily clear adds +50 bonus only on first completion', () {
      expect(
        EconomyService.calculateLevelClearCoins(
          newStars: 3,
          previousStars: 0,
          isDaily: true,
        ),
        110,
      );
      expect(
        EconomyService.calculateLevelClearCoins(
          newStars: 3,
          previousStars: 1,
          isDaily: true,
        ),
        40,
      );
    });
  });

  group('StorageService economy & arrow skins', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists coins, levelScore, unlocked skins, and equipped skin', () async {
      final storage = StorageService();
      await storage.initialize();

      expect(storage.totalCoins, 0);
      expect(storage.levelScore, 0);
      expect(storage.unlockedArrowSkins, [ArrowSkin.classicSlate.id]);
      expect(storage.equippedArrowSkinId, ArrowSkin.classicSlate.id);

      await storage.addCoins(120);
      expect(storage.totalCoins, 120);

      final failedSpend = await storage.spendCoins(200);
      expect(failedSpend, isFalse);
      expect(storage.totalCoins, 120);

      final okSpend = await storage.spendCoins(100);
      expect(okSpend, isTrue);
      expect(storage.totalCoins, 20);

      await storage.unlockArrowSkin(ArrowSkin.cyberChevron.id);
      await storage.setEquippedArrowSkinId(ArrowSkin.cyberChevron.id);
      await storage.setLevelScore(48);

      expect(
        storage.unlockedArrowSkins,
        containsAll([ArrowSkin.classicSlate.id, ArrowSkin.cyberChevron.id]),
      );
      expect(storage.equippedArrowSkinId, ArrowSkin.cyberChevron.id);
      expect(storage.levelScore, 48);
    });
  });
}
