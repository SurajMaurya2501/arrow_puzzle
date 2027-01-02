import 'package:arrow_puzzle/game/components/combo_popup.dart';
import 'package:arrow_puzzle/game/services/storage_service.dart';
import 'package:arrow_puzzle/theme/palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ComboCalloutSpec ladder', () {
    test('maps combo counts to escalating Candy Crush–style praise tiers', () {
      final dark = ArrowPalette.obsidianFlow;

      final c2 = ComboCalloutSpec.forCombo(2, dark);
      expect(c2.title, 'COMBO x2');
      expect(c2.praise, 'Nice!');
      expect(c2.sparkCount, 0);

      final c3 = ComboCalloutSpec.forCombo(3, dark);
      expect(c3.title, 'COMBO x3');
      expect(c3.praise, 'Good!');
      expect(c3.sparkCount, 0);

      final c4 = ComboCalloutSpec.forCombo(4, dark);
      expect(c4.title, 'COMBO x4');
      expect(c4.praise, 'Great!');
      expect(c4.sparkCount, 0);

      final c5 = ComboCalloutSpec.forCombo(5, dark);
      expect(c5.title, 'COMBO x5');
      expect(c5.praise, 'Awesome!');
      expect(c5.sparkCount, inInclusiveRange(4, 6));

      final c6 = ComboCalloutSpec.forCombo(6, dark);
      expect(c6.title, 'COMBO x6');
      expect(c6.praise, 'Awesome!');
      expect(c6.sparkCount, inInclusiveRange(4, 6));

      final c7 = ComboCalloutSpec.forCombo(7, dark);
      expect(c7.title, 'COMBO x7');
      expect(c7.praise, 'Brilliant!');
      expect(c7.sparkCount, inInclusiveRange(4, 6));
      expect(c7.useGradient, isTrue);

      final c10 = ComboCalloutSpec.forCombo(10, dark);
      expect(c10.title, 'COMBO x10+');
      expect(c10.praise, 'UNSTOPPABLE!');
      expect(c10.sparkCount, 6);
      expect(c10.useGradient, isTrue);

      final c14 = ComboCalloutSpec.forCombo(14, dark);
      expect(c14.title, 'COMBO x10+');
      expect(c14.praise, 'UNSTOPPABLE!');
    });

    test('adapts colors cleanly across dark and light ArrowPalette themes', () {
      final darkSpec = ComboCalloutSpec.forCombo(2, ArrowPalette.obsidianFlow);
      final lightSpec = ComboCalloutSpec.forCombo(2, ArrowPalette.paperAndInk);
      expect(darkSpec.primaryColor, isNot(equals(lightSpec.primaryColor)));
    });
  });

  group('StorageService daily hint limit', () {
    test('defaults to 3, decrements to 0, persists, and resets on new day', () async {
      SharedPreferences.setMockInitialValues({});
      final day1 = DateTime(2027, 1, 2, 10, 0);
      final day2 = DateTime(2027, 1, 3, 0, 5);

      final storage = StorageService();
      await storage.initialize();

      expect(await storage.ensureDailyHintsFresh(now: day1), 3);
      expect(storage.getRemainingDailyHints(now: day1), 3);
      expect(storage.lastHintResetDate, '2027-01-02');

      expect(await storage.consumeDailyHint(now: day1), 2);
      expect(await storage.consumeDailyHint(now: day1), 1);
      expect(await storage.consumeDailyHint(now: day1), 0);
      expect(await storage.consumeDailyHint(now: day1), 0);

      // Simulate app restart on the same day.
      final restarted = StorageService();
      await restarted.initialize();
      expect(restarted.getRemainingDailyHints(now: day1), 0);
      expect(await restarted.ensureDailyHintsFresh(now: day1), 0);
      expect(await restarted.consumeDailyHint(now: day1), 0);

      // Simulate next local calendar day.
      expect(restarted.getRemainingDailyHints(now: day2), 3);
      expect(await restarted.ensureDailyHintsFresh(now: day2), 3);
      expect(restarted.lastHintResetDate, '2027-01-03');
    });
  });
}
