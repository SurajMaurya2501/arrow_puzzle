import 'arrow_model.dart';

/// Pure Dart game state & raycasting engine for ArrowFlow.
///
/// Contains zero Flutter or Flame imports so it can be unit-tested cleanly and
/// executed deterministically inside the level generator verification pass.
class BoardEngine {
  final int gridSize;
  final Map<String, ArrowEntity> _arrows = {};
  late final List<List<String?>> _grid;
  final List<MoveRecord> _history = [];

  BoardEngine({
    required this.gridSize,
    required Iterable<ArrowEntity> initialArrows,
  }) : assert(gridSize > 0, 'gridSize must be positive') {
    _grid = List.generate(
      gridSize,
      (_) => List<String?>.filled(gridSize, null),
    );
    for (final arrow in initialArrows) {
      if (!_inBounds(arrow.row, arrow.col)) {
        throw ArgumentError(
          'Arrow ${arrow.id} at (${arrow.row}, ${arrow.col}) is outside '
          'gridSize $gridSize',
        );
      }
      if (_grid[arrow.row][arrow.col] != null) {
        throw ArgumentError(
          'Duplicate arrow at (${arrow.row}, ${arrow.col})',
        );
      }
      _arrows[arrow.id] = arrow;
      _grid[arrow.row][arrow.col] = arrow.id;
    }
  }

  /// Creates an isolated engine from a [LevelData] definition.
  factory BoardEngine.fromLevel(LevelData level) {
    return BoardEngine(
      gridSize: level.gridSize,
      initialArrows: level.arrows,
    );
  }

  /// Creates a deep copy of the current board state (excluding undo history).
  BoardEngine clone() {
    return BoardEngine(
      gridSize: gridSize,
      initialArrows: _arrows.values,
    );
  }

  Iterable<ArrowEntity> get activeArrows => _arrows.values;

  int get remainingCount => _arrows.length;

  bool get isCleared => _arrows.isEmpty;

  bool get canUndo => _history.isNotEmpty;

  int get moveHistoryLength => _history.length;

  ArrowEntity? getArrowById(String id) => _arrows[id];

  ArrowEntity? getArrowAt(int row, int col) {
    if (!_inBounds(row, col)) return null;
    final id = _grid[row][col];
    return id == null ? null : _arrows[id];
  }

  /// Returns all grid cells strictly between [arrow] and the board boundary
  /// along [directionOverride] (defaults to `arrow.direction`).
  List<GridCell> rayCells(ArrowEntity arrow, {Direction? directionOverride}) {
    final dir = directionOverride ?? arrow.direction;
    final cells = <GridCell>[];
    var r = arrow.row + dir.dRow;
    var c = arrow.col + dir.dCol;
    while (_inBounds(r, c)) {
      cells.add(GridCell(r, c));
      r += dir.dRow;
      c += dir.dCol;
    }
    return cells;
  }

  /// Returns the first active arrow blocking [arrow]'s ray, or null if clear.
  ArrowEntity? findFirstBlocker(
    ArrowEntity arrow, {
    Direction? directionOverride,
  }) {
    final dir = directionOverride ?? arrow.direction;
    var r = arrow.row + dir.dRow;
    var c = arrow.col + dir.dCol;
    while (_inBounds(r, c)) {
      final id = _grid[r][c];
      if (id != null) {
        return _arrows[id];
      }
      r += dir.dRow;
      c += dir.dCol;
    }
    return null;
  }

  /// Returns true if no active arrow lies along [arrow]'s straight ray to edge.
  bool isPathClear(ArrowEntity arrow, {Direction? directionOverride}) {
    return findFirstBlocker(arrow, directionOverride: directionOverride) ==
        null;
  }

  /// Returns true if [arrow] can immediately escape when tapped.
  bool canEscape(ArrowEntity arrow) {
    if (arrow.isLocked) return false;
    return isPathClear(arrow);
  }

  /// Returns all currently active arrows that can escape immediately.
  List<ArrowEntity> findEscapableArrows() {
    final result = <ArrowEntity>[];
    for (final arrow in _arrows.values) {
      if (canEscape(arrow)) {
        result.add(arrow);
      }
    }
    return result;
  }

  /// Finds matching Key arrow(s) for a given [lockId].
  List<ArrowEntity> findKeysForLock(int lockId) {
    return _arrows.values
        .where((a) => a.type == ArrowType.key && a.lockId == lockId)
        .toList();
  }

  /// Evaluates and applies a tap on arrow [id].
  TapResult tapArrow(String id) {
    final arrow = _arrows[id];
    if (arrow == null) {
      return const TapResult(kind: TapOutcomeKind.invalid);
    }

    // Locked arrows cannot escape until their matching key leaves.
    // We signal lockedBlocked so the UI can shake it and pulse the key
    // without unfairly punishing the player with a lost life.
    if (arrow.isLocked) {
      return TapResult(
        kind: TapOutcomeKind.lockedBlocked,
        arrow: arrow,
      );
    }

    // Clear path: remove arrow (works for standard, key, unlocked, and pivot).
    final blocker = findFirstBlocker(arrow);
    if (blocker == null) {
      _removeArrow(arrow);
      final unlockedIds = <String>[];

      if (arrow.type == ArrowType.key && arrow.lockId != null) {
        final matching = _arrows.values
            .where(
              (a) =>
                  a.type == ArrowType.locked &&
                  !a.isUnlocked &&
                  a.lockId == arrow.lockId,
            )
            .toList();
        for (final target in matching) {
          _arrows[target.id] = target.copyWith(isUnlocked: true);
          unlockedIds.add(target.id);
        }
      }

      _history.add(
        MoveRecord(
          removedArrow: arrow,
          unlockedArrowIds: unlockedIds,
        ),
      );

      return TapResult(
        kind: TapOutcomeKind.cleared,
        arrow: arrow,
        unlockedIds: unlockedIds,
      );
    }

    // Blocked pivot arrow: rotate 90° clockwise without losing a life.
    if (arrow.type == ArrowType.pivot) {
      final rotated = arrow.copyWith(
        direction: arrow.direction.rotatedClockwise,
      );
      _arrows[id] = rotated;
      _history.add(
        MoveRecord(
          rotatedBefore: arrow,
          rotatedAfter: rotated,
        ),
      );
      return TapResult(
        kind: TapOutcomeKind.rotated,
        arrow: arrow,
        updatedArrow: rotated,
        blocker: blocker,
      );
    }

    // Physically blocked standard / key / unlocked arrow.
    return TapResult(
      kind: TapOutcomeKind.blocked,
      arrow: arrow,
      blocker: blocker,
    );
  }

  /// Reverts the most recent successful clear or pivot rotation.
  MoveRecord? undo() {
    if (_history.isEmpty) return null;
    final record = _history.removeLast();

    if (record.isClear) {
      final restored = record.removedArrow!;
      _arrows[restored.id] = restored;
      _grid[restored.row][restored.col] = restored.id;

      for (final lockedId in record.unlockedArrowIds) {
        final target = _arrows[lockedId];
        if (target != null) {
          _arrows[lockedId] = target.copyWith(isUnlocked: false);
        }
      }
    } else if (record.isRotation) {
      final before = record.rotatedBefore!;
      _arrows[before.id] = before;
    }

    return record;
  }

  /// Suggests the highest-impact escapable arrow (or a pivot that can rotate
  /// into an open ray).
  HintSuggestion? findBestHint() {
    final escapable = findEscapableArrows();
    if (escapable.isNotEmpty) {
      ArrowEntity best = escapable.first;
      var bestScore = -1;

      for (final candidate in escapable) {
        var score = _countDirectlyFreedIfRemoved(candidate) * 10;
        if (candidate.type == ArrowType.key && candidate.lockId != null) {
          final lockedCount = _arrows.values
              .where(
                (a) =>
                    a.type == ArrowType.locked &&
                    !a.isUnlocked &&
                    a.lockId == candidate.lockId,
              )
              .length;
          score += lockedCount * 25;
        }
        if (score > bestScore) {
          bestScore = score;
          best = candidate;
        }
      }
      return HintSuggestion(arrow: best, requiresRotation: false);
    }

    // No direct escape available: look for a pivot that opens by rotating.
    for (final arrow in _arrows.values) {
      if (arrow.type != ArrowType.pivot) continue;
      var testDir = arrow.direction;
      for (var turn = 1; turn <= 3; turn++) {
        testDir = testDir.rotatedClockwise;
        if (isPathClear(arrow, directionOverride: testDir)) {
          return HintSuggestion(arrow: arrow, requiresRotation: true);
        }
      }
    }

    return null;
  }

  /// Verifies that the entire current board can be cleared to empty using
  /// [findEscapableArrows] and valid pivot rotations.
  ///
  /// When [includePivots] is false, verifies purely without rotating pivots.
  bool isSolvable({bool includePivots = true}) {
    final sim = clone();
    final maxSteps = sim.remainingCount * 6 + 16;

    for (var step = 0; step < maxSteps; step++) {
      if (sim.isCleared) return true;

      final escapable = sim.findEscapableArrows();
      if (escapable.isNotEmpty) {
        // Pick the highest-value arrow deterministically.
        escapable.sort((a, b) {
          final aKey = a.type == ArrowType.key ? 1 : 0;
          final bKey = b.type == ArrowType.key ? 1 : 0;
          if (aKey != bKey) return bKey.compareTo(aKey);
          return a.id.compareTo(b.id);
        });
        sim.tapArrow(escapable.first.id);
        continue;
      }

      if (!includePivots) return false;

      // Try rotating a pivot arrow to a clear ray.
      ArrowEntity? pivotToRotate;
      for (final arrow in sim._arrows.values) {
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
        return false;
      }
      sim.tapArrow(pivotToRotate.id);
    }

    return sim.isCleared;
  }

  /// Returns true if an arrow placed at ([row], [col]) pointing [dir] would
  /// have an unobstructed path across currently occupied cells.
  bool isRayFree(int row, int col, Direction dir) {
    var r = row + dir.dRow;
    var c = col + dir.dCol;
    while (_inBounds(r, c)) {
      if (_grid[r][c] != null) return false;
      r += dir.dRow;
      c += dir.dCol;
    }
    return true;
  }

  /// Counts how many currently blocked arrows would become unblocked if
  /// [candidate] were removed.
  int _countDirectlyFreedIfRemoved(ArrowEntity candidate) {
    var freed = 0;
    for (final other in _arrows.values) {
      if (other.id == candidate.id || other.isLocked) continue;
      final blocker = findFirstBlocker(other);
      if (blocker != null && blocker.id == candidate.id) {
        freed++;
      }
    }
    return freed;
  }

  void _removeArrow(ArrowEntity arrow) {
    _arrows.remove(arrow.id);
    _grid[arrow.row][arrow.col] = null;
  }

  bool _inBounds(int row, int col) {
    return row >= 0 && row < gridSize && col >= 0 && col < gridSize;
  }
}
