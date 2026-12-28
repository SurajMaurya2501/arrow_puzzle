import 'dart:math';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import 'arrow_model.dart';
import 'board_engine.dart';

/// Quality and difficulty metrics computed for a candidate ArrowFlow board.
class LevelQualityMetrics {
  /// Number of immediately escapable arrows on turn 1 (`findEscapableMoves()`).
  final int openingMoves;

  /// Critical-path dependency depth: how many sequential arrow waves must clear
  /// before the deepest blocked arrow can finally escape.
  final int dependencyDepth;

  /// Arrows pointing toward an empty edge where a `/` or `\` mirror bends
  /// their ray into a blocker or bounce loop.
  final int mirrorTrapCount;

  /// Unlocked twin arrows whose own ray is clear, while their linked partner
  /// across the board is blocked or locked.
  final int twinTrapCount;

  /// Whether the board is confirmed solvable from start to finish.
  final bool isSolvable;

  const LevelQualityMetrics({
    required this.openingMoves,
    required this.dependencyDepth,
    required this.mirrorTrapCount,
    required this.twinTrapCount,
    required this.isSolvable,
  });

  /// Total decoy/trap arrows that appear open at first glance but are blocked.
  int get totalTrapCount => mirrorTrapCount + twinTrapCount;
}

/// Deterministic reverse-placement level generator for ArrowFlow.
///
/// Progression:
/// - Level 1: Standard arrows only (`4x4`)
/// - Level 2: Key & Lock arrows ONLY (`5x5`, 1 Key + 1 Locked pair)
/// - Level 3: Pivot arrows ONLY (`5x5`, 2 Pivot arrows)
/// - Level 4: Deflector Mirror ONLY (`5x5`, 1 `/` mirror with clean bounce exits)
/// - Level 5: Linked / Twin arrows ONLY (`5x5`, 1 Twin pair)
/// - Level 6: Two-mechanic combo — Key & Lock + Pivot (`6x6`)
/// - Level 7: Two-mechanic combo — Deflector Mirrors + Twin (`6x6`)
/// - Level 8+: Full mix combining Deflector Mirrors, Twin Arrows, Key/Lock,
///   and Pivots with bottleneck, dependency-depth, and trap rules.
class LevelGenerator {
  const LevelGenerator();

  static const int handcraftedCount = 7;

  static bool isBossLevelNumber(int levelNumber) =>
      levelNumber > 0 && levelNumber % 10 == 0;

  /// Attaches calculated `parMoves` (with fair buffer on Levels 1–14) and
  /// `isBossLevel` metadata to any [LevelData].
  LevelData _finalizeLevel(LevelData level) {
    final engine = BoardEngine.fromLevel(level);
    final optimal = engine.computeOptimalParMoves();
    final buffer = level.levelNumber <= 14 ? 1 : 0;
    final boss = isBossLevelNumber(level.levelNumber) || level.isBossLevel;
    return level.copyWith(
      parMoves: max(1, optimal + buffer),
      isBossLevel: boss,
    );
  }

  LevelData generateLevel(int levelNumber) {
    final safeLevel = max(1, levelNumber);
    final raw = switch (safeLevel) {
      1 => _handcraftedLevel1(),
      2 => _handcraftedLevel2(),
      3 => _handcraftedLevel3(),
      4 => _handcraftedLevel4(),
      5 => _handcraftedLevel5(),
      6 => _handcraftedLevel6(),
      7 => _handcraftedLevel7(),
      _ => _generateProceduralLevel(safeLevel),
    };
    return _finalizeLevel(raw);
  }

  int gridSizeForLevel(int levelNumber) {
    if (isBossLevelNumber(levelNumber)) return 11;
    if (levelNumber <= 1) return 4;
    if (levelNumber <= 5) return 5;
    if (levelNumber <= 8) return 6;
    if (levelNumber <= 14) return 8;
    if (levelNumber <= 22) return 9;
    return 10;
  }

  (int rows, int cols) dimensionsForLevel(int levelNumber) {
    if (isBossLevelNumber(levelNumber)) {
      return levelNumber >= 20 ? (12, 8) : (11, 8);
    }
    if (levelNumber <= 1) return (4, 4);
    if (levelNumber <= 5) return (5, 5);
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
    // 5x5, introduces Key & Lock ONLY (1 Key + 1 Locked pair, zero other mechanics).
    const arrows = [
      // Immediately clear Key arrow so players discover the unlock flow right away.
      ArrowEntity(
        id: 'k2_0',
        row: 1,
        col: 1,
        direction: Direction.up,
        type: ArrowType.key,
        lockId: 0,
      ),
      // Locked arrow opens cleanly downward once the Key escapes.
      ArrowEntity(
        id: 'l2_0',
        row: 2,
        col: 2,
        direction: Direction.down,
        type: ArrowType.locked,
        lockId: 0,
      ),
      // Supporting standard arrows forming short, readable chains.
      ArrowEntity(id: 's2_0', row: 2, col: 1, direction: Direction.up),
      ArrowEntity(id: 's2_1', row: 2, col: 3, direction: Direction.left),
      ArrowEntity(id: 's2_2', row: 3, col: 3, direction: Direction.left),
      ArrowEntity(id: 's2_3', row: 1, col: 2, direction: Direction.down),
      ArrowEntity(id: 's2_4', row: 1, col: 3, direction: Direction.right),
      ArrowEntity(id: 's2_5', row: 0, col: 3, direction: Direction.down),
      ArrowEntity(id: 's2_6', row: 3, col: 1, direction: Direction.down),
    ];
    return const LevelData(
      levelNumber: 2,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Key & Lock',
    );
  }

  LevelData _handcraftedLevel3() {
    // 5x5, introduces Pivot arrows ONLY (2 pivots, zero locks/mirrors/twins).
    const arrows = [
      // Both pivots rotate 1 tap (90° CW) into completely open exit lanes.
      ArrowEntity(
        id: 'p3_0',
        row: 2,
        col: 2,
        direction: Direction.right,
        type: ArrowType.pivot,
      ),
      ArrowEntity(
        id: 'p3_1',
        row: 1,
        col: 1,
        direction: Direction.down,
        type: ArrowType.pivot,
      ),
      // Standard arrows.
      ArrowEntity(id: 's3_0', row: 2, col: 3, direction: Direction.up),
      ArrowEntity(id: 's3_1', row: 2, col: 1, direction: Direction.left),
      ArrowEntity(id: 's3_2', row: 1, col: 3, direction: Direction.right),
      ArrowEntity(id: 's3_3', row: 0, col: 2, direction: Direction.left),
      ArrowEntity(id: 's3_4', row: 1, col: 2, direction: Direction.up),
      ArrowEntity(id: 's3_5', row: 3, col: 3, direction: Direction.down),
      ArrowEntity(id: 's3_6', row: 3, col: 1, direction: Direction.up),
      ArrowEntity(id: 's3_7', row: 4, col: 1, direction: Direction.up),
    ];
    return const LevelData(
      levelNumber: 3,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Pivot Twist',
    );
  }

  LevelData _handcraftedLevel4() {
    // 5x5, introduces Deflector Mirror ONLY (1 `/` mirror, zero locks/pivots/twins).
    const deflectors = [
      DeflectorEntity(
        id: 'm4_0',
        row: 1,
        col: 3,
        orientation: DeflectorOrientation.slash,
      ),
    ];
    const arrows = [
      // Both d4_0 (right->up) and d4_1 (up->right) bounce cleanly off `/` to escape.
      ArrowEntity(id: 'd4_0', row: 1, col: 1, direction: Direction.right),
      ArrowEntity(id: 'd4_1', row: 3, col: 3, direction: Direction.up),
      // Supporting standard arrows.
      ArrowEntity(id: 's4_0', row: 2, col: 1, direction: Direction.up),
      ArrowEntity(id: 's4_1', row: 3, col: 1, direction: Direction.up),
      ArrowEntity(id: 's4_2', row: 2, col: 2, direction: Direction.right),
      ArrowEntity(id: 's4_3', row: 3, col: 2, direction: Direction.up),
      ArrowEntity(id: 's4_4', row: 0, col: 2, direction: Direction.left),
      ArrowEntity(id: 's4_5', row: 4, col: 3, direction: Direction.up),
      ArrowEntity(id: 's4_6', row: 4, col: 2, direction: Direction.right),
    ];
    return const LevelData(
      levelNumber: 4,
      gridSize: 5,
      arrows: arrows,
      deflectors: deflectors,
      isHandcrafted: true,
      title: 'Mirror Bounce',
    );
  }

  LevelData _handcraftedLevel5() {
    // 5x5, introduces Linked / Twin arrows ONLY (1 pair, zero locks/pivots/mirrors).
    const arrows = [
      // Both twins have clear paths immediately so one tap launches the pair together.
      ArrowEntity(
        id: 't5_0',
        row: 1,
        col: 1,
        direction: Direction.up,
        twinGroupId: 'twin_5_0',
      ),
      ArrowEntity(
        id: 't5_1',
        row: 3,
        col: 3,
        direction: Direction.down,
        twinGroupId: 'twin_5_0',
      ),
      // Supporting standard arrows.
      ArrowEntity(id: 's5_0', row: 2, col: 1, direction: Direction.up),
      ArrowEntity(id: 's5_1', row: 2, col: 3, direction: Direction.down),
      ArrowEntity(id: 's5_2', row: 1, col: 2, direction: Direction.left),
      ArrowEntity(id: 's5_3', row: 3, col: 2, direction: Direction.right),
      ArrowEntity(id: 's5_4', row: 0, col: 3, direction: Direction.right),
      ArrowEntity(id: 's5_5', row: 4, col: 1, direction: Direction.left),
      ArrowEntity(id: 's5_6', row: 2, col: 2, direction: Direction.left),
    ];
    return const LevelData(
      levelNumber: 5,
      gridSize: 5,
      arrows: arrows,
      isHandcrafted: true,
      title: 'Twin Bond',
    );
  }

  LevelData _handcraftedLevel6() {
    // 6x6 gentle two-mechanic combo: Key & Lock + Pivot (no mirrors, no twins).
    for (var seedOffset = 0; seedOffset < 12; seedOffset++) {
      final level = _searchBestCandidate(
        levelNumber: 6,
        rows: 6,
        cols: 6,
        targetCount: 16,
        deflectorCount: 0,
        twinPairCount: 0,
        keyLockPairs: 1,
        pivotCount: 2,
        baseSeed: (6 + seedOffset * 31) * 7919,
        strictMaxOpening: 2,
        minDepth: 3,
        minTraps: 0,
      );
      if (level.hasKeyLock && level.hasPivots) {
        return LevelData(
          levelNumber: 6,
          rows: level.rows,
          cols: level.cols,
          arrows: level.arrows,
          deflectors: const [],
          isHandcrafted: true,
          title: 'Seal & Pivot',
        );
      }
    }
    final fallback = _searchBestCandidate(
      levelNumber: 6,
      rows: 6,
      cols: 6,
      targetCount: 16,
      deflectorCount: 0,
      twinPairCount: 0,
      keyLockPairs: 1,
      pivotCount: 2,
      baseSeed: 6 * 7919,
      strictMaxOpening: 2,
      minDepth: 3,
      minTraps: 0,
    );
    return LevelData(
      levelNumber: 6,
      rows: fallback.rows,
      cols: fallback.cols,
      arrows: fallback.arrows,
      deflectors: const [],
      isHandcrafted: true,
      title: 'Seal & Pivot',
    );
  }

  LevelData _handcraftedLevel7() {
    // 6x6 gentle two-mechanic combo: Deflector Mirrors + Twin (no locks, no pivots).
    for (var seedOffset = 0; seedOffset < 12; seedOffset++) {
      final level = _searchBestCandidate(
        levelNumber: 7,
        rows: 6,
        cols: 6,
        targetCount: 16,
        deflectorCount: 2,
        twinPairCount: 1,
        keyLockPairs: 0,
        pivotCount: 0,
        baseSeed: (7 + seedOffset * 31) * 7919,
        strictMaxOpening: 2,
        minDepth: 3,
        minTraps: 1,
      );
      if (level.hasDeflectors && level.hasTwins) {
        return LevelData(
          levelNumber: 7,
          rows: level.rows,
          cols: level.cols,
          arrows: level.arrows,
          deflectors: level.deflectors,
          isHandcrafted: true,
          title: 'Mirror Twins',
        );
      }
    }
    final fallback = _searchBestCandidate(
      levelNumber: 7,
      rows: 6,
      cols: 6,
      targetCount: 16,
      deflectorCount: 2,
      twinPairCount: 1,
      keyLockPairs: 0,
      pivotCount: 0,
      baseSeed: 7 * 7919,
      strictMaxOpening: 2,
      minDepth: 3,
      minTraps: 1,
    );
    return LevelData(
      levelNumber: 7,
      rows: fallback.rows,
      cols: fallback.cols,
      arrows: fallback.arrows,
      deflectors: fallback.deflectors,
      isHandcrafted: true,
      title: 'Mirror Twins',
    );
  }

  // ---------------------------------------------------------------------------
  // Quality Metrics & Difficulty Rules
  // ---------------------------------------------------------------------------

  /// Minimum critical-path dependency depth required for [levelNumber].
  int minDependencyDepthForLevel(int levelNumber) {
    if (isBossLevelNumber(levelNumber)) return 6;
    if (levelNumber <= 5) return 0;
    if (levelNumber <= 7) return 3;
    if (levelNumber <= 14) return 4;
    return 5;
  }

  /// Maximum allowed turn-1 escapable moves for [levelNumber].
  int maxOpeningMovesForLevel(int levelNumber) {
    if (levelNumber <= 5) return 4;
    return 2;
  }

  /// Minimum decoy/trap arrows required when a board includes deflectors or twins.
  int minTrapCountForLevel(int levelNumber, {required bool hasMechanics}) {
    if (levelNumber < 6 || !hasMechanics) return 0;
    if (levelNumber == 7) return 1;
    return 2;
  }

  /// Evaluates [level] for opening bottleneck, critical-path dependency depth,
  /// mirror/twin decoy traps, and full solvability.
  LevelQualityMetrics evaluateLevel(LevelData level) {
    final engine = BoardEngine.fromLevel(level);
    final openingMoves = engine.findEscapableMoves().length;

    var mirrorTrapCount = 0;
    var twinTrapCount = 0;
    for (final arrow in engine.activeArrows) {
      if (arrow.isLocked) continue;
      final trace = engine.traceRay(arrow);
      if (!trace.isClear && trace.hitDeflectorIds.isNotEmpty) {
        mirrorTrapCount++;
      }
      if (arrow.isTwin && trace.isClear && !engine.canEscape(arrow)) {
        twinTrapCount++;
      }
    }

    final (isSolvable, depth) = _simulateDependencyDepth(engine);

    return LevelQualityMetrics(
      openingMoves: openingMoves,
      dependencyDepth: depth,
      mirrorTrapCount: mirrorTrapCount,
      twinTrapCount: twinTrapCount,
      isSolvable: isSolvable && engine.isSolvable(),
    );
  }

  /// Simulates solving wave-by-wave to compute the critical-path dependency
  /// depth (how many sequential arrow waves must clear before the deepest
  /// blocked arrow can finally escape).
  (bool isSolvable, int depth) _simulateDependencyDepth(BoardEngine source) {
    final sim = source.clone();
    if (sim.isCleared) return (true, 0);

    var wave = 0;
    var lastRemovalWave = 0;
    var pivotSteps = 0;
    final maxWaves = sim.remainingCount + 16;
    final maxPivotSteps = sim.remainingCount * 4 + 16;

    while (!sim.isCleared && wave < maxWaves && pivotSteps < maxPivotSteps) {
      final moves = sim.findEscapableMoves();
      if (moves.isNotEmpty) {
        var removedAny = false;
        for (final move in moves) {
          if (sim.getArrowById(move.id) != null) {
            final res = sim.tapArrow(move.id);
            if (res.kind == TapOutcomeKind.cleared) {
              removedAny = true;
            }
          }
        }
        if (removedAny) {
          lastRemovalWave = wave;
          wave++;
          continue;
        }
      }

      // No direct escape: rotate a pivot toward an open ray without advancing
      // the cleared-arrow wave count.
      ArrowEntity? pivotToRotate;
      for (final arrow in sim.activeArrows) {
        if (arrow.type != ArrowType.pivot) continue;
        var dir = arrow.direction;
        for (var i = 0; i < 3; i++) {
          dir = dir.rotatedClockwise;
          if (sim.isPathClear(arrow, directionOverride: dir)) {
            pivotToRotate = arrow;
            break;
          }
        }
        if (pivotToRotate != null) break;
      }

      if (pivotToRotate == null) {
        return (false, lastRemovalWave);
      }
      sim.tapArrow(pivotToRotate.id);
      pivotSteps++;
    }

    return (sim.isCleared, lastRemovalWave);
  }

  /// Scores how closely [metrics] satisfies the target difficulty rules.
  /// Higher is better.
  int _scoreCandidate({
    required LevelQualityMetrics metrics,
    required int maxOpening,
    required int minDepth,
    required int minTraps,
  }) {
    if (!metrics.isSolvable) return -1000000;

    var score = 0;
    // Opening bottleneck (strictly prefer 1..maxOpening).
    if (metrics.openingMoves >= 1 && metrics.openingMoves <= maxOpening) {
      score += 50000;
    } else if (metrics.openingMoves > maxOpening) {
      score -= (metrics.openingMoves - maxOpening) * 4000;
    } else {
      score -= 10000;
    }

    // Dependency depth.
    if (metrics.dependencyDepth >= minDepth) {
      score += 20000 + min(metrics.dependencyDepth, 16) * 200;
    } else {
      score -= (minDepth - metrics.dependencyDepth) * 3000;
    }

    // Intentional mirror/twin traps.
    if (metrics.totalTrapCount >= minTraps) {
      score += 10000 + min(metrics.totalTrapCount, 8) * 150;
    } else {
      score -= (minTraps - metrics.totalTrapCount) * 2500;
    }

    // Bonus for having exactly 1 or 2 opening moves (no trivial boards).
    if (metrics.openingMoves == 1 || metrics.openingMoves == 2) {
      score += 500;
    }

    return score;
  }

  bool _meetsQualityRules({
    required LevelQualityMetrics metrics,
    required int maxOpening,
    required int minDepth,
    required int minTraps,
  }) {
    return metrics.isSolvable &&
        metrics.openingMoves >= 1 &&
        metrics.openingMoves <= maxOpening &&
        metrics.dependencyDepth >= minDepth &&
        metrics.totalTrapCount >= minTraps;
  }

  // ---------------------------------------------------------------------------
  // Procedural Reverse-Placement Generator (Level 8+)
  // ---------------------------------------------------------------------------

  static const int _maxGenerationAttempts = 80;
  static const int _strictAttemptBudget = 30;
  static const int _moderateAttemptBudget = 60;
  static const int _fallbackMaxOpening = 4;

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

    final minDepth = totalCells >= 48 ? 5 : 4;
    final hasMechanics = deflectorCount > 0 || twinPairCount > 0;
    final minTraps = hasMechanics ? 2 : 0;

    final chosen = _searchBestCandidate(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      targetCount: targetCount,
      deflectorCount: deflectorCount,
      twinPairCount: twinPairCount,
      keyLockPairs: keyLockPairs,
      pivotCount: pivotCount,
      baseSeed: baseSeed,
      strictMaxOpening: 2,
      minDepth: minDepth,
      minTraps: minTraps,
    );

    return _finalizeLevel(
      LevelData(
        levelNumber: chosen.levelNumber,
        rows: chosen.rows,
        cols: chosen.cols,
        arrows: chosen.arrows,
        deflectors: chosen.deflectors,
        toggleGates: chosen.toggleGates,
        initialGateState: chosen.initialGateState,
        isHandcrafted: false,
        title: title,
      ),
    );
  }

  LevelData _generateProceduralLevel(int levelNumber) {
    final (rows, cols) = dimensionsForLevel(levelNumber);
    final totalCells = rows * cols;
    final boss = isBossLevelNumber(levelNumber);

    final density = (0.56 + min(0.18, (levelNumber - 8) * 0.01))
        .clamp(0.56, boss ? 0.72 : 0.74);
    final targetCount = max(boss ? 24 : 14, (totalCells * density).round());

    final deflectorCount =
        boss ? max(2, _deflectorCount(levelNumber)) : _deflectorCount(levelNumber);
    final fragileMirrorCount = _fragileMirrorCount(levelNumber);
    final toggleGateCount = _toggleGateCount(levelNumber);
    final twinPairCount =
        boss ? max(1, _twinPairCount(levelNumber)) : _twinPairCount(levelNumber);
    final keyLockPairs =
        boss ? max(1, _keyLockPairCount(levelNumber)) : _keyLockPairCount(levelNumber);
    final pivotCount =
        boss ? max(2, _pivotCount(levelNumber)) : _pivotCount(levelNumber);

    final hasMechanics = deflectorCount > 0 || twinPairCount > 0;
    final raw = _searchBestCandidate(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      targetCount: targetCount,
      deflectorCount: deflectorCount,
      fragileMirrorCount: fragileMirrorCount,
      toggleGateCount: toggleGateCount,
      twinPairCount: twinPairCount,
      keyLockPairs: keyLockPairs,
      pivotCount: pivotCount,
      baseSeed: levelNumber * 7919,
      strictMaxOpening: maxOpeningMovesForLevel(levelNumber),
      minDepth: minDependencyDepthForLevel(levelNumber),
      minTraps: minTrapCountForLevel(levelNumber, hasMechanics: hasMechanics),
    );
    return boss ? raw.copyWith(isBossLevel: true, title: 'Master Stage') : raw;
  }

  /// Bounded retry loop (max 80 attempts) with progressive rule relaxation:
  /// - Attempts 1–30 (Strict): exact target openingMoves, dependencyDepth, traps.
  /// - Attempts 31–60 (Moderate): openingMoves + 1, dependencyDepth - 1, traps.
  /// - Attempts 61–80 (Fast Fallback): any verified-solvable board with
  ///   openingMoves <= 4, returning the highest-scoring bestCandidate seen.
  LevelData _searchBestCandidate({
    required int levelNumber,
    required int rows,
    required int cols,
    required int targetCount,
    required int deflectorCount,
    int fragileMirrorCount = 0,
    int toggleGateCount = 0,
    required int twinPairCount,
    required int keyLockPairs,
    required int pivotCount,
    required int baseSeed,
    required int strictMaxOpening,
    required int minDepth,
    required int minTraps,
  }) {
    LevelData? bestCandidate;
    var bestScore = -10000000;

    for (var attempt = 0; attempt < _maxGenerationAttempts; attempt++) {
      final attemptRng = Random(baseSeed ^ (attempt * 104729 + 17));
      final isStrict = attempt < _strictAttemptBudget;
      final isModerate =
          attempt >= _strictAttemptBudget && attempt < _moderateAttemptBudget;

      final targetMaxOpening = isStrict
          ? strictMaxOpening
          : isModerate
              ? strictMaxOpening + 1
              : _fallbackMaxOpening;
      final targetMinDepth = isStrict
          ? minDepth
          : isModerate
              ? max(1, minDepth - 1)
              : 0;
      final targetMinTraps = isStrict || isModerate ? minTraps : 0;

      final candidate = _buildReversePlacedLevel(
        levelNumber: levelNumber,
        rows: rows,
        cols: cols,
        targetCount: targetCount,
        deflectorCount: deflectorCount,
        fragileMirrorCount: fragileMirrorCount,
        toggleGateCount: toggleGateCount,
        twinPairCount: twinPairCount,
        keyLockPairs: keyLockPairs,
        pivotCount: pivotCount,
        maxOpeningTarget: targetMaxOpening,
        rng: attemptRng,
      );

      if (candidate == null) continue;

      final metrics = evaluateLevel(candidate);
      if (!metrics.isSolvable) continue;

      final score = _scoreCandidate(
        metrics: metrics,
        maxOpening: strictMaxOpening,
        minDepth: minDepth,
        minTraps: minTraps,
      );
      if (score > bestScore) {
        bestScore = score;
        bestCandidate = candidate;
      }

      final meetsTier = isStrict || isModerate
          ? _meetsQualityRules(
              metrics: metrics,
              maxOpening: targetMaxOpening,
              minDepth: targetMinDepth,
              minTraps: targetMinTraps,
            )
          : metrics.openingMoves >= 1 &&
              metrics.openingMoves <= _fallbackMaxOpening;

      if (meetsTier) {
        final chosen = (!isStrict && !isModerate && bestCandidate != null)
            ? bestCandidate
            : candidate;
        if (kDebugMode) {
          debugPrint(
            'Level $levelNumber generated in ${attempt + 1} attempts '
            '(fallback: ${!isStrict})',
          );
        }
        return chosen;
      }
    }

    if (bestCandidate != null) {
      if (kDebugMode) {
        debugPrint(
          'Level $levelNumber generated in $_maxGenerationAttempts attempts '
          '(fallback: true)',
        );
      }
      return bestCandidate;
    }

    // Safe guaranteed-solvable fallback preserving vertical layout & core mechanics.
    if (kDebugMode) {
      debugPrint(
        'Level $levelNumber generated in $_maxGenerationAttempts attempts '
        '(fallback: true, emergency)',
      );
    }
    final fallbackRng = Random(baseSeed ^ 31337);
    return _buildReversePlacedLevel(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      targetCount: max(12, (rows * cols * 0.48).round()),
      deflectorCount: min(1, deflectorCount),
      twinPairCount: min(1, twinPairCount),
      keyLockPairs: 0,
      pivotCount: min(1, pivotCount),
      maxOpeningTarget: strictMaxOpening,
      rng: fallbackRng,
    )!;
  }

  int _deflectorCount(int levelNumber) {
    if (levelNumber < 5) return 0;
    if (levelNumber < 10) return 1;
    if (levelNumber < 16) return 2;
    return 3;
  }

  int _fragileMirrorCount(int levelNumber) {
    if (levelNumber < 12) return 0;
    if (levelNumber < 20) return 1;
    return 2;
  }

  int _toggleGateCount(int levelNumber) {
    if (levelNumber < 16) return 0;
    if (levelNumber < 26) return 1;
    return 2;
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
    int fragileMirrorCount = 0,
    int toggleGateCount = 0,
    required int twinPairCount,
    required int keyLockPairs,
    required int pivotCount,
    required int maxOpeningTarget,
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
    final maxTries = min(rows * cols * 6, 140);

    // Seed first arrow near center with a long inward/bounced ray.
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
        .where((d) => _isBouncedRayFree(
              seedCell.row,
              seedCell.col,
              d,
              rows,
              cols,
              occupied,
              deflectorMap,
            ))
        .toList();
    final d0 = seedDirs.isNotEmpty
        ? _chooseDirection(
            seedCell.row,
            seedCell.col,
            seedDirs,
            placed,
            rows,
            cols,
            occupied,
            deflectorMap,
            rng,
          )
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

    // 2. Reverse-place arrows in dependency-chaining order:
    // prioritize cells that block currently-open arrows and cells sitting
    // after mirror bounces so boards naturally yield deep chains, tight
    // opening bottlenecks, and genuine Mirror Traps.
    var consecutiveMisses = 0;
    while (placed.length < targetCount && consecutiveMisses < maxTries) {
      final cell = _pickCandidateCell(
        rows,
        cols,
        occupied,
        placed,
        deflectorMap,
        rng,
      );
      if (cell == null) break;

      final validDirs = <Direction>[];
      for (final dir in Direction.values) {
        if (_isBouncedRayFree(
          cell.row,
          cell.col,
          dir,
          rows,
          cols,
          occupied,
          deflectorMap,
        )) {
          validDirs.add(dir);
        }
      }

      if (validDirs.isEmpty) {
        consecutiveMisses++;
        continue;
      }

      // Avoid creating permanent un-blockable edge exits until near the end
      // of placement so opening bottlenecks stay tightly at 1-2 moves.
      final blockableDirs = validDirs
          .where((d) =>
              _analyzeRaySpace(
                cell.row,
                cell.col,
                d,
                rows,
                cols,
                occupied,
                deflectorMap,
              ).$1 >=
              1)
          .toList();
      if (blockableDirs.isEmpty &&
          placed.length < targetCount - maxOpeningTarget &&
          consecutiveMisses < 3) {
        consecutiveMisses++;
        continue;
      }

      final candidateDirs =
          blockableDirs.isNotEmpty ? blockableDirs : validDirs;

      final dir = _chooseDirection(
        cell.row,
        cell.col,
        candidateDirs,
        placed,
        rows,
        cols,
        occupied,
        deflectorMap,
        rng,
      );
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
    final indexById = {for (var i = 0; i < arrows.length; i++) arrows[i].id: i};

    // 3. Assign Key/Lock pairs along the reverse-placement chain:
    // Locked arrows deeper (lower index), Key arrows shallower (higher index).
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

        // Bias keys slightly toward blocked arrows rather than free turn-1 taps.
        final probe = BoardEngine(
          rows: rows,
          cols: cols,
          initialArrows: arrows,
          initialDeflectors: deflectors,
        );
        final blockedKeys = keyCandidates
            .where((i) => !probe.isPathClear(arrows[i]))
            .toList();
        final keyPool = blockedKeys.isNotEmpty ? blockedKeys : keyCandidates;

        final lockIdx = lockCandidates[rng.nextInt(lockCandidates.length)];
        final keyIdx = keyPool[rng.nextInt(keyPool.length)];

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

    // 4. Assign Twin Arrow pairs, prioritizing Twin Traps:
    // pair one currently-open arrow (looks free!) with a deeper blocked or
    // locked arrow so tapping blindly fails.
    if (twinPairCount > 0 && arrows.length >= 8) {
      var assignedTwins = 0;
      for (var attempt = 0;
          attempt < twinPairCount * 12 && assignedTwins < twinPairCount;
          attempt++) {
        final probe = BoardEngine(
          rows: rows,
          cols: cols,
          initialArrows: arrows,
          initialDeflectors: deflectors,
        );
        final openPool = <int>[];
        final blockedPool = <int>[];
        final allPool = <int>[];

        for (var i = 0; i < arrows.length; i++) {
          if (assignedIndices.contains(i)) continue;
          allPool.add(i);
          if (probe.isPathClear(arrows[i])) {
            openPool.add(i);
          } else {
            blockedPool.add(i);
          }
        }
        if (allPool.length < 2) break;

        int idxA;
        int idxB;
        if (openPool.isNotEmpty && blockedPool.isNotEmpty) {
          idxA = openPool[rng.nextInt(openPool.length)];
          // Prefer a blocked partner that is not too deep (high index first)
          // so the pair remains cleanly solvable.
          blockedPool.sort((a, b) => b.compareTo(a));
          idxB = blockedPool[rng.nextInt(min(blockedPool.length, 8))];
        } else {
          allPool.sort((a, b) => b.compareTo(a));
          idxA = allPool[rng.nextInt(min(allPool.length, 6))];
          final otherPool = allPool.where((i) => i != idxA).toList();
          idxB = otherPool[rng.nextInt(min(otherPool.length, 6))];
        }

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

    // 5. Assign Pivot arrows, prioritizing currently-open arrows (to tighten
    // the opening bottleneck to 1–2 moves without harming solvability) and
    // filling remaining pivot budget with mid-chain blockers.
    if (pivotCount > 0 && arrows.length >= 8) {
      final probe = BoardEngine(
        rows: rows,
        cols: cols,
        initialArrows: arrows,
        initialDeflectors: deflectors,
      );
      final openEscapable = probe
          .findEscapableMoves()
          .map((a) => indexById[a.id]!)
          .where((i) => !assignedIndices.contains(i))
          .toList()
        ..shuffle(rng);

      final otherCandidates = <int>[];
      for (var i = 0; i < arrows.length; i++) {
        if (!assignedIndices.contains(i) && !openEscapable.contains(i)) {
          otherCandidates.add(i);
        }
      }
      otherCandidates.shuffle(rng);

      // Keep at least 1–2 open moves so turn 1 always has a direct escape.
      final excessOpen = max(0, openEscapable.length - maxOpeningTarget);
      final prioritized = <int>[
        ...openEscapable.take(excessOpen),
        ...otherCandidates,
        ...openEscapable.skip(excessOpen),
      ];

      var added = 0;
      final isBoss = isBossLevelNumber(levelNumber);
      for (final idx in prioritized) {
        // On Boss levels, allow converting excess open arrows beyond
        // maxOpeningTarget into blocked pivots so the opening bottleneck stays
        // tightly at 1-2 moves even on larger 8x11 / 8x12 grids.
        final mustTighten = isBoss &&
            added < excessOpen &&
            openEscapable.contains(idx);
        if (added >= pivotCount && !mustTighten) break;
        final original = arrows[idx];

        // Choose a rotated direction that is actually blocked on turn 1 so the
        // pivot requires deliberate inspection & rotation.
        final blockedRotations = <Direction>[];
        var rot = original.direction;
        for (var t = 1; t <= 3; t++) {
          rot = rot.rotatedClockwise;
          if (!probe.isPathClear(original, directionOverride: rot)) {
            blockedRotations.add(rot);
          }
        }
        if (blockedRotations.isEmpty && mustTighten) continue;
        final targetDir = blockedRotations.isNotEmpty
            ? blockedRotations[rng.nextInt(blockedRotations.length)]
            : original.direction.rotatedClockwise;

        arrows[idx] = original.copyWith(
          type: ArrowType.pivot,
          direction: targetDir,
        );
        assignedIndices.add(idx);
        added++;
      }
    }

    // 6. Upgrade selected mirrors to fragile (one-time) mirrors, verifying
    // solvability as the solver consumes each fragile mirror on first bounce.
    if (fragileMirrorCount > 0 && deflectors.isNotEmpty) {
      final candidateMirrorIdxs = List<int>.generate(deflectors.length, (i) => i)
        ..shuffle(rng);
      var fragileAdded = 0;
      for (final mIdx in candidateMirrorIdxs) {
        if (fragileAdded >= fragileMirrorCount) break;
        final backup = deflectors[mIdx];
        deflectors[mIdx] = backup.copyWith(isFragile: true);
        final check = BoardEngine(
          rows: rows,
          cols: cols,
          initialArrows: arrows,
          initialDeflectors: deflectors,
        );
        if (check.isSolvable()) {
          fragileAdded++;
        } else {
          deflectors[mIdx] = backup;
        }
      }
    }

    // 7. Optionally place Linked Toggle Gates (Blue / Amber) on empty lane
    // cells paired with Toggle Arrows, verified solvable without deadlocks.
    final toggleGates = <ToggleGateEntity>[];
    var initialGateState = const ToggleGateState(blueOpen: false, amberOpen: true);
    if (toggleGateCount > 0 && arrows.length >= 10) {
      final emptyCells = <GridCell>[];
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          if (!occupied[r][c]) {
            emptyCells.add(GridCell(r, c));
          }
        }
      }
      emptyCells.shuffle(rng);

      // Prefer a plain unassigned escapable arrow as the toggle trigger so
      // players immediately see a blue/amber dot arrow to open the gate.
      final probe = BoardEngine(
        rows: rows,
        cols: cols,
        initialArrows: arrows,
        initialDeflectors: deflectors,
      );
      final openArrows = probe
          .findEscapableMoves()
          .map((a) => indexById[a.id]!)
          .where((i) => !assignedIndices.contains(i) && !arrows[i].isTwin)
          .toList()
        ..shuffle(rng);

      if (emptyCells.isNotEmpty && openArrows.isNotEmpty) {
        final gateCell = emptyCells.first;
        final triggerIdx = openArrows.first;
        final backupArrow = arrows[triggerIdx];

        final gate = ToggleGateEntity(
          id: 'g${levelNumber}_0',
          row: gateCell.row,
          col: gateCell.col,
          group: ToggleGroup.blue,
        );
        toggleGates.add(gate);
        arrows[triggerIdx] = backupArrow.copyWith(toggleGroup: ToggleGroup.blue);

        final check = BoardEngine(
          rows: rows,
          cols: cols,
          initialArrows: arrows,
          initialDeflectors: deflectors,
          initialToggleGates: toggleGates,
          initialGateState: initialGateState,
        );
        if (check.isSolvable()) {
          assignedIndices.add(triggerIdx);
          // Optional amber counter-gate if requested & solvable.
          if (toggleGateCount >= 2 && emptyCells.length >= 2) {
            final amberCell = emptyCells[1];
            final amberGate = ToggleGateEntity(
              id: 'g${levelNumber}_1',
              row: amberCell.row,
              col: amberCell.col,
              group: ToggleGroup.amber,
            );
            toggleGates.add(amberGate);
            final check2 = BoardEngine(
              rows: rows,
              cols: cols,
              initialArrows: arrows,
              initialDeflectors: deflectors,
              initialToggleGates: toggleGates,
              initialGateState: initialGateState,
            );
            if (!check2.isSolvable()) {
              toggleGates.removeLast();
            }
          }
        } else {
          toggleGates.clear();
          arrows[triggerIdx] = backupArrow;
        }
      }
    }

    return LevelData(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      arrows: arrows,
      deflectors: deflectors,
      toggleGates: toggleGates,
      initialGateState: initialGateState,
      isBossLevel: isBossLevelNumber(levelNumber),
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
    final openBlockerCells = <GridCell>{};
    final mirrorTrapCells = <GridCell>{};
    final anyBlockerCells = <GridCell>{};
    final openHitCounts = <GridCell, int>{};
    final emptyCells = <GridCell>[];

    // Single pass over already-placed arrows: track cells inside currently-
    // unblocked rays (to tighten the opening bottleneck and deepen chains),
    // how many open arrows each cell can choke, and post-bounce cells that
    // create intentional Mirror Traps.
    for (final a in placed) {
      var dir = a.direction;
      var r = a.row + dir.dRow;
      var c = a.col + dir.dCol;
      var bounced = false;
      var hitBlocker = false;
      final visited = <int>{};
      final rayEmpty = <(GridCell, bool)>[];
      final maxSteps = rows * cols * 2;

      for (var s = 0; s < maxSteps && r >= 0 && r < rows && c >= 0 && c < cols; s++) {
        final key = ((r * cols + c) << 2) | dir.index;
        if (!visited.add(key)) break;
        final cell = GridCell(r, c);
        final defl = deflectors[cell];
        if (defl != null) {
          dir = defl.orientation.reflect(dir);
          bounced = true;
          r += dir.dRow;
          c += dir.dCol;
          continue;
        }
        if (occupied[r][c]) {
          hitBlocker = true;
          break;
        }
        rayEmpty.add((cell, bounced));
        r += dir.dRow;
        c += dir.dCol;
      }

      for (final (cell, afterBounce) in rayEmpty) {
        anyBlockerCells.add(cell);
        if (!hitBlocker) {
          openBlockerCells.add(cell);
          openHitCounts[cell] = (openHitCounts[cell] ?? 0) + 1;
          if (afterBounce) {
            mirrorTrapCells.add(cell);
          }
        }
      }
    }

    final mirrorPool = <GridCell>[];
    final openPool = <GridCell>[];
    final anyPool = <GridCell>[];

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (occupied[r][c]) continue;
        final cell = GridCell(r, c);
        if (!_hasAnyEmptyBouncedRay(r, c, rows, cols, occupied, deflectors)) {
          continue;
        }
        emptyCells.add(cell);
        if (mirrorTrapCells.contains(cell)) mirrorPool.add(cell);
        if (openBlockerCells.contains(cell)) openPool.add(cell);
        if (anyBlockerCells.contains(cell)) anyPool.add(cell);
      }
    }

    if (emptyCells.isEmpty) return null;

    // Prefer cells that choke multiple currently-open arrows at once, keeping
    // the opening bottleneck strictly at 1-2 moves even on large boards.
    GridCell pickBestOpen(List<GridCell> pool) {
      if (pool.length == 1) return pool.first;
      pool.sort((a, b) => (openHitCounts[b] ?? 0).compareTo(openHitCounts[a] ?? 0));
      final topCount = openHitCounts[pool.first] ?? 0;
      final top = pool.where((c) => (openHitCounts[c] ?? 0) >= max(1, topCount - 1)).toList();
      return top[rng.nextInt(top.length)];
    }

    final roll = rng.nextDouble();
    if (mirrorPool.isNotEmpty && roll < 0.35) {
      return pickBestOpen(mirrorPool);
    }
    if (openPool.isNotEmpty && roll < 0.94) {
      return pickBestOpen(openPool);
    }
    if (anyPool.isNotEmpty && roll < 0.98) {
      return anyPool[rng.nextInt(anyPool.length)];
    }
    return emptyCells[rng.nextInt(emptyCells.length)];
  }

  Direction _chooseDirection(
    int row,
    int col,
    List<Direction> validDirs,
    List<ArrowEntity> placed,
    int rows,
    int cols,
    List<List<bool>> occupied,
    Map<GridCell, DeflectorEntity> deflectors,
    Random rng,
  ) {
    if (validDirs.length == 1) return validDirs.first;

    // Score each valid direction so arrows point through mirrors and across
    // empty interior cells (blockable later) rather than immediately exiting
    // an adjacent edge as a permanent free opening move.
    final scored = <(Direction dir, int score)>[];
    for (final dir in validDirs) {
      final (emptyAhead, hitsMirror) =
          _analyzeRaySpace(row, col, dir, rows, cols, occupied, deflectors);
      var score = min(emptyAhead, 6) * 2;
      if (hitsMirror && emptyAhead >= 1) score += 8;
      if (emptyAhead == 0) score -= 12;
      if (placed.isNotEmpty && dir != placed.last.direction) score += 2;
      scored.add((dir, score));
    }

    scored.sort((a, b) => b.$2.compareTo(a.$2));
    final bestScore = scored.first.$2;
    final top = scored.where((e) => e.$2 >= bestScore - 3).toList();
    return top[rng.nextInt(top.length)].$1;
  }

  (int emptyAhead, bool hitsMirror) _analyzeRaySpace(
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
    var emptyCount = 0;
    var hitsMirror = false;
    final visited = <int>{};
    final maxSteps = rows * cols * 4 + 8;

    for (var s = 0; s < maxSteps; s++) {
      if (r < 0 || r >= rows || c < 0 || c >= cols) break;
      final key = ((r * cols + c) << 2) | dir.index;
      if (!visited.add(key)) break;

      final defl = deflectors[GridCell(r, c)];
      if (defl != null) {
        hitsMirror = true;
        dir = defl.orientation.reflect(dir);
        r += dir.dRow;
        c += dir.dCol;
        continue;
      }

      if (occupied[r][c]) break;
      emptyCount++;
      r += dir.dRow;
      c += dir.dCol;
    }

    return (emptyCount, hitsMirror);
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
