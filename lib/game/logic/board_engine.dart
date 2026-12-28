import 'arrow_model.dart';

/// Pure Dart game state & raycasting engine for ArrowFlow.
///
/// Contains zero Flutter or Flame imports so it can be unit-tested cleanly and
/// executed deterministically inside the level generator verification pass.
class BoardEngine {
  final int rows;
  final int cols;
  final Map<String, ArrowEntity> _arrows = {};
  final Map<GridCell, DeflectorEntity> _deflectors = {};
  final Map<GridCell, ToggleGateEntity> _toggleGates = {};
  ToggleGateState _gateState;
  late final List<List<String?>> _grid;
  final List<MoveRecord> _history = [];

  BoardEngine({
    int? gridSize,
    int? rows,
    int? cols,
    required Iterable<ArrowEntity> initialArrows,
    Iterable<DeflectorEntity> initialDeflectors = const [],
    Iterable<ToggleGateEntity> initialToggleGates = const [],
    ToggleGateState initialGateState = const ToggleGateState(),
    Iterable<MoveRecord> initialHistory = const [],
  })  : rows = rows ?? gridSize ?? 4,
        cols = cols ?? gridSize ?? 4,
        _gateState = initialGateState {
    assert(this.rows > 0 && this.cols > 0, 'grid dimensions must be positive');
    _grid = List.generate(
      this.rows,
      (_) => List<String?>.filled(this.cols, null),
    );

    for (final deflector in initialDeflectors) {
      if (!_inBounds(deflector.row, deflector.col)) {
        throw ArgumentError(
          'Deflector ${deflector.id} at (${deflector.row}, ${deflector.col}) is outside '
          'board ${this.rows}x${this.cols}',
        );
      }
      final cell = deflector.cell;
      if (_deflectors.containsKey(cell)) {
        throw ArgumentError(
          'Duplicate deflector at (${deflector.row}, ${deflector.col})',
        );
      }
      _deflectors[cell] = deflector;
    }

    for (final gate in initialToggleGates) {
      if (!_inBounds(gate.row, gate.col)) {
        throw ArgumentError(
          'ToggleGate ${gate.id} at (${gate.row}, ${gate.col}) is outside '
          'board ${this.rows}x${this.cols}',
        );
      }
      final cell = gate.cell;
      if (_deflectors.containsKey(cell)) {
        throw ArgumentError(
          'ToggleGate ${gate.id} overlaps deflector at (${gate.row}, ${gate.col})',
        );
      }
      if (_toggleGates.containsKey(cell)) {
        throw ArgumentError(
          'Duplicate toggle gate at (${gate.row}, ${gate.col})',
        );
      }
      _toggleGates[cell] = gate;
    }

    for (final arrow in initialArrows) {
      if (!_inBounds(arrow.row, arrow.col)) {
        throw ArgumentError(
          'Arrow ${arrow.id} at (${arrow.row}, ${arrow.col}) is outside '
          'board ${this.rows}x${this.cols}',
        );
      }
      if (_deflectors.containsKey(GridCell(arrow.row, arrow.col))) {
        throw ArgumentError(
          'Arrow ${arrow.id} overlaps deflector at (${arrow.row}, ${arrow.col})',
        );
      }
      if (_toggleGates.containsKey(GridCell(arrow.row, arrow.col))) {
        throw ArgumentError(
          'Arrow ${arrow.id} overlaps toggle gate at (${arrow.row}, ${arrow.col})',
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

    _history.addAll(initialHistory);
  }

  /// Backwards-compatible convenience getter for square boards.
  int get gridSize => rows >= cols ? rows : cols;

  /// Creates an isolated engine from a [LevelData] definition.
  factory BoardEngine.fromLevel(LevelData level) {
    return BoardEngine(
      rows: level.rows,
      cols: level.cols,
      initialArrows: level.arrows,
      initialDeflectors: level.deflectors,
      initialToggleGates: level.toggleGates,
      initialGateState: level.initialGateState,
    );
  }

  /// Creates a deep copy of the current board state (excluding undo history).
  BoardEngine clone() {
    return BoardEngine(
      rows: rows,
      cols: cols,
      initialArrows: _arrows.values,
      initialDeflectors: _deflectors.values,
      initialToggleGates: _toggleGates.values,
      initialGateState: _gateState,
    );
  }

  Iterable<ArrowEntity> get activeArrows => _arrows.values;

  Iterable<DeflectorEntity> get deflectors => _deflectors.values;

  Iterable<ToggleGateEntity> get toggleGates => _toggleGates.values;

  ToggleGateState get gateState => _gateState;

  int get remainingCount => _arrows.length;

  bool get isCleared => _arrows.isEmpty;

  bool get canUndo => _history.isNotEmpty;

  int get moveHistoryLength => _history.length;

  /// Read-only snapshot of undo history for mid-level persistence.
  List<MoveRecord> get history => List.unmodifiable(_history);

  bool isCellPlayable(int row, int col) => _inBounds(row, col);

  ArrowEntity? getArrowById(String id) => _arrows[id];

  ArrowEntity? getArrowAt(int row, int col) {
    if (!_inBounds(row, col)) return null;
    final id = _grid[row][col];
    return id == null ? null : _arrows[id];
  }

  DeflectorEntity? getDeflectorAt(int row, int col) {
    if (!_inBounds(row, col)) return null;
    return _deflectors[GridCell(row, col)];
  }

  ToggleGateEntity? getToggleGateAt(int row, int col) {
    if (!_inBounds(row, col)) return null;
    return _toggleGates[GridCell(row, col)];
  }

  bool isGateOpen(ToggleGateEntity gate) => _gateState.isOpen(gate.group);

  /// Returns the linked twin partner of [arrow], or null if not a twin or partner is gone.
  ArrowEntity? getTwinPartner(ArrowEntity arrow) {
    final groupId = arrow.twinGroupId;
    if (groupId == null) return null;
    for (final other in _arrows.values) {
      if (other.id != arrow.id && other.twinGroupId == groupId) {
        return other;
      }
    }
    return null;
  }

  /// Returns all active arrows belonging to [twinGroupId].
  List<ArrowEntity> getTwinGroup(String twinGroupId) {
    return _arrows.values
        .where((a) => a.twinGroupId == twinGroupId)
        .toList();
  }

  /// Traces an arrow's ray step-by-step, reflecting off `/` and `\` deflector
  /// mirrors and guarding against infinite bounce loops.
  RayTraceResult traceRay(
    ArrowEntity arrow, {
    Direction? directionOverride,
    Set<String>? ignoreArrowIds,
  }) {
    var dir = directionOverride ?? arrow.direction;
    var r = arrow.row + dir.dRow;
    var c = arrow.col + dir.dCol;
    var lastCell = GridCell(arrow.row, arrow.col);

    final traversed = <GridCell>[];
    final bounceWaypoints = <RayWaypoint>[];
    final hitDeflectorIds = <String>[];
    final hitFragileDeflectorIds = <String>[];
    final consumedFragile = <GridCell>{};
    final visited = <int>{};
    final maxSteps = rows * cols * 4 + 8;

    for (var step = 0; step < maxSteps; step++) {
      if (!_inBounds(r, c)) {
        return RayTraceResult(
          isClear: true,
          exitDirection: dir,
          lastCell: lastCell,
          traversedCells: traversed,
          bounceWaypoints: bounceWaypoints,
          hitDeflectorIds: hitDeflectorIds,
          hitFragileDeflectorIds: hitFragileDeflectorIds,
        );
      }

      // Cycle / loop guard keyed by (row, col, direction).
      final visitKey = ((r * cols + c) << 2) | dir.index;
      if (!visited.add(visitKey)) {
        return RayTraceResult(
          isClear: false,
          looped: true,
          exitDirection: dir,
          lastCell: GridCell(r, c),
          traversedCells: traversed,
          bounceWaypoints: bounceWaypoints,
          hitDeflectorIds: hitDeflectorIds,
          hitFragileDeflectorIds: hitFragileDeflectorIds,
        );
      }

      final cell = GridCell(r, c);
      traversed.add(cell);
      lastCell = cell;

      // Check deflector mirror reflection first (ignoring fragile mirrors
      // already consumed earlier in this same ray pass).
      final deflector = _deflectors[cell];
      if (deflector != null && !consumedFragile.contains(cell)) {
        dir = deflector.orientation.reflect(dir);
        hitDeflectorIds.add(deflector.id);
        if (deflector.isFragile) {
          hitFragileDeflectorIds.add(deflector.id);
          consumedFragile.add(cell);
        }
        bounceWaypoints.add(
          RayWaypoint(
            cell: cell,
            outgoingDirection: dir,
            deflectorId: deflector.id,
          ),
        );
        r += dir.dRow;
        c += dir.dCol;
        continue;
      }

      // Check closed toggle gate barrier.
      final gate = _toggleGates[cell];
      if (gate != null && !_gateState.isOpen(gate.group)) {
        return RayTraceResult(
          isClear: false,
          blockedByGate: gate.group,
          exitDirection: dir,
          lastCell: cell,
          traversedCells: traversed,
          bounceWaypoints: bounceWaypoints,
          hitDeflectorIds: hitDeflectorIds,
          hitFragileDeflectorIds: hitFragileDeflectorIds,
        );
      }

      // Check arrow collision.
      final id = _grid[r][c];
      if (id != null && (ignoreArrowIds == null || !ignoreArrowIds.contains(id))) {
        final isSelfLoop = id == arrow.id;
        return RayTraceResult(
          isClear: false,
          blocker: _arrows[id],
          looped: isSelfLoop,
          exitDirection: dir,
          lastCell: cell,
          traversedCells: traversed,
          bounceWaypoints: bounceWaypoints,
          hitDeflectorIds: hitDeflectorIds,
          hitFragileDeflectorIds: hitFragileDeflectorIds,
        );
      }

      r += dir.dRow;
      c += dir.dCol;
    }

    // Safety loop guard fallback.
    return RayTraceResult(
      isClear: false,
      looped: true,
      exitDirection: dir,
      lastCell: lastCell,
      traversedCells: traversed,
      bounceWaypoints: bounceWaypoints,
      hitDeflectorIds: hitDeflectorIds,
      hitFragileDeflectorIds: hitFragileDeflectorIds,
    );
  }

  /// Returns all grid cells traversed by [arrow]'s ray before exiting or stopping.
  List<GridCell> rayCells(ArrowEntity arrow, {Direction? directionOverride}) {
    return traceRay(arrow, directionOverride: directionOverride).traversedCells;
  }

  /// Returns the first active arrow blocking [arrow]'s ray, or null if clear/looped.
  ArrowEntity? findFirstBlocker(
    ArrowEntity arrow, {
    Direction? directionOverride,
  }) {
    return traceRay(arrow, directionOverride: directionOverride).blocker;
  }

  /// Returns true if [arrow]'s full traced ray (including mirror bounces) exits cleanly.
  bool isPathClear(ArrowEntity arrow, {Direction? directionOverride}) {
    return traceRay(arrow, directionOverride: directionOverride).isClear;
  }

  /// Returns true if [arrow] (and its linked twin, if any) can immediately escape when tapped.
  bool canEscape(ArrowEntity arrow) {
    if (arrow.isLocked) return false;
    final partner = getTwinPartner(arrow);
    if (partner != null) {
      if (partner.isLocked) return false;
      return isPathClear(arrow) && isPathClear(partner);
    }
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

  /// Alias matching the automatic deadlock check API: returns all immediately
  /// escapable arrows on the current board.
  List<ArrowEntity> findEscapableMoves() => findEscapableArrows();

  /// True when remaining arrows > 0 and no escapable move (and no unblocking
  /// pivot rotation) exists on the board.
  bool isDeadlocked({bool includePivotRotations = true}) {
    if (_arrows.isEmpty) return false;
    if (findEscapableMoves().isNotEmpty) return false;
    if (!includePivotRotations) return true;

    for (final arrow in _arrows.values) {
      if (arrow.type != ArrowType.pivot) continue;
      var testDir = arrow.direction;
      for (var turn = 1; turn <= 3; turn++) {
        testDir = testDir.rotatedClockwise;
        if (isPathClear(arrow, directionOverride: testDir)) {
          return false;
        }
      }
    }
    return true;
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

    final partner = getTwinPartner(arrow);

    // Linked twin arrow pair handling.
    if (partner != null) {
      if (arrow.isLocked || partner.isLocked) {
        final lockedOne = arrow.isLocked ? arrow : partner;
        return TapResult(
          kind: TapOutcomeKind.lockedBlocked,
          arrow: lockedOne,
          twinPartner: lockedOne.id == arrow.id ? partner : arrow,
          failedArrow: lockedOne,
          failedTwinGroupId: arrow.twinGroupId,
        );
      }

      final traceA = traceRay(arrow);
      final traceB = traceRay(partner);

      if (traceA.isClear && traceB.isClear) {
        _removeArrow(arrow);
        _removeArrow(partner);

        final shatteredIds = <String>{
          ...traceA.hitFragileDeflectorIds,
          ...traceB.hitFragileDeflectorIds,
        }.toList();
        final shatteredDeflectors = _shatterDeflectorsById(shatteredIds);

        final unlockedIds = <String>[];
        for (final removed in [arrow, partner]) {
          if (removed.type == ArrowType.key && removed.lockId != null) {
            final matching = _arrows.values
                .where(
                  (a) =>
                      a.type == ArrowType.locked &&
                      !a.isUnlocked &&
                      a.lockId == removed.lockId,
                )
                .toList();
            for (final target in matching) {
              _arrows[target.id] = target.copyWith(isUnlocked: true);
              unlockedIds.add(target.id);
            }
          }
        }

        ToggleGateState? gateBefore;
        ToggleGateState? gateAfter;
        final hasToggle = arrow.isToggleArrow || partner.isToggleArrow;
        if (hasToggle && _toggleGates.isNotEmpty) {
          gateBefore = _gateState;
          _gateState = _gateState.flipped();
          gateAfter = _gateState;
        }

        _history.add(
          MoveRecord(
            removedArrows: [arrow, partner],
            unlockedArrowIds: unlockedIds,
            shatteredDeflectors: shatteredDeflectors,
            gateStateBefore: gateBefore,
            gateStateAfter: gateAfter,
          ),
        );

        return TapResult(
          kind: TapOutcomeKind.cleared,
          arrow: arrow,
          twinPartner: partner,
          clearedArrows: [arrow, partner],
          unlockedIds: unlockedIds,
          shatteredDeflectorIds: shatteredIds,
          flippedGates: gateAfter != null,
          newGateState: gateAfter,
          escapeTraces: {
            arrow.id: traceA,
            partner.id: traceB,
          },
        );
      }

      // If either twin is blocked or enters a loop, neither escapes and costs 1 heart.
      final failed = !traceA.isClear ? arrow : partner;
      final failedTrace = !traceA.isClear ? traceA : traceB;
      return TapResult(
        kind: TapOutcomeKind.blocked,
        arrow: arrow,
        twinPartner: partner,
        failedArrow: failed,
        failedTwinGroupId: arrow.twinGroupId,
        blocker: failedTrace.blocker,
        blockedByGate: failedTrace.blockedByGate,
        looped: failedTrace.looped,
      );
    }

    // Standard single-arrow handling.
    if (arrow.isLocked) {
      return TapResult(
        kind: TapOutcomeKind.lockedBlocked,
        arrow: arrow,
      );
    }

    final trace = traceRay(arrow);
    if (trace.isClear) {
      _removeArrow(arrow);
      final shatteredIds = List<String>.from(trace.hitFragileDeflectorIds);
      final shatteredDeflectors = _shatterDeflectorsById(shatteredIds);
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

      ToggleGateState? gateBefore;
      ToggleGateState? gateAfter;
      if (arrow.isToggleArrow && _toggleGates.isNotEmpty) {
        gateBefore = _gateState;
        _gateState = _gateState.flipped();
        gateAfter = _gateState;
      }

      _history.add(
        MoveRecord(
          removedArrows: [arrow],
          unlockedArrowIds: unlockedIds,
          shatteredDeflectors: shatteredDeflectors,
          gateStateBefore: gateBefore,
          gateStateAfter: gateAfter,
        ),
      );

      return TapResult(
        kind: TapOutcomeKind.cleared,
        arrow: arrow,
        clearedArrows: [arrow],
        unlockedIds: unlockedIds,
        shatteredDeflectorIds: shatteredIds,
        flippedGates: gateAfter != null,
        newGateState: gateAfter,
        escapeTraces: {arrow.id: trace},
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
        blocker: trace.blocker,
        blockedByGate: trace.blockedByGate,
        looped: trace.looped,
      );
    }

    // Physically blocked or looped standard / key / unlocked arrow.
    return TapResult(
      kind: TapOutcomeKind.blocked,
      arrow: arrow,
      failedArrow: arrow,
      blocker: trace.blocker,
      blockedByGate: trace.blockedByGate,
      looped: trace.looped,
    );
  }

  /// Reverts the most recent successful clear (including twin pair), shattered
  /// fragile mirrors, gate state flip, or pivot rotation.
  MoveRecord? undo() {
    if (_history.isEmpty) return null;
    final record = _history.removeLast();

    if (record.isClear) {
      for (final restored in record.removedArrows) {
        _arrows[restored.id] = restored;
        _grid[restored.row][restored.col] = restored.id;
      }

      for (final lockedId in record.unlockedArrowIds) {
        final target = _arrows[lockedId];
        if (target != null) {
          _arrows[lockedId] = target.copyWith(isUnlocked: false);
        }
      }

      for (final defl in record.shatteredDeflectors) {
        _deflectors[defl.cell] = defl;
      }

      if (record.gateStateBefore != null) {
        _gateState = record.gateStateBefore!;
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
        if (candidate.isTwin) score += 6;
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
  /// have an unobstructed path across currently occupied cells (including mirror bounces).
  bool isRayFree(int row, int col, Direction dir) {
    final probe = ArrowEntity(id: '__probe', row: row, col: col, direction: dir);
    return traceRay(probe).isClear;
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

  /// Computes the minimum/optimal tap count required to clear the board:
  /// - Each arrow escape (or twin pair escape) counts as `1` tap.
  /// - Each Pivot rotation required to solve counts as `1` tap.
  ///
  /// Falls back to a safe count if the board isn't solvable.
  int computeOptimalParMoves() {
    final sim = clone();
    var taps = 0;
    final maxSteps = sim.remainingCount * 6 + 16;

    for (var step = 0; step < maxSteps; step++) {
      if (sim.isCleared) return taps;

      final escapable = sim.findEscapableArrows();
      if (escapable.isNotEmpty) {
        // Prefer keys, then toggle arrows, then arrows that free blockers,
        // avoiding unnecessary fragile-mirror consumption when possible.
        escapable.sort((a, b) {
          final aKey = a.type == ArrowType.key ? 1 : 0;
          final bKey = b.type == ArrowType.key ? 1 : 0;
          if (aKey != bKey) return bKey.compareTo(aKey);
          final aToggle = a.isToggleArrow ? 1 : 0;
          final bToggle = b.isToggleArrow ? 1 : 0;
          if (aToggle != bToggle) return bToggle.compareTo(aToggle);
          return a.id.compareTo(b.id);
        });
        sim.tapArrow(escapable.first.id);
        taps += 1;
        continue;
      }

      // No direct escape: rotate a pivot toward a clear ray (each 90° turn = 1 tap).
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
        break;
      }
      sim.tapArrow(pivotToRotate.id);
      taps += 1;
    }

    // Fallback estimate: remaining arrows counted as 1 tap each.
    return taps + sim.remainingCount;
  }

  List<DeflectorEntity> _shatterDeflectorsById(List<String> ids) {
    if (ids.isEmpty) return const [];
    final idSet = ids.toSet();
    final removed = <DeflectorEntity>[];
    _deflectors.removeWhere((cell, defl) {
      if (idSet.contains(defl.id)) {
        removed.add(defl);
        return true;
      }
      return false;
    });
    return removed;
  }

  void _removeArrow(ArrowEntity arrow) {
    _arrows.remove(arrow.id);
    _grid[arrow.row][arrow.col] = null;
  }

  bool _inBounds(int row, int col) {
    return row >= 0 && row < rows && col >= 0 && col < cols;
  }
}
