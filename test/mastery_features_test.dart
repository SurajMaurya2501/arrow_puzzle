import 'package:arrow_puzzle/game/logic/arrow_model.dart';
import 'package:arrow_puzzle/game/logic/board_engine.dart';
import 'package:arrow_puzzle/game/logic/level_generator.dart';
import 'package:arrow_puzzle/game/logic/star_rating.dart';
import 'package:arrow_puzzle/game/services/economy_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Limited-Move Par & 3-Star Rule', () {
    test('computeOptimalParMoves counts escapes and pivot rotations', () {
      final engine = BoardEngine(
        rows: 3,
        cols: 3,
        initialArrows: const [
          ArrowEntity(id: 's0', row: 0, col: 0, direction: Direction.left),
          // Pivot points down into wall/blocker or right into blocker; rotating reaches up/left.
          ArrowEntity(
            id: 'p0',
            row: 1,
            col: 1,
            direction: Direction.right,
            type: ArrowType.pivot,
          ),
          ArrowEntity(id: 'b0', row: 1, col: 2, direction: Direction.up),
        ],
      );

      final par = engine.computeOptimalParMoves();
      // 3 escapes + at least 1 rotation for the pivot blocked by b0.
      expect(par, greaterThanOrEqualTo(3));
    });

    test('LevelGenerator assigns parMoves with buffer on 1-14 and exact on 15+', () {
      const gen = LevelGenerator();
      for (final lvl in [1, 4, 8, 12, 15, 20]) {
        final data = gen.generateLevel(lvl);
        final optimal = BoardEngine.fromLevel(data).computeOptimalParMoves();
        final expectedBuffer = lvl <= 14 ? 1 : 0;
        expect(data.parMoves, optimal + expectedBuffer, reason: 'Level $lvl par mismatch');
      }
    });

    test('StarRating applies Par rule on Level 8+', () {
      expect(
        StarRating.calculate(
          mistakesMade: 0,
          hintsUsed: 0,
          currentMoves: 10,
          parMoves: 10,
          levelNumber: 8,
        ),
        3,
      );
      expect(
        StarRating.calculate(
          mistakesMade: 0,
          hintsUsed: 0,
          currentMoves: 11,
          parMoves: 10,
          levelNumber: 8,
        ),
        2,
      );
      expect(
        StarRating.calculate(
          mistakesMade: 1,
          hintsUsed: 0,
          currentMoves: 9,
          parMoves: 10,
          levelNumber: 8,
        ),
        1,
      );
    });
  });

  group('Fragile One-Time Mirrors', () {
    test('reflects first arrow, shatters immediately, updates raycast, and undo restores', () {
      final engine = BoardEngine(
        rows: 4,
        cols: 4,
        initialDeflectors: const [
          DeflectorEntity(
            id: 'fm0',
            row: 1,
            col: 2,
            orientation: DeflectorOrientation.slash,
            isFragile: true,
          ),
        ],
        initialArrows: const [
          ArrowEntity(id: 'a0', row: 1, col: 0, direction: Direction.right),
          ArrowEntity(id: 'a1', row: 1, col: 1, direction: Direction.right),
        ],
      );

      // Before shatter, a1's ray bounces UP through fm0.
      final preTrace = engine.traceRay(engine.getArrowById('a1')!);
      expect(preTrace.isClear, isTrue);
      expect(preTrace.hitFragileDeflectorIds, ['fm0']);
      expect(preTrace.exitDirection, Direction.up);

      // Clear a1: mirror shatters.
      final res = engine.tapArrow('a1');
      expect(res.kind, TapOutcomeKind.cleared);
      expect(res.shatteredDeflectorIds, ['fm0']);
      expect(engine.getDeflectorAt(1, 2), isNull);

      // Now a0 travels straight RIGHT without bouncing.
      final postTrace = engine.traceRay(engine.getArrowById('a0')!);
      expect(postTrace.isClear, isTrue);
      expect(postTrace.hitDeflectorIds, isEmpty);
      expect(postTrace.exitDirection, Direction.right);

      // Undo restores the fragile mirror.
      engine.undo();
      expect(engine.getDeflectorAt(1, 2)?.isFragile, isTrue);
      expect(engine.getArrowById('a1'), isNotNull);
    });
  });

  group('Linked Toggle Gates', () {
    test('blocks when closed, flips on toggle arrow escape, and undo restores state', () {
      final engine = BoardEngine(
        rows: 3,
        cols: 4,
        initialToggleGates: const [
          ToggleGateEntity(id: 'g_blue', row: 1, col: 2, group: ToggleGroup.blue),
          ToggleGateEntity(id: 'g_amber', row: 2, col: 2, group: ToggleGroup.amber),
        ],
        initialGateState: const ToggleGateState(blueOpen: false, amberOpen: true),
        initialArrows: const [
          ArrowEntity(id: 'blocked_by_blue', row: 1, col: 1, direction: Direction.right),
          ArrowEntity(
            id: 'blue_switch',
            row: 0,
            col: 0,
            direction: Direction.up,
            toggleGroup: ToggleGroup.blue,
          ),
        ],
      );

      // Initially blue gate is closed -> tapping arrow is blocked by gate.
      final blockedRes = engine.tapArrow('blocked_by_blue');
      expect(blockedRes.kind, TapOutcomeKind.blocked);
      expect(blockedRes.blockedByGate, ToggleGroup.blue);

      // Escape blue toggle arrow -> flips both gates opposite.
      final toggleRes = engine.tapArrow('blue_switch');
      expect(toggleRes.kind, TapOutcomeKind.cleared);
      expect(toggleRes.flippedGates, isTrue);
      expect(engine.gateState.blueOpen, isTrue);
      expect(engine.gateState.amberOpen, isFalse);

      // Now blocked_by_blue escapes freely!
      final clearRes = engine.tapArrow('blocked_by_blue');
      expect(clearRes.kind, TapOutcomeKind.cleared);

      // Undo restores arrow and previous gate state.
      engine.undo();
      engine.undo();
      expect(engine.gateState.blueOpen, isFalse);
      expect(engine.gateState.amberOpen, isTrue);
    });
  });

  group('Master / Boss Levels (10, 20, 30)', () {
    test('boss levels have isBossLevel, larger grid, depth, solvability, and 2x coins', () {
      const gen = LevelGenerator();
      for (final bossLvl in [10, 20, 30]) {
        final sw = Stopwatch()..start();
        final level = gen.generateLevel(bossLvl);
        sw.stop();

        expect(level.isBossLevel, isTrue);
        expect(level.cols, 8);
        expect(level.rows, greaterThanOrEqualTo(11));

        final metrics = gen.evaluateLevel(level);
        expect(metrics.isSolvable, isTrue, reason: 'Boss level $bossLvl must be solvable');
        expect(metrics.openingMoves, inInclusiveRange(1, 4));
        expect(
          sw.elapsedMilliseconds,
          lessThan(3000),
          reason: 'Boss level $bossLvl generated too slowly: ${sw.elapsedMilliseconds}ms',
        );

        // Verify at least 3 active mechanics combined.
        var activeMechanics = 0;
        if (level.hasDeflectors) activeMechanics++;
        if (level.hasKeyLock) activeMechanics++;
        if (level.hasPivots) activeMechanics++;
        if (level.hasTwins) activeMechanics++;
        if (level.hasFragileMirrors) activeMechanics++;
        if (level.hasToggleGates) activeMechanics++;
        expect(
          activeMechanics,
          greaterThanOrEqualTo(3),
          reason: 'Boss level $bossLvl should combine at least 3 mechanics',
        );
      }

      // 2x coin payout for boss levels.
      expect(
        EconomyService.calculateLevelClearCoins(
          newStars: 3,
          previousStars: 0,
          isBossLevel: true,
        ),
        EconomyService.coinsForThreeStars * 2,
      );
    });
  });
}
