import 'package:arrow_puzzle/game/logic/star_rating.dart';
import 'package:arrow_puzzle/game/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('StarRating.calculate', () {
    test('awards 3 stars for zero mistakes and zero hints', () {
      expect(StarRating.calculate(mistakesMade: 0, hintsUsed: 0), 3);
    });

    test('awards 2 stars for exactly one mistake or one hint', () {
      expect(StarRating.calculate(mistakesMade: 1, hintsUsed: 0), 2);
      expect(StarRating.calculate(mistakesMade: 0, hintsUsed: 1), 2);
    });

    test('awards 1 star for two or more mistakes/hints combined', () {
      expect(StarRating.calculate(mistakesMade: 1, hintsUsed: 1), 1);
      expect(StarRating.calculate(mistakesMade: 2, hintsUsed: 0), 1);
      expect(StarRating.calculate(mistakesMade: 0, hintsUsed: 2), 1);
      expect(StarRating.calculate(mistakesMade: 3, hintsUsed: 4), 1);
    });

    test('clamps negative inputs safely to zero', () {
      expect(StarRating.calculate(mistakesMade: -1, hintsUsed: -2), 3);
    });
  });

  group('StarRating.breakdownMessage', () {
    test('returns expected crisp copy per star count', () {
      expect(StarRating.breakdownMessage(3), 'Flawless Clear!');
      expect(
        StarRating.breakdownMessage(2),
        'Almost perfect — 1 mistake or hint',
      );
      expect(StarRating.breakdownMessage(1), 'Cleared — replay for 3★');
    });
  });

  group('StorageService star persistence', () {
    test('persists strictly better stars and never downgrades', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.initialize();

      expect(storage.getLevelStars(1), 0);
      expect(storage.getTotalStars(), 0);
      expect(storage.getPerfectLevelsCount(), 0);

      // First clear: 2 stars
      expect(await storage.saveLevelStars(1, 2), isTrue);
      expect(storage.getLevelStars(1), 2);
      expect(storage.getTotalStars(), 2);
      expect(storage.getPerfectLevelsCount(), 0);

      // Worse replay: 1 star -> ignored
      expect(await storage.saveLevelStars(1, 1), isFalse);
      expect(storage.getLevelStars(1), 2);

      // Same replay: 2 stars -> not a new best
      expect(await storage.saveLevelStars(1, 2), isFalse);
      expect(storage.getLevelStars(1), 2);

      // Better replay: 3 stars -> updated
      expect(await storage.saveLevelStars(1, 3), isTrue);
      expect(storage.getLevelStars(1), 3);
      expect(storage.getPerfectLevelsCount(), 1);

      // Worse replay after 3 stars: never downgraded
      expect(await storage.saveLevelStars(1, 1), isFalse);
      expect(storage.getLevelStars(1), 3);

      // Second level cleared with 2 stars
      expect(await storage.saveLevelStars(2, 2), isTrue);
      expect(storage.getTotalStars(), 5);
      expect(storage.getPerfectLevelsCount(), 1);
    });
  });
}
