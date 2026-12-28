import 'package:arrow_puzzle/game/logic/arrow_model.dart';
import 'package:arrow_puzzle/game/logic/board_engine.dart';
import 'package:arrow_puzzle/game/logic/level_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BoardEngine', () {
    test('clears unobstructed arrows and blocks obstructed arrows', () {
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(id: 'front', row: 1, col: 3, direction: Direction.right),
          ArrowEntity(id: 'back', row: 1, col: 1, direction: Direction.right),
        ],
      );

      expect(engine.isPathClear(engine.getArrowById('front')!), isTrue);
      expect(engine.isPathClear(engine.getArrowById('back')!), isFalse);
      expect(engine.findFirstBlocker(engine.getArrowById('back')!)?.id, 'front');

      final blocked = engine.tapArrow('back');
      expect(blocked.kind, TapOutcomeKind.blocked);
      expect(blocked.blocker?.id, 'front');
      expect(engine.remainingCount, 2);

      final cleared = engine.tapArrow('front');
      expect(cleared.kind, TapOutcomeKind.cleared);
      expect(engine.isPathClear(engine.getArrowById('back')!), isTrue);

      final clearedBack = engine.tapArrow('back');
      expect(clearedBack.kind, TapOutcomeKind.cleared);
      expect(engine.isCleared, isTrue);
    });

    test('key arrow unlocks matching locked arrow and undo re-locks it', () {
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(
            id: 'key0',
            row: 0,
            col: 1,
            direction: Direction.up,
            type: ArrowType.key,
            lockId: 0,
          ),
          ArrowEntity(
            id: 'lock0',
            row: 2,
            col: 1,
            direction: Direction.down,
            type: ArrowType.locked,
            lockId: 0,
          ),
        ],
      );

      // Locked arrow cannot escape before key leaves.
      final earlyTap = engine.tapArrow('lock0');
      expect(earlyTap.kind, TapOutcomeKind.lockedBlocked);
      expect(engine.remainingCount, 2);

      // Key clears and unlocks lock0.
      final keyTap = engine.tapArrow('key0');
      expect(keyTap.kind, TapOutcomeKind.cleared);
      expect(keyTap.unlockedIds, ['lock0']);
      expect(engine.getArrowById('lock0')?.isLocked, isFalse);

      // Undo restores key0 and re-locks lock0.
      final undo = engine.undo();
      expect(undo, isNotNull);
      expect(engine.getArrowById('key0'), isNotNull);
      expect(engine.getArrowById('lock0')?.isLocked, isTrue);
    });

    test('pivot arrow rotates 90 degrees clockwise when blocked and undoes', () {
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(id: 'wall', row: 1, col: 3, direction: Direction.up),
          ArrowEntity(
            id: 'piv',
            row: 1,
            col: 1,
            direction: Direction.right,
            type: ArrowType.pivot,
          ),
        ],
      );

      final rot = engine.tapArrow('piv');
      expect(rot.kind, TapOutcomeKind.rotated);
      expect(rot.updatedArrow?.direction, Direction.down);
      expect(engine.remainingCount, 2);

      // Now facing down with clear ray -> escapes.
      final esc = engine.tapArrow('piv');
      expect(esc.kind, TapOutcomeKind.cleared);

      // Undo escape -> restores pivot facing down.
      engine.undo();
      expect(engine.getArrowById('piv')?.direction, Direction.down);

      // Undo rotation -> restores pivot facing right.
      engine.undo();
      expect(engine.getArrowById('piv')?.direction, Direction.right);
    });

    test('findBestHint prioritizes key arrows and pivot rotations', () {
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(id: 'plain', row: 3, col: 0, direction: Direction.left),
          ArrowEntity(
            id: 'k',
            row: 0,
            col: 2,
            direction: Direction.up,
            type: ArrowType.key,
            lockId: 1,
          ),
          ArrowEntity(
            id: 'l',
            row: 2,
            col: 2,
            direction: Direction.down,
            type: ArrowType.locked,
            lockId: 1,
          ),
        ],
      );

      final hint = engine.findBestHint();
      expect(hint, isNotNull);
      expect(hint!.arrow.id, 'k');
      expect(hint.requiresRotation, isFalse);
    });

    test('deflector mirrors reflect rays in all 4 directions', () {
      // Slash `/` reflections
      expect(DeflectorOrientation.slash.reflect(Direction.right), Direction.up);
      expect(DeflectorOrientation.slash.reflect(Direction.left), Direction.down);
      expect(DeflectorOrientation.slash.reflect(Direction.up), Direction.right);
      expect(DeflectorOrientation.slash.reflect(Direction.down), Direction.left);

      // Backslash `\` reflections
      expect(DeflectorOrientation.backslash.reflect(Direction.right), Direction.down);
      expect(DeflectorOrientation.backslash.reflect(Direction.left), Direction.up);
      expect(DeflectorOrientation.backslash.reflect(Direction.up), Direction.left);
      expect(DeflectorOrientation.backslash.reflect(Direction.down), Direction.right);

      // Arrow bouncing right -> up off `/` exits top edge cleanly
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(id: 'bounce', row: 2, col: 0, direction: Direction.right),
        ],
        initialDeflectors: const [
          DeflectorEntity(
            id: 'm0',
            row: 2,
            col: 2,
            orientation: DeflectorOrientation.slash,
          ),
        ],
      );

      final trace = engine.traceRay(engine.getArrowById('bounce')!);
      expect(trace.isClear, isTrue);
      expect(trace.looped, isFalse);
      expect(trace.exitDirection, Direction.up);
      expect(trace.hitDeflectorIds, ['m0']);
      expect(trace.bounceWaypoints.length, 1);

      final tap = engine.tapArrow('bounce');
      expect(tap.kind, TapOutcomeKind.cleared);
      expect(engine.isCleared, isTrue);
    });

    test('mirror loop guard treats infinite bounce cycle as blocked', () {
      // Four mirrors forming a closed rectangle loop:
      // (1,1) `/`  <---  (1,2) `\`
      //   |                ^
      //   v                |
      // (2,1) `\`  --->  (2,2) `/`
      // Wait: arrow moving right from (1,0) hits (1,1) `\` -> down -> (2,1) `\` -> right -> (2,2) `/` -> up -> (1,2) `\` -> left -> (1,1) `\` -> up
      // Let's use the exact 4-mirror closed cycle:
      // (1,1) `/` (from left -> down, from up -> right)
      // (1,3) `\` (from right -> down, from up -> left)
      // Wait:
      // Enter (1,1) moving down -> hits `\` -> right -> (1,3) hits `\` -> down...
      // Closed CW cycle:
      // top-left  (1,1) `/` : left->down, up->right
      // top-right (1,3) `\` : right->down, up->left
      // bot-right (3,3) `/` : down->left, right->up
      // bot-left  (3,1) `\` : left->up, down->right
      // Check CW: (1,2)->right->(1,3)`\`->down->(3,3)`/`->left->(3,1)`\`->up->(1,1)`/`->right->(1,3)!
      final engine = BoardEngine(
        gridSize: 5,
        initialArrows: const [
          ArrowEntity(id: 'looper', row: 1, col: 2, direction: Direction.right),
        ],
        initialDeflectors: const [
          DeflectorEntity(id: 'tl', row: 1, col: 1, orientation: DeflectorOrientation.slash),
          DeflectorEntity(id: 'tr', row: 1, col: 3, orientation: DeflectorOrientation.backslash),
          DeflectorEntity(id: 'br', row: 3, col: 3, orientation: DeflectorOrientation.slash),
          DeflectorEntity(id: 'bl', row: 3, col: 1, orientation: DeflectorOrientation.backslash),
        ],
      );

      final trace = engine.traceRay(engine.getArrowById('looper')!);
      expect(trace.isClear, isFalse);
      expect(trace.looped, isTrue);

      final res = engine.tapArrow('looper');
      expect(res.kind, TapOutcomeKind.blocked);
      expect(res.looped, isTrue);
      expect(engine.remainingCount, 1);
    });

    test('twin arrows escape together and undo together', () {
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(
            id: 't1',
            row: 0,
            col: 1,
            direction: Direction.up,
            twinGroupId: 'pairA',
          ),
          ArrowEntity(
            id: 't2',
            row: 3,
            col: 2,
            direction: Direction.down,
            twinGroupId: 'pairA',
          ),
        ],
      );

      final tap = engine.tapArrow('t1');
      expect(tap.kind, TapOutcomeKind.cleared);
      expect(tap.clearedArrows.length, 2);
      expect(engine.isCleared, isTrue);

      // Single undo restores both twin arrows.
      engine.undo();
      expect(engine.remainingCount, 2);
      expect(engine.getArrowById('t1'), isNotNull);
      expect(engine.getArrowById('t2'), isNotNull);
    });

    test('twin arrows fail if either path is blocked or hits its twin', () {
      final engineBlocked = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(
            id: 't1',
            row: 0,
            col: 1,
            direction: Direction.up,
            twinGroupId: 'pairB',
          ),
          ArrowEntity(
            id: 't2',
            row: 2,
            col: 2,
            direction: Direction.right,
            twinGroupId: 'pairB',
          ),
          ArrowEntity(id: 'blocker', row: 2, col: 3, direction: Direction.up),
        ],
      );

      final resBlocked = engineBlocked.tapArrow('t1');
      expect(resBlocked.kind, TapOutcomeKind.blocked);
      expect(resBlocked.failedArrow?.id, 't2');
      expect(resBlocked.failedTwinGroupId, 'pairB');
      expect(resBlocked.blocker?.id, 'blocker');
      expect(engineBlocked.remainingCount, 3);

      // Twins facing each other must also be blocked.
      final engineFacing = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(
            id: 'f1',
            row: 1,
            col: 0,
            direction: Direction.right,
            twinGroupId: 'pairC',
          ),
          ArrowEntity(
            id: 'f2',
            row: 1,
            col: 3,
            direction: Direction.left,
            twinGroupId: 'pairC',
          ),
        ],
      );

      final resFacing = engineFacing.tapArrow('f1');
      expect(resFacing.kind, TapOutcomeKind.blocked);
      expect(engineFacing.remainingCount, 2);
    });

    test('deadlock detection returns true when no moves exist', () {
      final engine = BoardEngine(
        gridSize: 4,
        initialArrows: const [
          ArrowEntity(id: 'a', row: 1, col: 0, direction: Direction.right),
          ArrowEntity(id: 'b', row: 1, col: 3, direction: Direction.left),
        ],
      );

      expect(engine.findEscapableMoves(), isEmpty);
      expect(engine.isDeadlocked(), isTrue);
    });
  });

  group('LevelGenerator', () {
    const generator = LevelGenerator();

    test('all handcrafted intro levels (1-7) match curve and are solvable', () {
      for (var lvl = 1; lvl <= LevelGenerator.handcraftedCount; lvl++) {
        final data = generator.generateLevel(lvl);
        expect(data.isHandcrafted, isTrue);
        final engine = BoardEngine.fromLevel(data);
        expect(
          engine.isSolvable(),
          isTrue,
          reason: 'Handcrafted level $lvl must be solvable',
        );
      }

      final l1 = generator.generateLevel(1);
      final l2 = generator.generateLevel(2);
      final l3 = generator.generateLevel(3);
      final l4 = generator.generateLevel(4);
      final l5 = generator.generateLevel(5);
      final l6 = generator.generateLevel(6);
      final l7 = generator.generateLevel(7);

      // Level 1: Standard arrows only (4x4).
      expect(l1.gridSize, 4);
      expect(l1.arrows.length, inInclusiveRange(5, 6));
      expect(l1.hasKeyLock, isFalse);
      expect(l1.hasPivots, isFalse);
      expect(l1.hasDeflectors, isFalse);
      expect(l1.hasTwins, isFalse);

      // Level 2: Key & Lock ONLY (5x5, 1 pair).
      expect(l2.gridSize, 5);
      expect(l2.hasKeyLock, isTrue);
      expect(l2.hasPivots, isFalse);
      expect(l2.hasDeflectors, isFalse);
      expect(l2.hasTwins, isFalse);
      expect(l2.arrows.where((a) => a.type == ArrowType.key).length, 1);
      expect(l2.arrows.where((a) => a.type == ArrowType.locked).length, 1);

      // Level 3: Pivot arrows ONLY (5x5, 1-2 pivots).
      expect(l3.gridSize, 5);
      expect(l3.hasKeyLock, isFalse);
      expect(l3.hasPivots, isTrue);
      expect(l3.hasDeflectors, isFalse);
      expect(l3.hasTwins, isFalse);
      expect(
        l3.arrows.where((a) => a.type == ArrowType.pivot).length,
        inInclusiveRange(1, 2),
      );

      // Level 4: Deflector Mirror ONLY (5x5, 1 mirror with clean bounce exit).
      expect(l4.gridSize, 5);
      expect(l4.hasKeyLock, isFalse);
      expect(l4.hasPivots, isFalse);
      expect(l4.hasDeflectors, isTrue);
      expect(l4.hasTwins, isFalse);
      expect(l4.deflectors.length, 1);
      final l4Engine = BoardEngine.fromLevel(l4);
      final l4BounceExits = l4Engine.activeArrows.where((a) {
        final trace = l4Engine.traceRay(a);
        return trace.isClear && trace.bounceWaypoints.isNotEmpty;
      });
      expect(l4BounceExits, isNotEmpty);

      // Level 5: Twin Arrows ONLY (5x5, 1 pair).
      expect(l5.gridSize, 5);
      expect(l5.hasKeyLock, isFalse);
      expect(l5.hasPivots, isFalse);
      expect(l5.hasDeflectors, isFalse);
      expect(l5.hasTwins, isTrue);
      expect(l5.arrows.where((a) => a.isTwin).length, 2);

      // Level 6: Two-mechanic combo — Key/Lock + Pivot (6x6).
      expect(l6.gridSize, 6);
      expect(l6.hasKeyLock, isTrue);
      expect(l6.hasPivots, isTrue);
      expect(l6.hasDeflectors, isFalse);
      expect(l6.hasTwins, isFalse);

      // Level 7: Two-mechanic combo — Deflector + Twin (6x6).
      expect(l7.gridSize, 6);
      expect(l7.hasKeyLock, isFalse);
      expect(l7.hasPivots, isFalse);
      expect(l7.hasDeflectors, isTrue);
      expect(l7.hasTwins, isTrue);

      // Intro levels 1-5 relax bottleneck rule (1-4 opening moves allowed) and are solvable.
      for (var lvl = 1; lvl <= 5; lvl++) {
        final metrics = generator.evaluateLevel(generator.generateLevel(lvl));
        expect(metrics.isSolvable, isTrue);
        expect(
          metrics.openingMoves,
          inInclusiveRange(1, 4),
          reason: 'Onboarding level $lvl should have 1-4 starting moves',
        );
      }

      // Levels 6-7 enforce strict opening bottlenecks and depth >= 3.
      for (var lvl = 6; lvl <= 7; lvl++) {
        final data = generator.generateLevel(lvl);
        final metrics = generator.evaluateLevel(data);
        expect(metrics.isSolvable, isTrue);
        expect(
          metrics.openingMoves,
          inInclusiveRange(1, 2),
          reason: 'Level $lvl should start with 1-2 escapable moves',
        );
        expect(
          metrics.dependencyDepth,
          greaterThanOrEqualTo(3),
          reason: 'Level $lvl should have dependency depth >= 3',
        );
      }
    });

    test('procedural levels 8-40 enforce quality rules and solvability', () {
      for (var lvl = 8; lvl <= 40; lvl++) {
        final a = generator.generateLevel(lvl);
        final b = generator.generateLevel(lvl);
        expect(a.rows, equals(b.rows));
        expect(a.cols, equals(b.cols));
        expect(a.arrows.length, equals(b.arrows.length));
        final metrics = generator.evaluateLevel(a);
        expect(
          metrics.isSolvable,
          isTrue,
          reason: 'Procedural level $lvl must be solvable',
        );
        expect(
          a.hasKeyLock,
          isTrue,
          reason: 'Level $lvl should contain Key & Lock pair(s)',
        );
        expect(
          a.hasDeflectors,
          isTrue,
          reason: 'Level $lvl should contain Deflector mirror(s)',
        );
        expect(
          a.hasTwins,
          isTrue,
          reason: 'Level $lvl should contain Twin arrow pair(s)',
        );
        expect(
          metrics.dependencyDepth,
          greaterThanOrEqualTo(generator.minDependencyDepthForLevel(lvl)),
          reason: 'Level $lvl must meet minimum dependency depth',
        );
        expect(
          metrics.totalTrapCount,
          greaterThanOrEqualTo(2),
          reason: 'Level $lvl must include at least 2 decoy traps',
        );
        if (lvl <= 21) {
          expect(
            metrics.openingMoves,
            inInclusiveRange(1, 2),
            reason: 'Level $lvl should strictly open with 1-2 moves',
          );
        } else {
          expect(
            metrics.openingMoves,
            greaterThanOrEqualTo(1),
            reason: 'Level $lvl must have at least 1 opening move',
          );
        }
        if (lvl >= 10) {
          expect(a.rows, greaterThan(a.cols),
              reason: 'Level $lvl should use a taller vertical board');
        }
      }
    });
    test('high levels (50, 100, 200, 500) generate fast and stay solvable', () {
      for (final lvl in [50, 100, 200, 500]) {
        final sw = Stopwatch()..start();
        final data = generator.generateLevel(lvl);
        sw.stop();

        final metrics = generator.evaluateLevel(data);
        expect(
          metrics.isSolvable,
          isTrue,
          reason: 'High level $lvl must be solvable',
        );
        expect(
          metrics.openingMoves,
          greaterThanOrEqualTo(1),
          reason: 'High level $lvl must have at least 1 opening move',
        );
        expect(
          sw.elapsedMilliseconds,
          lessThan(2000),
          reason: 'High level $lvl should generate quickly without stalling UI '
              '(took ${sw.elapsedMilliseconds}ms)',
        );
      }
    });
  });
}
