import 'package:arrow_puzzle/game/logic/arrow_model.dart';
import 'package:arrow_puzzle/game/logic/board_engine.dart';
import 'package:arrow_puzzle/game/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SavedBoardState serialization', () {
    test('round-trips arrows, deflectors, stats, and undo history', () {
      const arrows = [
        ArrowEntity(
          id: 'a1',
          row: 0,
          col: 1,
          direction: Direction.right,
          type: ArrowType.key,
          lockId: 1,
        ),
        ArrowEntity(
          id: 'a2',
          row: 2,
          col: 3,
          direction: Direction.up,
          type: ArrowType.locked,
          lockId: 1,
          isUnlocked: true,
          twinGroupId: 'twin_1',
        ),
        ArrowEntity(
          id: 'a3',
          row: 1,
          col: 0,
          direction: Direction.down,
          type: ArrowType.pivot,
        ),
      ];
      const deflectors = [
        DeflectorEntity(
          id: 'd1',
          row: 1,
          col: 1,
          orientation: DeflectorOrientation.slash,
        ),
      ];
      final history = [
        MoveRecord(
          removedArrows: const [
            ArrowEntity(
              id: 'a0',
              row: 0,
              col: 0,
              direction: Direction.left,
            ),
          ],
          unlockedArrowIds: const ['a2'],
        ),
        MoveRecord(
          rotatedBefore: const ArrowEntity(
            id: 'a3',
            row: 1,
            col: 0,
            direction: Direction.right,
            type: ArrowType.pivot,
          ),
          rotatedAfter: const ArrowEntity(
            id: 'a3',
            row: 1,
            col: 0,
            direction: Direction.down,
            type: ArrowType.pivot,
          ),
        ),
      ];

      final state = SavedBoardState(
        levelNumber: 7,
        mode: GameMode.zen,
        rows: 5,
        cols: 4,
        levelTitle: 'Mirror Turn',
        totalArrows: 6,
        arrows: arrows,
        deflectors: deflectors,
        heartsLeft: 2,
        mistakesMade: 1,
        hintsUsed: 2,
        flowCombo: 3,
        maxFlowCombo: 4,
        score: 120,
        undoHistory: history,
      );

      final decoded = SavedBoardState.fromJson(state.toJson());

      expect(decoded.levelNumber, 7);
      expect(decoded.mode, GameMode.zen);
      expect(decoded.rows, 5);
      expect(decoded.cols, 4);
      expect(decoded.levelTitle, 'Mirror Turn');
      expect(decoded.totalArrows, 6);
      expect(decoded.remainingArrows, 3);
      expect(decoded.heartsLeft, 2);
      expect(decoded.mistakesMade, 1);
      expect(decoded.hintsUsed, 2);
      expect(decoded.flowCombo, 3);
      expect(decoded.maxFlowCombo, 4);
      expect(decoded.score, 120);

      expect(decoded.arrows[0].type, ArrowType.key);
      expect(decoded.arrows[0].lockId, 1);
      expect(decoded.arrows[1].isUnlocked, isTrue);
      expect(decoded.arrows[1].twinGroupId, 'twin_1');
      expect(decoded.arrows[2].type, ArrowType.pivot);
      expect(decoded.deflectors.single.orientation, DeflectorOrientation.slash);
      expect(decoded.undoHistory.length, 2);
      expect(decoded.undoHistory.first.isClear, isTrue);
      expect(decoded.undoHistory.first.unlockedArrowIds, ['a2']);
      expect(decoded.undoHistory.last.isRotation, isTrue);

      // Verify restored BoardEngine preserves undo history.
      final engine = BoardEngine(
        rows: decoded.rows,
        cols: decoded.cols,
        initialArrows: decoded.arrows,
        initialDeflectors: decoded.deflectors,
        initialHistory: decoded.undoHistory,
      );
      expect(engine.canUndo, isTrue);
      expect(engine.moveHistoryLength, 2);
      final undone = engine.undo();
      expect(undone?.isRotation, isTrue);
      expect(engine.getArrowById('a3')?.direction, Direction.right);
    });
  });

  group('StorageService mid-level persistence', () {
    test('saves, loads, filters by level/mode, and clears snapshot', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.initialize();

      final snapshot = const SavedBoardState(
        levelNumber: 4,
        mode: GameMode.zen,
        rows: 4,
        cols: 4,
        totalArrows: 5,
        arrows: [
          ArrowEntity(id: 'a1', row: 0, col: 0, direction: Direction.right),
        ],
        heartsLeft: 3,
      );

      await storage.saveBoardState(snapshot);

      expect(storage.loadSavedBoardState()?.levelNumber, 4);
      expect(
        storage.loadSavedBoardStateFor(levelNumber: 4, mode: GameMode.zen),
        isNotNull,
      );
      expect(
        storage.loadSavedBoardStateFor(levelNumber: 5, mode: GameMode.zen),
        isNull,
      );
      expect(
        storage.loadSavedBoardStateFor(levelNumber: 4, mode: GameMode.blitz),
        isNull,
      );

      await storage.clearSavedBoardState();
      expect(storage.loadSavedBoardState(), isNull);
    });

    test('gracefully discards corrupted JSON without throwing', () async {
      SharedPreferences.setMockInitialValues({
        'af_saved_board_state': '{not valid json',
      });
      final storage = StorageService();
      await storage.initialize();

      expect(storage.loadSavedBoardState(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('af_saved_board_state'), isNull);
    });

    test('gracefully discards stale schema version', () async {
      SharedPreferences.setMockInitialValues({
        'af_saved_board_state':
            '{"v":999,"levelNumber":1,"mode":"zen","rows":4,"cols":4,"arrows":[],"heartsLeft":3}',
      });
      final storage = StorageService();
      await storage.initialize();

      expect(storage.loadSavedBoardState(), isNull);
    });
  });
}
