import 'package:arrow_puzzle/game/arrow_flow_game.dart';
import 'package:arrow_puzzle/game/components/arrow_component.dart';
import 'package:arrow_puzzle/game/logic/board_engine.dart';
import 'package:arrow_puzzle/game/logic/daily_puzzle_service.dart';
import 'package:arrow_puzzle/game/services/storage_service.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DailyPuzzleService', () {
    const service = DailyPuzzleService();

    test('dailyNumber counts from launch epoch 2026-12-01', () {
      expect(DailyPuzzleService.dailyNumber(DateTime(2026, 12, 1)), 1);
      expect(DailyPuzzleService.dailyNumber(DateTime(2026, 12, 23)), 23);
      // Dates before launch clamp safely to 1.
      expect(DailyPuzzleService.dailyNumber(DateTime(2026, 11, 30)), 1);
    });

    test('dateKey and parseDateKey round-trip and reject invalid dates', () {
      final date = DateTime(2026, 12, 23);
      final key = DailyPuzzleService.dateKey(date);
      expect(key, '2026-12-23');
      expect(DailyPuzzleService.parseDateKey(key), date);
      expect(DailyPuzzleService.parseDateKey('2026-02-31'), isNull);
      expect(DailyPuzzleService.parseDateKey('bad-key'), isNull);
    });

    test('generates identical deterministic solvable board for same date', () {
      final date = DateTime(2026, 12, 23);
      final a = service.generateDailyPuzzle(date: date);
      final b = service.generateDailyPuzzle(date: date);

      expect(a.rows, b.rows);
      expect(a.cols, b.cols);
      expect(a.arrows.length, b.arrows.length);
      expect(a.deflectors.length, b.deflectors.length);
      for (var i = 0; i < a.arrows.length; i++) {
        expect(a.arrows[i].id, b.arrows[i].id);
        expect(a.arrows[i].row, b.arrows[i].row);
        expect(a.arrows[i].col, b.arrows[i].col);
        expect(a.arrows[i].direction, b.arrows[i].direction);
        expect(a.arrows[i].type, b.arrows[i].type);
      }

      expect(BoardEngine.fromLevel(a).isSolvable(), isTrue);
    });

    test('generated boards are solvable across a full week', () {
      for (var day = 1; day <= 7; day++) {
        final date = DateTime(2026, 12, day);
        final level = service.generateDailyPuzzle(date: date);
        expect(BoardEngine.fromLevel(level).isSolvable(), isTrue);
      }
    });

    test('computeCurrentStreak keeps streak alive if yesterday completed', () {
      final now = DateTime(2026, 12, 23);

      expect(
        DailyPuzzleService.computeCurrentStreak(
          ['2026-12-21', '2026-12-22'],
          now: now,
        ),
        2,
      );
      expect(
        DailyPuzzleService.computeCurrentStreak(
          ['2026-12-21', '2026-12-22', '2026-12-23'],
          now: now,
        ),
        3,
      );
      expect(
        DailyPuzzleService.computeCurrentStreak(
          ['2026-12-20', '2026-12-21'],
          now: now,
        ),
        0,
      );
    });

    test('computeLongestStreak finds longest consecutive run', () {
      final longest = DailyPuzzleService.computeLongestStreak([
        '2026-12-01',
        '2026-12-02',
        '2026-12-03',
        '2026-12-05',
        '2026-12-06',
        '2026-12-06', // duplicate ignored
      ]);
      expect(longest, 3);
    });

    test('formatShareSummary formats singular and plural mistakes', () {
      expect(
        DailyPuzzleService.formatShareSummary(
          dailyNumber: 23,
          stars: 3,
          mistakes: 0,
          maxFlowCombo: 16,
        ),
        'ArrowFlow Daily #23 — 3★ | 0 Mistakes | 16x Flow',
      );
      expect(
        DailyPuzzleService.formatShareSummary(
          dailyNumber: 23,
          stars: 2,
          mistakes: 1,
          maxFlowCombo: 9,
        ),
        'ArrowFlow Daily #23 — 2★ | 1 Mistake | 9x Flow',
      );
    });
  });

  group('StorageService daily & stats persistence', () {
    test('records daily completions, keeps best stars, and tracks stats', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.initialize();

      expect(await storage.recordDailyCompletion('2026-12-22', 2), isTrue);
      expect(await storage.recordDailyCompletion('2026-12-22', 1), isFalse);
      expect(storage.getDailyStars('2026-12-22'), 2);
      expect(await storage.recordDailyCompletion('2026-12-22', 3), isTrue);
      expect(storage.getDailyStars('2026-12-22'), 3);
      expect(storage.totalDailyCompleted, 1);

      await storage.saveLevelStars(1, 3);
      await storage.saveLevelStars(2, 2);
      expect(storage.totalLevelsCleared, 2);
      expect(storage.totalStars, 5);
      expect(storage.perfectBoardsCount, 2); // level 1 (3★) + daily (3★)

      await storage.addArrowsCleared(15);
      await storage.addArrowsCleared(20);
      expect(storage.totalArrowsCleared, 35);

      await storage.recordFlowCombo(8);
      await storage.recordFlowCombo(4);
      expect(storage.longestFlowCombo, 8);
    });

    test('safely handles malformed daily stars JSON', () async {
      SharedPreferences.setMockInitialValues({
        'af_daily_stars': '{not-valid-json',
      });
      final storage = StorageService();
      await storage.initialize();

      expect(storage.dailyStars, isEmpty);
      expect(storage.getDailyStars('2026-12-23'), 0);
    });
  });

  group('Daily puzzle entrance visibility', () {
    testWidgets(
      'all arrows reach scale 1.0 even after a large frame-time spike',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final game = ArrowFlowGame();

        await tester.pumpWidget(
          GameWidget<ArrowFlowGame>(
            game: game,
            overlayBuilderMap: {
              ArrowFlowGame.overlayHome: (_, _) => const SizedBox.shrink(),
              ArrowFlowGame.overlayHud: (_, _) => const SizedBox.shrink(),
              ArrowFlowGame.overlayWin: (_, _) => const SizedBox.shrink(),
              ArrowFlowGame.overlayLose: (_, _) => const SizedBox.shrink(),
            },
          ),
        );
        await tester.pump();
        await tester.pump();

        game.startDailyPuzzle(date: DateTime(2026, 12, 25));
        await tester.pump();

        // Simulate a 600ms frame hitch right as the daily board mounts.
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 20));

        final arrows = game.children.whereType<ArrowComponent>().toList();
        expect(arrows, isNotEmpty);
        for (final arrow in arrows) {
          expect(arrow.scale.x, closeTo(1.0, 0.001));
          expect(arrow.scale.y, closeTo(1.0, 0.001));
        }
      },
    );
  });
}
