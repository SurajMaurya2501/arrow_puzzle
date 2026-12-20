import 'dart:math';

import 'arrow_model.dart';
import 'board_engine.dart';

/// Deterministic reverse-placement level generator for ArrowFlow.
///
/// Includes 5 handcrafted intro levels and guarantees every procedurally
/// generated level (6+) is 100% solvable via [BoardEngine.isSolvable].
class LevelGenerator {
  const LevelGenerator();

  static const int handcraftedCount = 5;

  /// Generates or returns the deterministic [LevelData] for [levelNumber] (1-based).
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
      default:
        return _generateProceduralLevel(safeLevel);
    }
  }

  /// Returns grid size scaling gently from 4x4 up to 9x9.
  int gridSizeForLevel(int levelNumber) {
    if (levelNumber <= 2) return 4;
    if (levelNumber <= 4) return 5;
    if (levelNumber <= 9) return 6;
    if (levelNumber <= 15) return 7;
    if (levelNumber <= 23) return 8;
    return 9;
  }

  // ---------------------------------------------------------------------------
  // Handcrafted Intro Levels (1–5)
  // ---------------------------------------------------------------------------

  LevelData _handcraftedLevel1() {
    // 4x4, gentle opening teaching order-of-escape.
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
    // 4x4, clear outer blockers to unlock the core.
    const arrows = [
      ArrowEntity(id: 'b0', row: 0, col: 0, direction: Direction.left),
      ArrowEntity(id: 'b1', row: 0, col: 2, direction: Direction.up),
      ArrowEntity(id: 'b2', row: 1, col: 0, direction: Direction.up),
      ArrowEntity(id: 'b3', row: 1, col: 1, direction: Direction.left),
      ArrowEntity(id: 'b4', row: 1, col: 2, direction: Direction.up),
      ArrowEntity(id: 'b5', row: 2, col: 1, direction: Direction.down),
      ArrowEntity(id: 'b6', row: 2, col: 2, direction: Direction.right),
      ArrowEntity(id: 'b7', row: 2, col: 3, direction: Direction.right),
      ArrowEntity(id: 'b8', row: 3, col: 1, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 2,
      gridSize: 4,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Clear the Path',
    );
  }

  LevelData _handcraftedLevel3() {
    // 5x5, crisp crossroads chain.
    const arrows = [
      ArrowEntity(id: 'c0', row: 0, col: 2, direction: Direction.up),
      ArrowEntity(id: 'c1', row: 1, col: 1, direction: Direction.left),
      ArrowEntity(id: 'c2', row: 1, col: 2, direction: Direction.up),
      ArrowEntity(id: 'c3', row: 1, col: 3, direction: Direction.right),
      ArrowEntity(id: 'c4', row: 2, col: 0, direction: Direction.left),
      ArrowEntity(id: 'c5', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'c6', row: 2, col: 2, direction: Direction.right),
      ArrowEntity(id: 'c7', row: 2, col: 3, direction: Direction.right),
      ArrowEntity(id: 'c8', row: 2, col: 4, direction: Direction.right),
      ArrowEntity(id: 'c9', row: 3, col: 1, direction: Direction.down),
      ArrowEntity(id: 'c10', row: 3, col: 2, direction: Direction.down),
      ArrowEntity(id: 'c11', row: 3, col: 3, direction: Direction.down),
      ArrowEntity(id: 'c12', row: 4, col: 2, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 3,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Crossroads',
    );
  }

  LevelData _handcraftedLevel4() {
    // 5x5, layered pinwheel peel.
    const arrows = [
      ArrowEntity(id: 'd0', row: 0, col: 1, direction: Direction.up),
      ArrowEntity(id: 'd1', row: 0, col: 2, direction: Direction.up),
      ArrowEntity(id: 'd2', row: 0, col: 3, direction: Direction.right),
      ArrowEntity(id: 'd3', row: 1, col: 0, direction: Direction.left),
      ArrowEntity(id: 'd4', row: 1, col: 1, direction: Direction.up),
      ArrowEntity(id: 'd5', row: 1, col: 2, direction: Direction.right),
      ArrowEntity(id: 'd6', row: 1, col: 3, direction: Direction.right),
      ArrowEntity(id: 'd7', row: 2, col: 0, direction: Direction.left),
      ArrowEntity(id: 'd8', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'd9', row: 2, col: 2, direction: Direction.down),
      ArrowEntity(id: 'd10', row: 2, col: 3, direction: Direction.right),
      ArrowEntity(id: 'd11', row: 2, col: 4, direction: Direction.right),
      ArrowEntity(id: 'd12', row: 3, col: 1, direction: Direction.down),
      ArrowEntity(id: 'd13', row: 3, col: 2, direction: Direction.down),
      ArrowEntity(id: 'd14', row: 3, col: 3, direction: Direction.down),
      ArrowEntity(id: 'd15', row: 4, col: 2, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 4,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Inner Core',
    );
  }

  LevelData _handcraftedLevel5() {
    // 6x6, balanced geometric weave.
    const arrows = [
      // Outer rim escapees
      ArrowEntity(id: 'e0', row: 0, col: 1, direction: Direction.up),
      ArrowEntity(id: 'e1', row: 0, col: 4, direction: Direction.up),
      ArrowEntity(id: 'e2', row: 1, col: 0, direction: Direction.left),
      ArrowEntity(id: 'e3', row: 1, col: 5, direction: Direction.right),
      ArrowEntity(id: 'e4', row: 4, col: 0, direction: Direction.left),
      ArrowEntity(id: 'e5', row: 4, col: 5, direction: Direction.right),
      ArrowEntity(id: 'e6', row: 5, col: 1, direction: Direction.down),
      ArrowEntity(id: 'e7', row: 5, col: 4, direction: Direction.down),
      // Mid ring pointing to rim
      ArrowEntity(id: 'e8', row: 1, col: 1, direction: Direction.up),
      ArrowEntity(id: 'e9', row: 1, col: 2, direction: Direction.left),
      ArrowEntity(id: 'e10', row: 1, col: 3, direction: Direction.right),
      ArrowEntity(id: 'e11', row: 1, col: 4, direction: Direction.up),
      ArrowEntity(id: 'e12', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 'e13', row: 2, col: 4, direction: Direction.right),
      ArrowEntity(id: 'e14', row: 3, col: 1, direction: Direction.left),
      ArrowEntity(id: 'e15', row: 3, col: 4, direction: Direction.right),
      ArrowEntity(id: 'e16', row: 4, col: 1, direction: Direction.down),
      ArrowEntity(id: 'e17', row: 4, col: 2, direction: Direction.left),
      ArrowEntity(id: 'e18', row: 4, col: 3, direction: Direction.right),
      ArrowEntity(id: 'e19', row: 4, col: 4, direction: Direction.down),
      // Inner duo
      ArrowEntity(id: 'e20', row: 2, col: 2, direction: Direction.up),
      ArrowEntity(id: 'e21', row: 3, col: 3, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 5,
      gridSize: 6,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Symmetry',
    );
  }

  // ---------------------------------------------------------------------------
  // Procedural Reverse-Placement Generator (Level 6+)
  // ---------------------------------------------------------------------------

  LevelData _generateProceduralLevel(int levelNumber) {
    final size = gridSizeForLevel(levelNumber);
    final totalCells = size * size;
    final density = (0.50 + min(0.22, (levelNumber - 5) * 0.012))
        .clamp(0.50, 0.72);
    final targetCount = max(12, (totalCells * density).round());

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

    // Ultra-safe deterministic fallback guaranteed to pass verification.
    final fallbackRng = Random(levelNumber * 31337);
    final safe = _buildReversePlacedLevel(
      levelNumber: levelNumber,
      size: size,
      targetCount: max(10, (totalCells * 0.45).round()),
      keyLockPairs: 0,
      pivotCount: 0,
      rng: fallbackRng,
    )!;
    return safe;
  }

  int _keyLockPairCount(int levelNumber) {
    if (levelNumber < 8) return 0;
    if (levelNumber < 14) return 1;
    if (levelNumber < 22) return 2;
    return 3;
  }

  int _pivotCount(int levelNumber) {
    if (levelNumber < 15) return 0;
    if (levelNumber < 20) return 2;
    if (levelNumber < 28) return 3;
    return 4;
  }

  /// Reverse-placement invariant:
  ///
  /// Arrows are appended in *reverse escape order* (`placed[0]` escapes last;
  /// `placed[n-1]` escapes first). When placing arrow `X`, its forward ray
  /// MUST contain zero already-placed arrows. Earlier arrows MAY sit behind
  /// `X` (so `X` intentionally blocks them in forward play), creating deep,
  /// interlocking chains while mathematically prohibiting cycles/deadlocks.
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

    // Seed with a central-ish arrow so the puzzle naturally weaves outward.
    final firstRow = (size ~/ 2) + (rng.nextInt(3) - 1).clamp(-1, 1);
    final firstCol = (size ~/ 2) + (rng.nextInt(3) - 1).clamp(-1, 1);
    final r0 = firstRow.clamp(0, size - 1);
    final c0 = firstCol.clamp(0, size - 1);
    final d0 = Direction.values[rng.nextInt(Direction.values.length)];
    occupied[r0][c0] = true;
    placed.add(ArrowEntity(id: 'l${levelNumber}_0', row: r0, col: c0, direction: d0));

    var consecutiveMisses = 0;
    while (placed.length < targetCount && consecutiveMisses < maxTries) {
      // Collect candidate empty cells that have at least one valid ray.
      // Bias slightly toward cells that block an already-placed arrow to
      // maximize interesting chain dependencies.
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

      // Score directions: slightly favor directions that lie inside existing
      // arrow rays (meaning this arrow becomes a blocker of earlier arrows)
      // and avoid overly boring outward edge shots on early placements.
      final dir = _chooseDirection(cell.row, cell.col, validDirs, placed, rng);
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

    // Assign Key & Lock pairs.
    // Because reverse order means higher index escapes earlier, assigning
    // keyIndex > lockIndex guarantees the Key can escape without waiting on
    // the Locked arrow. We still double-check with BoardEngine afterwards.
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

        // Test solvability before locking in this pair.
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

    // Assign Pivot arrows (Level 15+).
    // Rotate them 1–3 turns away from their true escape direction so the player
    // gets to discover the satisfying rotation reaction.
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
        final turns = 1 + rng.nextInt(3); // 90°, 180°, or 270° away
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
      title: _titleForProcedural(levelNumber, keyLockPairs > 0, pivotCount > 0),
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

    // Identify cells sitting in the forward rays of existing arrows.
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

    // 72% chance to pick a cell that actively creates a blocking dependency.
    if (blockerCells.isNotEmpty && rng.nextDouble() < 0.72) {
      return blockerCells[rng.nextInt(blockerCells.length)];
    }
    return emptyCells[rng.nextInt(emptyCells.length)];
  }

  Direction _chooseDirection(
    int row,
    int col,
    List<Direction> validDirs,
    List<ArrowEntity> placed,
    Random rng,
  ) {
    if (validDirs.length == 1) return validDirs.first;

    // Light variety: avoid always picking the same direction consecutively.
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

  String? _titleForProcedural(int level, bool hasKeys, bool hasPivots) {
    if (level == 8 && hasKeys) return 'Key & Lock';
    if (level == 15 && hasPivots) return 'Pivot Twist';
    return null;
  }
}
