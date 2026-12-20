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

      expect(l1.gridSize, 4);
      expect(l1.arrows.length, inInclusiveRange(5, 6));
      expect(l2.arrows.length, inInclusiveRange(8, 10));
      expect(
        BoardEngine.fromLevel(l2).findEscapableArrows().length,
        lessThanOrEqualTo(4),
      );
      expect(l3.gridSize, 5);
      expect(l3.arrows.length, inInclusiveRange(12, 14));
      expect(l4.gridSize, 5);
      expect(l4.arrows.length, inInclusiveRange(14, 16));
      expect(l5.gridSize, 6);
      expect(l5.hasKeyLock, isTrue);
      expect(l6.gridSize, 6);
      expect(l6.hasKeyLock, isTrue);
      expect(l7.gridSize, 6);
      expect(l7.hasPivots, isTrue);
    });

    test('procedural levels 8-40 are deterministic and 100% solvable', () {
      for (var lvl = 8; lvl <= 40; lvl++) {
        final a = generator.generateLevel(lvl);
        final b = generator.generateLevel(lvl);
        expect(a.gridSize, equals(b.gridSize));
        expect(a.arrows.length, equals(b.arrows.length));
        expect(
          BoardEngine.fromLevel(a).isSolvable(),
          isTrue,
          reason: 'Procedural level $lvl must be solvable',
        );
        expect(
          a.hasKeyLock,
          isTrue,
          reason: 'Level $lvl should contain Key & Lock pair(s)',
        );
        expect(
          a.hasPivots,
          isTrue,
          reason: 'Level $lvl should contain Pivot arrow(s)',
        );
      }
    });
  });
}
