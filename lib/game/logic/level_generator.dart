import 'dart:math';

import 'arrow_model.dart';
import 'board_engine.dart';

/// Deterministic reverse-placement level generator for ArrowFlow.
///
/// Includes 7 handcrafted intro levels ramping up quickly through Key & Lock
/// (Level 5) and Pivot (Level 7) twists, with every level verified solvable.
class LevelGenerator {
  const LevelGenerator();

  static const int handcraftedCount = 7;

  LevelData generateLevel(int levelNumber) {
    final safeLevel = max(1, levelNumber);
    switch (safeLevel) {
      case 1:
        return _handcraftedLevel1();
      case 2:
        return _handcraftedLevel2();
      case 3:
        return _handcraftedLevel3();
      case 4:
        return _handcraftedLevel4();
      case 5:
        return _handcraftedLevel5();
      case 6:
        return _handcraftedLevel6();
      case 7:
        return _handcraftedLevel7();
      default:
        return _generateProceduralLevel(safeLevel);
    }
  }

  int gridSizeForLevel(int levelNumber) {
    if (levelNumber <= 2) return 4;
    if (levelNumber <= 4) return 5;
    if (levelNumber <= 9) return 6;
    if (levelNumber <= 15) return 7;
    if (levelNumber <= 23) return 8;
    return 9;
  }

  // ---------------------------------------------------------------------------
  // Handcrafted Intro Levels (1–7)
  // ---------------------------------------------------------------------------

  LevelData _handcraftedLevel1() {
    // 4x4, 6 arrows, simple 1–2 step clear order.
    const arrows = [
      ArrowEntity(id: 'a0', row: 0, col: 1, direction: Direction.up),
      ArrowEntity(id: 'a1', row: 1, col: 1, direction: Direction.up),
      ArrowEntity(id: 'a2', row: 1, col: 2, direction: Direction.right),
      ArrowEntity(id: 'a3', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'a4', row: 2, col: 2, direction: Direction.down),
      ArrowEntity(id: 'a5', row: 3, col: 2, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 1,
      gridSize: 4,
      arrows: arrows,
      isHandcrafted: true,
      title: 'First Flow',
    );
  }

  LevelData _handcraftedLevel2() {
    // 4x4, 10 arrows, 3 cross-axis blocking chains (depth 2–3).
    const arrows = [
      ArrowEntity(id: 'b0', row: 0, col: 2, direction: Direction.up),
      ArrowEntity(id: 'b1', row: 0, col: 1, direction: Direction.right),
      ArrowEntity(id: 'b2', row: 1, col: 1, direction: Direction.up),
      ArrowEntity(id: 'b3', row: 2, col: 1, direction: Direction.up),
      ArrowEntity(id: 'b4', row: 1, col: 3, direction: Direction.right),
      ArrowEntity(id: 'b5', row: 1, col: 2, direction: Direction.right),
      ArrowEntity(id: 'b6', row: 2, col: 2, direction: Direction.up),
      ArrowEntity(id: 'b7', row: 3, col: 1, direction: Direction.left),
      ArrowEntity(id: 'b8', row: 3, col: 2, direction: Direction.left),
      ArrowEntity(id: 'b9', row: 3, col: 3, direction: Direction.left),
    ];
    return const LevelData(
      levelNumber: 2,
      gridSize: 4,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Chain Reaction',
    );
  }

  LevelData _handcraftedLevel3() {
    // 5x5, 13 arrows, tighter layout where edge blockers protect the core.
    const arrows = [
      ArrowEntity(id: 'c0', row: 0, col: 2, direction: Direction.up),
      ArrowEntity(id: 'c1', row: 2, col: 4, direction: Direction.right),
      ArrowEntity(id: 'c2', row: 4, col: 2, direction: Direction.down),
      ArrowEntity(id: 'c3', row: 2, col: 0, direction: Direction.left),
      ArrowEntity(id: 'c4', row: 1, col: 2, direction: Direction.up),
      ArrowEntity(id: 'c5', row: 0, col: 1, direction: Direction.right),
      ArrowEntity(id: 'c6', row: 2, col: 3, direction: Direction.right),
      ArrowEntity(id: 'c7', row: 1, col: 4, direction: Direction.down),
      ArrowEntity(id: 'c8', row: 3, col: 2, direction: Direction.down),
      ArrowEntity(id: 'c9', row: 4, col: 3, direction: Direction.left),
      ArrowEntity(id: 'c10', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'c11', row: 3, col: 0, direction: Direction.up),
      ArrowEntity(id: 'c12', row: 2, col: 2, direction: Direction.up),
    ];
    return const LevelData(
      levelNumber: 3,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Edge Guard',
    );
  }

  LevelData _handcraftedLevel4() {
    // 5x5, 16 arrows, crisscrossing spiral paths with decoy lanes.
    const arrows = [
      ArrowEntity(id: 'd0', row: 2, col: 2, direction: Direction.right),
      ArrowEntity(id: 'd1', row: 2, col: 3, direction: Direction.up),
      ArrowEntity(id: 'd2', row: 1, col: 3, direction: Direction.left),
      ArrowEntity(id: 'd3', row: 1, col: 2, direction: Direction.left),
      ArrowEntity(id: 'd4', row: 1, col: 1, direction: Direction.down),
      ArrowEntity(id: 'd5', row: 2, col: 1, direction: Direction.down),
      ArrowEntity(id: 'd6', row: 3, col: 1, direction: Direction.right),
      ArrowEntity(id: 'd7', row: 3, col: 2, direction: Direction.right),
      ArrowEntity(id: 'd8', row: 3, col: 3, direction: Direction.right),
      ArrowEntity(id: 'd9', row: 3, col: 4, direction: Direction.up),
      ArrowEntity(id: 'd10', row: 0, col: 3, direction: Direction.up),
      ArrowEntity(id: 'd11', row: 0, col: 2, direction: Direction.right),
      ArrowEntity(id: 'd12', row: 1, col: 0, direction: Direction.left),
      ArrowEntity(id: 'd13', row: 4, col: 1, direction: Direction.down),
      ArrowEntity(id: 'd14', row: 4, col: 2, direction: Direction.left),
      ArrowEntity(id: 'd15', row: 0, col: 4, direction: Direction.up),
    ];
    return const LevelData(
      levelNumber: 4,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Crossfire',
    );
  }

  LevelData _handcraftedLevel5() {
    // 6x6, 18 arrows, introduces 1 Key & 1 Locked pair behind blockers.
    const arrows = [
      // Core cascade sealed behind Locked arrow
      ArrowEntity(id: 'e0', row: 2, col: 2, direction: Direction.down),
      ArrowEntity(id: 'e1', row: 3, col: 2, direction: Direction.down),
      ArrowEntity(
        id: 'e2',
        row: 4,
        col: 2,
        direction: Direction.down,
        type: ArrowType.locked,
        lockId: 0,
      ),
      ArrowEntity(id: 'e3', row: 5, col: 2, direction: Direction.right),
      ArrowEntity(id: 'e4', row: 5, col: 4, direction: Direction.down),
      // Key arrow behind edge blocker
      ArrowEntity(
        id: 'e5',
        row: 1,
        col: 1,
        direction: Direction.left,
        type: ArrowType.key,
        lockId: 0,
      ),
      ArrowEntity(id: 'e6', row: 1, col: 0, direction: Direction.up),
      // Supporting interlocking lanes
      ArrowEntity(id: 'e7', row: 0, col: 3, direction: Direction.up),
      ArrowEntity(id: 'e8', row: 1, col: 3, direction: Direction.up),
      ArrowEntity(id: 'e9', row: 2, col: 3, direction: Direction.up),
      ArrowEntity(id: 'e10', row: 0, col: 2, direction: Direction.right),
      ArrowEntity(id: 'e11', row: 2, col: 4, direction: Direction.right),
      ArrowEntity(id: 'e12', row: 2, col: 5, direction: Direction.up),
      ArrowEntity(id: 'e13', row: 3, col: 4, direction: Direction.right),
      ArrowEntity(id: 'e14', row: 3, col: 5, direction: Direction.right),
      ArrowEntity(id: 'e15', row: 4, col: 0, direction: Direction.left),
      ArrowEntity(id: 'e16', row: 4, col: 1, direction: Direction.left),
      ArrowEntity(id: 'e17', row: 3, col: 1, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 5,
      gridSize: 6,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Key & Lock',
    );
  }

  LevelData _handcraftedLevel6() {
    // 6x6, 22 arrows, denser layout with 2 blocking chains + 1 Key/Lock pair.
    const arrows = [
      // Vertical chain blocked by Locked gate
      ArrowEntity(id: 'f0', row: 1, col: 3, direction: Direction.down),
      ArrowEntity(id: 'f1', row: 2, col: 3, direction: Direction.down),
      ArrowEntity(
        id: 'f2',
        row: 3,
        col: 3,
        direction: Direction.down,
        type: ArrowType.locked,
        lockId: 0,
      ),
      ArrowEntity(id: 'f3', row: 4, col: 3, direction: Direction.down),
      ArrowEntity(id: 'f4', row: 5, col: 3, direction: Direction.left),
      ArrowEntity(id: 'f5', row: 5, col: 2, direction: Direction.left),
      ArrowEntity(id: 'f6', row: 5, col: 1, direction: Direction.left),
      // Key lane tucked behind two blockers
      ArrowEntity(
        id: 'f7',
        row: 1,
        col: 2,
        direction: Direction.left,
        type: ArrowType.key,
        lockId: 0,
      ),
      ArrowEntity(id: 'f8', row: 1, col: 1, direction: Direction.up),
      ArrowEntity(id: 'f9', row: 0, col: 1, direction: Direction.up),
      // Right-side serpentine chain
      ArrowEntity(id: 'f10', row: 2, col: 4, direction: Direction.right),
      ArrowEntity(id: 'f11', row: 2, col: 5, direction: Direction.up),
      ArrowEntity(id: 'f12', row: 1, col: 5, direction: Direction.up),
      ArrowEntity(id: 'f13', row: 0, col: 5, direction: Direction.right),
      ArrowEntity(id: 'f14', row: 3, col: 4, direction: Direction.right),
      ArrowEntity(id: 'f15', row: 3, col: 5, direction: Direction.down),
      ArrowEntity(id: 'f16', row: 4, col: 5, direction: Direction.down),
      ArrowEntity(id: 'f17', row: 5, col: 5, direction: Direction.right),
      // Left-side decoy blockers
      ArrowEntity(id: 'f18', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'f19', row: 2, col: 0, direction: Direction.down),
      ArrowEntity(id: 'f20', row: 3, col: 0, direction: Direction.down),
      ArrowEntity(id: 'f21', row: 4, col: 0, direction: Direction.left),
    ];
    return const LevelData(
      levelNumber: 6,
      gridSize: 6,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Double Seal',
    );
  }

  LevelData _handcraftedLevel7() {
    // 6x6, 18 arrows, introduces Pivot arrows alongside standard/blocked lanes.
    const arrows = [
      // Top & left edge guards
      ArrowEntity(id: 'g0', row: 0, col: 2, direction: Direction.up),
      ArrowEntity(id: 'g1', row: 0, col: 4, direction: Direction.up),
      ArrowEntity(id: 'g2', row: 2, col: 0, direction: Direction.left),
      ArrowEntity(id: 'g3', row: 4, col: 5, direction: Direction.right),
      ArrowEntity(id: 'g4', row: 5, col: 2, direction: Direction.down),
      // Pivot arrows initially rotated away from their open lanes
      ArrowEntity(
        id: 'g5',
        row: 1,
        col: 2,
        direction: Direction.right, // rotate 270° (or 3 taps) -> up
        type: ArrowType.pivot,
      ),
      ArrowEntity(
        id: 'g6',
        row: 2,
        col: 3,
        direction: Direction.down, // rotate -> right/up once lane opens
        type: ArrowType.pivot,
      ),
      ArrowEntity(
        id: 'g7',
        row: 3,
        col: 1,
        direction: Direction.right, // rotate 180° -> left once free
        type: ArrowType.pivot,
      ),
      // Supporting standard blockers
      ArrowEntity(id: 'g8', row: 1, col: 4, direction: Direction.up),
      ArrowEntity(id: 'g9', row: 2, col: 4, direction: Direction.up),
      ArrowEntity(id: 'g10', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'g11', row: 3, col: 2, direction: Direction.down),
      ArrowEntity(id: 'g12', row: 4, col: 2, direction: Direction.down),
      ArrowEntity(id: 'g13', row: 4, col: 3, direction: Direction.right),
      ArrowEntity(id: 'g14', row: 4, col: 4, direction: Direction.right),
      ArrowEntity(id: 'g15', row: 3, col: 4, direction: Direction.down),
      ArrowEntity(id: 'g16', row: 5, col: 4, direction: Direction.down),
      ArrowEntity(id: 'g17', row: 1, col: 0, direction: Direction.left),
    ];
    return const LevelData(
      levelNumber: 7,
      gridSize: 6,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Pivot Twist',
    );
  }

  // ---------------------------------------------------------------------------
  // Procedural Reverse-Placement Generator (Level 8+)
  // ---------------------------------------------------------------------------

  LevelData _generateProceduralLevel(int levelNumber) {
    final size = gridSizeForLevel(levelNumber);
    final totalCells = size * size;
    final density = (0.54 + min(0.20, (levelNumber - 7) * 0.012))
        .clamp(0.54, 0.74);
    final targetCount = max(14, (totalCells * density).round());

    final keyLockPairs = _keyLockPairCount(levelNumber);
    final pivotCount = _pivotCount(levelNumber);

    for (var attempt = 0; attempt < 24; attempt++) {
      final rng = Random(levelNumber * 7919 + attempt * 104729 + 17);
      final candidate = _buildReversePlacedLevel(
        levelNumber: levelNumber,
        size: size,
        targetCount: targetCount,
        keyLockPairs: keyLockPairs,
        pivotCount: pivotCount,
        rng: rng,
      );

      if (candidate != null) {
        final verifier = BoardEngine.fromLevel(candidate);
        if (verifier.isSolvable()) {
          return candidate;
        }
      }
    }

    final fallbackRng = Random(levelNumber * 31337);
    return _buildReversePlacedLevel(
      levelNumber: levelNumber,
      size: size,
      targetCount: max(12, (totalCells * 0.48).round()),
      keyLockPairs: 0,
      pivotCount: 0,
      rng: fallbackRng,
    )!;
  }

  int _keyLockPairCount(int levelNumber) {
    if (levelNumber < 5) return 0;
    if (levelNumber < 14) return 1;
    if (levelNumber < 22) return 2;
    return 3;
  }

  int _pivotCount(int levelNumber) {
    if (levelNumber < 7) return 0;
    if (levelNumber < 15) return 2;
    if (levelNumber < 24) return 3;
    return 4;
  }

  LevelData? _buildReversePlacedLevel({
    required int levelNumber,
    required int size,
    required int targetCount,
    required int keyLockPairs,
    required int pivotCount,
    required Random rng,
  }) {
    final occupied = List.generate(size, (_) => List<bool>.filled(size, false));
    final placed = <ArrowEntity>[];
    final maxTries = size * size * 18;

    final firstRow = (size ~/ 2) + (rng.nextInt(3) - 1).clamp(-1, 1);
    final firstCol = (size ~/ 2) + (rng.nextInt(3) - 1).clamp(-1, 1);
    final r0 = firstRow.clamp(0, size - 1);
    final c0 = firstCol.clamp(0, size - 1);
    final d0 = Direction.values[rng.nextInt(Direction.values.length)];
    occupied[r0][c0] = true;
    placed.add(ArrowEntity(id: 'l${levelNumber}_0', row: r0, col: c0, direction: d0));

    var consecutiveMisses = 0;
    while (placed.length < targetCount && consecutiveMisses < maxTries) {
      final cell = _pickCandidateCell(size, occupied, placed, rng);
      if (cell == null) break;

      final validDirs = <Direction>[];
      for (final dir in Direction.values) {
        if (_isRayEmpty(cell.row, cell.col, dir, size, occupied)) {
          validDirs.add(dir);
        }
      }

      if (validDirs.isEmpty) {
        consecutiveMisses++;
        continue;
      }

      final dir = _chooseDirection(validDirs, placed, rng);
      occupied[cell.row][cell.col] = true;
      placed.add(
        ArrowEntity(
          id: 'l${levelNumber}_${placed.length}',
          row: cell.row,
          col: cell.col,
          direction: dir,
        ),
      );
      consecutiveMisses = 0;
    }

    if (placed.length < max(6, targetCount ~/ 2)) {
      return null;
    }

    final arrows = List<ArrowEntity>.from(placed);
    final assignedIndices = <int>{};

    if (keyLockPairs > 0 && arrows.length >= 6) {
      final actualPairs = min(keyLockPairs, arrows.length ~/ 5);
      for (var lockId = 0; lockId < actualPairs; lockId++) {
        final lockCandidates = <int>[];
        final keyCandidates = <int>[];
        final split = arrows.length ~/ 2;

        for (var i = 0; i < split; i++) {
          if (!assignedIndices.contains(i)) lockCandidates.add(i);
        }
        for (var i = split; i < arrows.length; i++) {
          if (!assignedIndices.contains(i)) keyCandidates.add(i);
        }
        if (lockCandidates.isEmpty || keyCandidates.isEmpty) break;

        final lockIdx = lockCandidates[rng.nextInt(lockCandidates.length)];
        final keyIdx = keyCandidates[rng.nextInt(keyCandidates.length)];

        final backupLock = arrows[lockIdx];
        final backupKey = arrows[keyIdx];
        arrows[lockIdx] = backupLock.copyWith(
          type: ArrowType.locked,
          lockId: lockId,
          isUnlocked: false,
        );
        arrows[keyIdx] = backupKey.copyWith(
          type: ArrowType.key,
          lockId: lockId,
        );

        final check = BoardEngine(gridSize: size, initialArrows: arrows);
        if (check.isSolvable(includePivots: false)) {
          assignedIndices
            ..add(lockIdx)
            ..add(keyIdx);
        } else {
          arrows[lockIdx] = backupLock;
          arrows[keyIdx] = backupKey;
        }
      }
    }

    if (pivotCount > 0 && arrows.length >= 8) {
      final candidates = <int>[];
      for (var i = 0; i < arrows.length; i++) {
        if (!assignedIndices.contains(i)) candidates.add(i);
      }
      candidates.shuffle(rng);

      var added = 0;
      for (final idx in candidates) {
        if (added >= pivotCount) break;
        final original = arrows[idx];
        final turns = 1 + rng.nextInt(3);
        var rotatedDir = original.direction;
        for (var t = 0; t < turns; t++) {
          rotatedDir = rotatedDir.rotatedClockwise;
        }
        arrows[idx] = original.copyWith(
          type: ArrowType.pivot,
          direction: rotatedDir,
        );
        assignedIndices.add(idx);
        added++;
      }
    }

    return LevelData(
      levelNumber: levelNumber,
      gridSize: size,
      arrows: arrows,
      isHandcrafted: false,
    );
  }

  GridCell? _pickCandidateCell(
    int size,
    List<List<bool>> occupied,
    List<ArrowEntity> placed,
    Random rng,
  ) {
    final blockerCells = <GridCell>[];
    final emptyCells = <GridCell>[];

    final inExistingRay = <GridCell>{};
    for (final a in placed) {
      var r = a.row + a.direction.dRow;
      var c = a.col + a.direction.dCol;
      while (r >= 0 && r < size && c >= 0 && c < size) {
        if (!occupied[r][c]) {
          inExistingRay.add(GridCell(r, c));
        }
        r += a.direction.dRow;
        c += a.direction.dCol;
      }
    }

    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (occupied[r][c]) continue;
        final cell = GridCell(r, c);
        if (!_hasAnyEmptyRay(r, c, size, occupied)) continue;
        emptyCells.add(cell);
        if (inExistingRay.contains(cell)) {
          blockerCells.add(cell);
        }
      }
    }

    if (emptyCells.isEmpty) return null;

    if (blockerCells.isNotEmpty && rng.nextDouble() < 0.74) {
      return blockerCells[rng.nextInt(blockerCells.length)];
    }
    return emptyCells[rng.nextInt(emptyCells.length)];
  }

  Direction _chooseDirection(
    List<Direction> validDirs,
    List<ArrowEntity> placed,
    Random rng,
  ) {
    if (validDirs.length == 1) return validDirs.first;

    if (placed.isNotEmpty && rng.nextDouble() < 0.65) {
      final lastDir = placed.last.direction;
      final varied = validDirs.where((d) => d != lastDir).toList();
      if (varied.isNotEmpty) {
        return varied[rng.nextInt(varied.length)];
      }
    }
    return validDirs[rng.nextInt(validDirs.length)];
  }

  bool _hasAnyEmptyRay(
    int row,
    int col,
    int size,
    List<List<bool>> occupied,
  ) {
    for (final dir in Direction.values) {
      if (_isRayEmpty(row, col, dir, size, occupied)) return true;
    }
    return false;
  }

  bool _isRayEmpty(
    int row,
    int col,
    Direction dir,
    int size,
    List<List<bool>> occupied,
  ) {
    var r = row + dir.dRow;
    var c = col + dir.dCol;
    while (r >= 0 && r < size && c >= 0 && c < size) {
      if (occupied[r][c]) return false;
      r += dir.dRow;
      c += dir.dCol;
    }
    return true;
  }
}
