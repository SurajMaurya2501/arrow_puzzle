import 'dart:math';

import 'arrow_model.dart';
import 'board_engine.dart';

/// Deterministic reverse-placement level generator for ArrowFlow.
///
/// Progression:
/// - Levels 1–4: Crisp intro boards (standard blocking chains)
/// - Level 5: Key & Lock + first Deflector Mirror intro
/// - Level 6: Deflector Mirrors (`/` and `\`) + Key & Lock
/// - Level 7: Pivot Arrows intro
/// - Level 8–9: Linked / Twin Arrows intro alongside Deflectors
/// - Level 10+: Taller vertical boards combining Deflector Mirrors,
///   Twin Arrows, Key/Lock, and Pivots.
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
    if (levelNumber <= 8) return 6;
    if (levelNumber <= 14) return 8;
    if (levelNumber <= 22) return 9;
    return 10;
  }

  (int rows, int cols) dimensionsForLevel(int levelNumber) {
    if (levelNumber <= 2) return (4, 4);
    if (levelNumber <= 4) return (5, 5);
    if (levelNumber <= 8) return (6, 6);
    if (levelNumber == 9) return (7, 6);
    if (levelNumber <= 14) return (8, 7);
    if (levelNumber <= 22) return (9, 7);
    return (10, 8);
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
    // 6x6, 18 arrows, introduces 1 Key & 1 Locked pair + first Deflector Mirror.
    const deflectors = [
      DeflectorEntity(
        id: 'm5_0',
        row: 0,
        col: 4,
        orientation: DeflectorOrientation.slash,
      ),
    ];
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
      // Supporting interlocking lanes (e10 bounces right -> up off `/` at (0,4))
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
      deflectors: deflectors,
      isHandcrafted: true,
      title: 'Key & Mirror',
    );
  }

  LevelData _handcraftedLevel6() {
    // 6x6, 22 arrows, 2 Deflector Mirrors (`/` and `\`) + 1 Key/Lock pair.
    const deflectors = [
      DeflectorEntity(
        id: 'm6_0',
        row: 0,
        col: 3,
        orientation: DeflectorOrientation.backslash,
      ),
      DeflectorEntity(
        id: 'm6_1',
        row: 4,
        col: 4,
        orientation: DeflectorOrientation.slash,
      ),
    ];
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
      deflectors: deflectors,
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
        direction: Direction.right,
        type: ArrowType.pivot,
      ),
      ArrowEntity(
        id: 'g6',
        row: 2,
        col: 3,
        direction: Direction.down,
        type: ArrowType.pivot,
      ),
      ArrowEntity(
        id: 'g7',
        row: 3,
        col: 1,
        direction: Direction.right,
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

  /// Generates a guaranteed-solvable board using a caller-supplied [rng] seed
  /// and explicit mechanic counts. Used by DailyPuzzleService so every player
  /// gets the exact same deterministic board for a given local date.
  LevelData generateSeededLevel({
    required int levelNumber,
    required int rows,
    required int cols,
    required Random rng,
    double density = 0.64,
    int deflectorCount = 2,
    int twinPairCount = 1,
    int keyLockPairs = 1,
    int pivotCount = 2,
    String? title,
  }) {
    final totalCells = rows * cols;
    final clampedDensity = density.clamp(0.45, 0.78);
    final targetCount = max(14, (totalCells * clampedDensity).round());
    final baseSeed = rng.nextInt(1 << 30);

    for (var attempt = 0; attempt < 32; attempt++) {
      final attemptRng = Random(baseSeed ^ (attempt * 104729 + 17));
      final candidate = _buildReversePlacedLevel(
        levelNumber: levelNumber,
        rows: rows,
        cols: cols,
        targetCount: targetCount,
        deflectorCount: deflectorCount,
        twinPairCount: twinPairCount,
        keyLockPairs: keyLockPairs,
        pivotCount: pivotCount,
        rng: attemptRng,
      );

      if (candidate != null) {
        final verifier = BoardEngine.fromLevel(candidate);
        if (verifier.isSolvable()) {
          return LevelData(
            levelNumber: candidate.levelNumber,
            rows: candidate.rows,
            cols: candidate.cols,
            arrows: candidate.arrows,
            deflectors: candidate.deflectors,
            isHandcrafted: false,
            title: title,
          );
        }
      }
    }

    // Safe guaranteed-solvable fallback preserving the chosen grid size and
    // core mechanics.
    final fallbackRng = Random(baseSeed ^ 31337);
    final fallback = _buildReversePlacedLevel(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      targetCount: max(12, (totalCells * 0.50).round()),
      deflectorCount: min(1, deflectorCount),
      twinPairCount: min(1, twinPairCount),
      keyLockPairs: 0,
      pivotCount: min(1, pivotCount),
      rng: fallbackRng,
    )!;

    return LevelData(
      levelNumber: fallback.levelNumber,
      rows: fallback.rows,
      cols: fallback.cols,
      arrows: fallback.arrows,
      deflectors: fallback.deflectors,
      isHandcrafted: false,
      title: title,
    );
  }

  LevelData _generateProceduralLevel(int levelNumber) {
    final (rows, cols) = dimensionsForLevel(levelNumber);
    final totalCells = rows * cols;

    final density = (0.56 + min(0.18, (levelNumber - 8) * 0.01))
        .clamp(0.56, 0.74);
    final targetCount = max(14, (totalCells * density).round());

    final deflectorCount = _deflectorCount(levelNumber);
    final twinPairCount = _twinPairCount(levelNumber);
    final keyLockPairs = _keyLockPairCount(levelNumber);
    final pivotCount = _pivotCount(levelNumber);

    for (var attempt = 0; attempt < 28; attempt++) {
      final rng = Random(levelNumber * 7919 + attempt * 104729 + 17);
      final candidate = _buildReversePlacedLevel(
        levelNumber: levelNumber,
        rows: rows,
        cols: cols,
        targetCount: targetCount,
        deflectorCount: deflectorCount,
        twinPairCount: twinPairCount,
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

    // Safe guaranteed-solvable fallback preserving vertical layout & core mechanics.
    final fallbackRng = Random(levelNumber * 31337);
    return _buildReversePlacedLevel(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      targetCount: max(12, (totalCells * 0.48).round()),
      deflectorCount: min(1, deflectorCount),
      twinPairCount: min(1, twinPairCount),
      keyLockPairs: 0,
      pivotCount: 0,
      rng: fallbackRng,
    )!;
  }

  int _deflectorCount(int levelNumber) {
    if (levelNumber < 5) return 0;
    if (levelNumber < 10) return 1;
    if (levelNumber < 16) return 2;
    return 3;
  }

  int _twinPairCount(int levelNumber) {
    if (levelNumber < 8) return 0;
    if (levelNumber < 14) return 1;
    if (levelNumber < 24) return 2;
    return 3;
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
    required int rows,
    required int cols,
    required int targetCount,
    required int deflectorCount,
    required int twinPairCount,
    required int keyLockPairs,
    required int pivotCount,
    required Random rng,
  }) {
    // 1. Place Deflector Mirrors first (sparingly, avoiding direct corners).
    final deflectors = <DeflectorEntity>[];
    final deflectorCells = <GridCell>{};
    if (deflectorCount > 0) {
      final mirrorCandidates = <GridCell>[];
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          // Prefer inner cells so rays can meaningfully bounce off mirrors.
          final innerRow = r >= 1 && r <= rows - 2;
          final innerCol = c >= 1 && c <= cols - 2;
          if (innerRow || innerCol) {
            mirrorCandidates.add(GridCell(r, c));
          }
        }
      }
      mirrorCandidates.shuffle(rng);

      for (final cell in mirrorCandidates) {
        if (deflectors.length >= deflectorCount) break;
        // Space mirrors apart slightly so they rarely create tiny trapping loops.
        final tooClose = deflectors.any(
          (d) => (d.row - cell.row).abs() + (d.col - cell.col).abs() < 2,
        );
        if (tooClose) continue;

        final orientation = rng.nextBool()
            ? DeflectorOrientation.slash
            : DeflectorOrientation.backslash;
        deflectors.add(
          DeflectorEntity(
            id: 'm${levelNumber}_${deflectors.length}',
            row: cell.row,
            col: cell.col,
            orientation: orientation,
          ),
        );
        deflectorCells.add(cell);
      }
    }

    final occupied = List.generate(rows, (_) => List<bool>.filled(cols, false));
    for (final dc in deflectorCells) {
      occupied[dc.row][dc.col] = true;
    }

    final placed = <ArrowEntity>[];
    final deflectorMap = {for (final d in deflectors) d.cell: d};
    final maxTries = rows * cols * 16;

    // Seed first arrow near center.
    final playableList = <GridCell>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (!deflectorCells.contains(GridCell(r, c))) {
          playableList.add(GridCell(r, c));
        }
      }
    }
    if (playableList.isEmpty) return null;
    playableList.sort((a, b) {
      final da = (a.row - rows / 2).abs() + (a.col - cols / 2).abs();
      final db = (b.row - rows / 2).abs() + (b.col - cols / 2).abs();
      return da.compareTo(db);
    });
    final seedPool = playableList.take(min(6, playableList.length)).toList();
    final seedCell = seedPool[rng.nextInt(seedPool.length)];
    final seedDirs = Direction.values
        .where((d) => _isBouncedRayFree(seedCell.row, seedCell.col, d, rows, cols, occupied, deflectorMap))
        .toList();
    final d0 = seedDirs.isNotEmpty
        ? seedDirs[rng.nextInt(seedDirs.length)]
        : Direction.up;

    occupied[seedCell.row][seedCell.col] = true;
    placed.add(
      ArrowEntity(
        id: 'l${levelNumber}_0',
        row: seedCell.row,
        col: seedCell.col,
        direction: d0,
      ),
    );

    // 2. Reverse-place arrows whose full bounced rays are clear against currently placed arrows.
    var consecutiveMisses = 0;
    while (placed.length < targetCount && consecutiveMisses < maxTries) {
      final cell = _pickCandidateCell(rows, cols, occupied, placed, deflectorMap, rng);
      if (cell == null) break;

      final validDirs = <Direction>[];
      for (final dir in Direction.values) {
        if (_isBouncedRayFree(cell.row, cell.col, dir, rows, cols, occupied, deflectorMap)) {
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

    // 3. Assign Key/Lock pairs (verified solvable without pivot rotations).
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

        final check = BoardEngine(
          rows: rows,
          cols: cols,
          initialArrows: arrows,
          initialDeflectors: deflectors,
        );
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

    // 4. Assign Twin Arrow pairs only when both arrows can escape simultaneously
    // without blocking each other in the solved order.
    if (twinPairCount > 0 && arrows.length >= 8) {
      var assignedTwins = 0;
      for (var attempt = 0; attempt < twinPairCount * 8 && assignedTwins < twinPairCount; attempt++) {
        // Pair arrows from similar reverse-placement wave so neither blocks the other.
        final candidates = <int>[];
        for (var i = 0; i < arrows.length; i++) {
          if (!assignedIndices.contains(i)) candidates.add(i);
        }
        if (candidates.length < 2) break;

        // Pick one near the end of placement (easier wave) and another nearby.
        candidates.sort((a, b) => b.compareTo(a));
        final idxA = candidates[rng.nextInt(min(candidates.length, 6))];
        final otherPool = candidates.where((i) => i != idxA).toList();
        final idxB = otherPool[rng.nextInt(min(otherPool.length, 6))];

        final groupId = 'twin_${levelNumber}_$assignedTwins';
        final backupA = arrows[idxA];
        final backupB = arrows[idxB];
        arrows[idxA] = backupA.copyWith(twinGroupId: groupId);
        arrows[idxB] = backupB.copyWith(twinGroupId: groupId);

        final check = BoardEngine(
          rows: rows,
          cols: cols,
          initialArrows: arrows,
          initialDeflectors: deflectors,
        );
        if (check.isSolvable(includePivots: false)) {
          assignedIndices
            ..add(idxA)
            ..add(idxB);
          assignedTwins++;
        } else {
          arrows[idxA] = backupA;
          arrows[idxB] = backupB;
        }
      }
    }

    // 5. Assign Pivot arrows (never overwriting locked/key/twin arrows so
    // mechanics remain crisp and readable).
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
      rows: rows,
      cols: cols,
      arrows: arrows,
      deflectors: deflectors,
      isHandcrafted: false,
    );
  }

  GridCell? _pickCandidateCell(
    int rows,
    int cols,
    List<List<bool>> occupied,
    List<ArrowEntity> placed,
    Map<GridCell, DeflectorEntity> deflectors,
    Random rng,
  ) {
    final blockerCells = <GridCell>[];
    final emptyCells = <GridCell>[];

    // Prefer cells sitting along existing arrows' bounced rays to create deep chains.
    final inExistingRay = <GridCell>{};
    for (final a in placed) {
      var dir = a.direction;
      var r = a.row + dir.dRow;
      var c = a.col + dir.dCol;
      final visited = <int>{};
      final maxSteps = rows * cols * 2;
      for (var s = 0; s < maxSteps && r >= 0 && r < rows && c >= 0 && c < cols; s++) {
        final key = ((r * cols + c) << 2) | dir.index;
        if (!visited.add(key)) break;
        final cell = GridCell(r, c);
        final defl = deflectors[cell];
        if (defl != null) {
          dir = defl.orientation.reflect(dir);
          r += dir.dRow;
          c += dir.dCol;
          continue;
        }
        if (!occupied[r][c]) {
          inExistingRay.add(cell);
        }
        r += dir.dRow;
        c += dir.dCol;
      }
    }

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (occupied[r][c]) continue;
        final cell = GridCell(r, c);
        if (!_hasAnyEmptyBouncedRay(r, c, rows, cols, occupied, deflectors)) continue;
        emptyCells.add(cell);
        if (inExistingRay.contains(cell)) {
          blockerCells.add(cell);
        }
      }
    }

    if (emptyCells.isEmpty) return null;

    if (blockerCells.isNotEmpty && rng.nextDouble() < 0.72) {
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

  bool _hasAnyEmptyBouncedRay(
    int row,
    int col,
    int rows,
    int cols,
    List<List<bool>> occupied,
    Map<GridCell, DeflectorEntity> deflectors,
  ) {
    for (final dir in Direction.values) {
      if (_isBouncedRayFree(row, col, dir, rows, cols, occupied, deflectors)) {
        return true;
      }
    }
    return false;
  }

  bool _isBouncedRayFree(
    int row,
    int col,
    Direction initialDir,
    int rows,
    int cols,
    List<List<bool>> occupied,
    Map<GridCell, DeflectorEntity> deflectors,
  ) {
    var dir = initialDir;
    var r = row + dir.dRow;
    var c = col + dir.dCol;
    final visited = <int>{};
    final maxSteps = rows * cols * 4 + 8;

    for (var s = 0; s < maxSteps; s++) {
      if (r < 0 || r >= rows || c < 0 || c >= cols) return true;
      final key = ((r * cols + c) << 2) | dir.index;
      if (!visited.add(key)) return false;

      final defl = deflectors[GridCell(r, c)];
      if (defl != null) {
        dir = defl.orientation.reflect(dir);
        r += dir.dRow;
        c += dir.dCol;
        continue;
      }

      if (occupied[r][c]) return false;
      r += dir.dRow;
      c += dir.dCol;
    }
    return false;
  }
}
