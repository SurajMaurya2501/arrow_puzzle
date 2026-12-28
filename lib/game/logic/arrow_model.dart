import 'dart:math' as math;

/// Cardinal arrow direction.
enum Direction {
  up,
  right,
  down,
  left;

  /// Row delta when moving one cell in this direction.
  int get dRow => switch (this) {
        Direction.up => -1,
        Direction.down => 1,
        Direction.left => 0,
        Direction.right => 0,
      };

  /// Column delta when moving one cell in this direction.
  int get dCol => switch (this) {
        Direction.up => 0,
        Direction.down => 0,
        Direction.left => -1,
        Direction.right => 1,
      };

  /// Clockwise angle in radians where 0 points right (+X).
  double get angleRadians => switch (this) {
        Direction.right => 0.0,
        Direction.down => math.pi / 2,
        Direction.left => math.pi,
        Direction.up => -math.pi / 2,
      };

  /// Next direction rotated 90 degrees clockwise.
  Direction get rotatedClockwise => switch (this) {
        Direction.up => Direction.right,
        Direction.right => Direction.down,
        Direction.down => Direction.left,
        Direction.left => Direction.up,
      };

  /// Previous direction rotated 90 degrees counter-clockwise.
  Direction get rotatedCounterClockwise => switch (this) {
        Direction.up => Direction.left,
        Direction.left => Direction.down,
        Direction.down => Direction.right,
        Direction.right => Direction.up,
      };

  /// Opposite cardinal direction.
  Direction get opposite => switch (this) {
        Direction.up => Direction.down,
        Direction.right => Direction.left,
        Direction.down => Direction.up,
        Direction.left => Direction.right,
      };

  /// Number of clockwise 90° turns needed to reach [target].
  int clockwiseTurnsTo(Direction target) {
    return (target.index - index) & 3;
  }
}

/// Functional type of an arrow tile.
enum ArrowType {
  /// Classic arrow: escapes when its ray to the edge is unobstructed.
  standard,

  /// Unlocks all matching [locked] arrows (same [lockId]) upon escaping.
  key,

  /// Cannot escape until its matching [key] arrow has escaped.
  locked,

  /// Marked with a center dot; rotates 90° clockwise if tapped while blocked
  /// without costing a life.
  pivot,
}

/// Orientation of a bumper/deflector mirror cell.
enum DeflectorOrientation {
  /// `/` mirror: right→up, left→down, up→right, down→left.
  slash,

  /// `\` mirror: right→down, left→up, up→left, down→right.
  backslash;

  /// Computes the reflected cardinal direction when a ray enters this mirror.
  Direction reflect(Direction incoming) {
    return switch (this) {
      DeflectorOrientation.slash => switch (incoming) {
          Direction.right => Direction.up,
          Direction.left => Direction.down,
          Direction.up => Direction.right,
          Direction.down => Direction.left,
        },
      DeflectorOrientation.backslash => switch (incoming) {
          Direction.right => Direction.down,
          Direction.left => Direction.up,
          Direction.up => Direction.left,
          Direction.down => Direction.right,
        },
    };
  }
}

/// Color-paired group for Linked Toggle Gates and Toggle Arrows.
enum ToggleGroup {
  none,
  blue,
  amber;

  ToggleGroup get opposite => switch (this) {
        ToggleGroup.blue => ToggleGroup.amber,
        ToggleGroup.amber => ToggleGroup.blue,
        ToggleGroup.none => ToggleGroup.none,
      };
}

/// Open/closed state of the board's linked toggle gate pairs.
class ToggleGateState {
  final bool blueOpen;
  final bool amberOpen;

  const ToggleGateState({
    this.blueOpen = false,
    this.amberOpen = true,
  });

  bool isOpen(ToggleGroup group) => switch (group) {
        ToggleGroup.blue => blueOpen,
        ToggleGroup.amber => amberOpen,
        ToggleGroup.none => true,
      };

  ToggleGateState flipped() => ToggleGateState(
        blueOpen: !blueOpen,
        amberOpen: !amberOpen,
      );

  Map<String, dynamic> toJson() => {
        'blueOpen': blueOpen,
        'amberOpen': amberOpen,
      };

  factory ToggleGateState.fromJson(Map<String, dynamic> json) {
    return ToggleGateState(
      blueOpen: (json['blueOpen'] as bool?) ?? false,
      amberOpen: (json['amberOpen'] as bool?) ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToggleGateState &&
          other.blueOpen == blueOpen &&
          other.amberOpen == amberOpen;

  @override
  int get hashCode => Object.hash(blueOpen, amberOpen);

  @override
  String toString() => 'ToggleGateState(blue:$blueOpen, amber:$amberOpen)';
}

/// Immutable definition of a linked toggle gate placed in an empty lane cell.
class ToggleGateEntity {
  final String id;
  final int row;
  final int col;
  final ToggleGroup group;

  const ToggleGateEntity({
    required this.id,
    required this.row,
    required this.col,
    required this.group,
  }) : assert(group != ToggleGroup.none, 'Gate must belong to blue or amber');

  GridCell get cell => GridCell(row, col);

  Map<String, dynamic> toJson() => {
        'id': id,
        'row': row,
        'col': col,
        'group': group.name,
      };

  factory ToggleGateEntity.fromJson(Map<String, dynamic> json) {
    final groupName = json['group'] as String?;
    final group = ToggleGroup.values.firstWhere(
      (g) => g.name == groupName,
      orElse: () => throw FormatException('Invalid toggle gate group: $groupName'),
    );
    return ToggleGateEntity(
      id: json['id'] as String,
      row: json['row'] as int,
      col: json['col'] as int,
      group: group,
    );
  }

  @override
  String toString() => 'ToggleGateEntity($id @ ($row,$col) ${group.name})';
}

/// Supported gameplay modes.
enum GameMode {
  /// Relaxed, untimed puzzle solving with 3 hearts.
  zen,

  /// 60-second sprint; every 5-combo streak awards +2 seconds.
  blitz,
}

/// Immutable grid coordinate.
class GridCell {
  final int row;
  final int col;

  const GridCell(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridCell && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridCell($row, $col)';
}

/// Immutable definition of a bumper/deflector mirror placed in a cell.
class DeflectorEntity {
  final String id;
  final int row;
  final int col;
  final DeflectorOrientation orientation;
  final bool isFragile;

  const DeflectorEntity({
    required this.id,
    required this.row,
    required this.col,
    required this.orientation,
    this.isFragile = false,
  });

  GridCell get cell => GridCell(row, col);

  DeflectorEntity copyWith({
    String? id,
    int? row,
    int? col,
    DeflectorOrientation? orientation,
    bool? isFragile,
  }) {
    return DeflectorEntity(
      id: id ?? this.id,
      row: row ?? this.row,
      col: col ?? this.col,
      orientation: orientation ?? this.orientation,
      isFragile: isFragile ?? this.isFragile,
    );
  }

  /// Serializes this deflector to a JSON-compatible map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'row': row,
        'col': col,
        'orientation': orientation.name,
        if (isFragile) 'isFragile': true,
      };

  /// Parses a [DeflectorEntity] from a JSON map.
  factory DeflectorEntity.fromJson(Map<String, dynamic> json) {
    final orientationName = json['orientation'] as String?;
    final orientation = DeflectorOrientation.values.firstWhere(
      (o) => o.name == orientationName,
      orElse: () => throw FormatException(
        'Invalid deflector orientation: $orientationName',
      ),
    );
    return DeflectorEntity(
      id: json['id'] as String,
      row: json['row'] as int,
      col: json['col'] as int,
      orientation: orientation,
      isFragile: (json['isFragile'] as bool?) ?? false,
    );
  }

  @override
  String toString() =>
      'DeflectorEntity($id @ ($row,$col) ${orientation == DeflectorOrientation.slash ? "/" : "\\"}${isFragile ? " fragile" : ""})';
}

/// A turning point or segment end along a traced arrow ray.
class RayWaypoint {
  final GridCell cell;
  final Direction outgoingDirection;
  final String? deflectorId;

  const RayWaypoint({
    required this.cell,
    required this.outgoingDirection,
    this.deflectorId,
  });
}

/// Result of tracing an arrow's step-by-step ray including mirror bounces.
class RayTraceResult {
  final bool isClear;
  final ArrowEntity? blocker;
  final ToggleGroup? blockedByGate;
  final bool looped;
  final Direction exitDirection;
  final GridCell lastCell;
  final List<GridCell> traversedCells;
  final List<RayWaypoint> bounceWaypoints;
  final List<String> hitDeflectorIds;
  final List<String> hitFragileDeflectorIds;

  const RayTraceResult({
    required this.isClear,
    this.blocker,
    this.blockedByGate,
    this.looped = false,
    required this.exitDirection,
    required this.lastCell,
    this.traversedCells = const [],
    this.bounceWaypoints = const [],
    this.hitDeflectorIds = const [],
    this.hitFragileDeflectorIds = const [],
  });
}

/// Pure data model representing a single arrow on the board.
class ArrowEntity {
  final String id;
  final int row;
  final int col;
  final Direction direction;
  final ArrowType type;
  final int? lockId;
  final bool isUnlocked;

  /// Optional identifier linking two twin arrows that must escape together.
  final String? twinGroupId;

  /// Optional color toggle group; escaping flips all linked gates.
  final ToggleGroup toggleGroup;

  const ArrowEntity({
    required this.id,
    required this.row,
    required this.col,
    required this.direction,
    this.type = ArrowType.standard,
    this.lockId,
    this.isUnlocked = false,
    this.twinGroupId,
    this.toggleGroup = ToggleGroup.none,
  });

  /// True if this arrow is currently sealed by an uncollected key.
  bool get isLocked => type == ArrowType.locked && !isUnlocked;

  /// True if this arrow belongs to a linked twin pair.
  bool get isTwin => twinGroupId != null;

  /// True if escaping this arrow toggles linked gates.
  bool get isToggleArrow => toggleGroup != ToggleGroup.none;

  ArrowEntity copyWith({
    String? id,
    int? row,
    int? col,
    Direction? direction,
    ArrowType? type,
    int? lockId,
    bool? isUnlocked,
    String? twinGroupId,
    bool clearTwinGroupId = false,
    ToggleGroup? toggleGroup,
  }) {
    return ArrowEntity(
      id: id ?? this.id,
      row: row ?? this.row,
      col: col ?? this.col,
      direction: direction ?? this.direction,
      type: type ?? this.type,
      lockId: lockId ?? this.lockId,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      twinGroupId: clearTwinGroupId ? null : (twinGroupId ?? this.twinGroupId),
      toggleGroup: toggleGroup ?? this.toggleGroup,
    );
  }

  /// Serializes this arrow to a JSON-compatible map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'row': row,
        'col': col,
        'direction': direction.name,
        'type': type.name,
        if (lockId != null) 'lockId': lockId,
        'isUnlocked': isUnlocked,
        if (twinGroupId != null) 'twinGroupId': twinGroupId,
        if (toggleGroup != ToggleGroup.none) 'toggleGroup': toggleGroup.name,
      };

  /// Parses an [ArrowEntity] from a JSON map.
  factory ArrowEntity.fromJson(Map<String, dynamic> json) {
    final dirName = json['direction'] as String?;
    final direction = Direction.values.firstWhere(
      (d) => d.name == dirName,
      orElse: () => throw FormatException('Invalid direction: $dirName'),
    );
    final typeName = json['type'] as String?;
    final type = ArrowType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => throw FormatException('Invalid arrow type: $typeName'),
    );
    final toggleName = json['toggleGroup'] as String?;
    final toggleGroup = toggleName == null
        ? ToggleGroup.none
        : ToggleGroup.values.firstWhere(
            (g) => g.name == toggleName,
            orElse: () => ToggleGroup.none,
          );
    return ArrowEntity(
      id: json['id'] as String,
      row: json['row'] as int,
      col: json['col'] as int,
      direction: direction,
      type: type,
      lockId: json['lockId'] as int?,
      isUnlocked: (json['isUnlocked'] as bool?) ?? false,
      twinGroupId: json['twinGroupId'] as String?,
      toggleGroup: toggleGroup,
    );
  }

  @override
  String toString() =>
      'ArrowEntity($id @ ($row,$col) $direction $type lock:$lockId unlocked:$isUnlocked twin:$twinGroupId toggle:${toggleGroup.name})';
}

/// Immutable definition of a playable level.
class LevelData {
  final int levelNumber;
  final int rows;
  final int cols;
  final List<ArrowEntity> arrows;
  final List<DeflectorEntity> deflectors;
  final List<ToggleGateEntity> toggleGates;
  final ToggleGateState initialGateState;
  final int parMoves;
  final bool isBossLevel;
  final bool isHandcrafted;
  final String? title;

  const LevelData({
    required this.levelNumber,
    int? gridSize,
    int? rows,
    int? cols,
    required this.arrows,
    this.deflectors = const [],
    this.toggleGates = const [],
    this.initialGateState = const ToggleGateState(),
    this.parMoves = 0,
    this.isBossLevel = false,
    this.isHandcrafted = false,
    this.title,
  })  : rows = rows ?? gridSize ?? 4,
        cols = cols ?? gridSize ?? 4;

  /// Backwards-compatible convenience getter when board is square.
  int get gridSize => math.max(rows, cols);

  bool get hasKeyLock =>
      arrows.any((a) => a.type == ArrowType.key || a.type == ArrowType.locked);

  bool get hasPivots => arrows.any((a) => a.type == ArrowType.pivot);

  bool get hasDeflectors => deflectors.isNotEmpty;

  bool get hasFragileMirrors => deflectors.any((d) => d.isFragile);

  bool get hasToggleGates =>
      toggleGates.isNotEmpty || arrows.any((a) => a.isToggleArrow);

  bool get hasTwins => arrows.any((a) => a.twinGroupId != null);

  LevelData copyWith({
    int? levelNumber,
    int? rows,
    int? cols,
    List<ArrowEntity>? arrows,
    List<DeflectorEntity>? deflectors,
    List<ToggleGateEntity>? toggleGates,
    ToggleGateState? initialGateState,
    int? parMoves,
    bool? isBossLevel,
    bool? isHandcrafted,
    String? title,
  }) {
    return LevelData(
      levelNumber: levelNumber ?? this.levelNumber,
      rows: rows ?? this.rows,
      cols: cols ?? this.cols,
      arrows: arrows ?? this.arrows,
      deflectors: deflectors ?? this.deflectors,
      toggleGates: toggleGates ?? this.toggleGates,
      initialGateState: initialGateState ?? this.initialGateState,
      parMoves: parMoves ?? this.parMoves,
      isBossLevel: isBossLevel ?? this.isBossLevel,
      isHandcrafted: isHandcrafted ?? this.isHandcrafted,
      title: title ?? this.title,
    );
  }
}

/// Outcome category for tapping an arrow.
enum TapOutcomeKind {
  /// Arrow (or linked twin pair) escaped off the board.
  cleared,

  /// Arrow's ray (or its twin's ray) is blocked or looped (costs 1 life).
  blocked,

  /// Arrow (or its twin) is locked by a matching Key arrow that hasn't escaped yet.
  lockedBlocked,

  /// Pivot arrow rotated 90° clockwise because its path was blocked (no penalty).
  rotated,

  /// Arrow ID does not exist on the active board.
  invalid,
}

/// Result returned by [BoardEngine.tapArrow].
class TapResult {
  final TapOutcomeKind kind;
  final ArrowEntity? arrow;
  final ArrowEntity? updatedArrow;
  final ArrowEntity? blocker;
  final List<String> unlockedIds;
  final int previousCombo;

  /// All arrows cleared by this tap (1 normally, 2 for a twin pair).
  final List<ArrowEntity> clearedArrows;

  /// Linked twin partner if the tapped arrow belongs to a twin pair.
  final ArrowEntity? twinPartner;

  /// The specific arrow whose path failed (useful for twin feedback).
  final ArrowEntity? failedArrow;

  /// Group ID of a twin pair whose move failed.
  final String? failedTwinGroupId;

  /// True if the blocked arrow entered an infinite mirror bounce loop.
  final bool looped;

  /// Closed toggle gate color that blocked the ray, if any.
  final ToggleGroup? blockedByGate;

  /// IDs of fragile deflector mirrors shattered by this escape.
  final List<String> shatteredDeflectorIds;

  /// True if escaping a toggle arrow flipped linked toggle gates.
  final bool flippedGates;

  /// Resulting toggle gate state when [flippedGates] is true.
  final ToggleGateState? newGateState;

  /// Precomputed ray traces for smooth segmented bounce escape animations.
  final Map<String, RayTraceResult> escapeTraces;

  const TapResult({
    required this.kind,
    this.arrow,
    this.updatedArrow,
    this.blocker,
    this.unlockedIds = const [],
    this.previousCombo = 0,
    this.clearedArrows = const [],
    this.twinPartner,
    this.failedArrow,
    this.failedTwinGroupId,
    this.looped = false,
    this.blockedByGate,
    this.shatteredDeflectorIds = const [],
    this.flippedGates = false,
    this.newGateState,
    this.escapeTraces = const {},
  });
}

/// Reversible action stored in [BoardEngine]'s move history for Undo.
class MoveRecord {
  final List<ArrowEntity> removedArrows;
  final List<String> unlockedArrowIds;
  final ArrowEntity? rotatedBefore;
  final ArrowEntity? rotatedAfter;
  final List<DeflectorEntity> shatteredDeflectors;
  final ToggleGateState? gateStateBefore;
  final ToggleGateState? gateStateAfter;

  MoveRecord({
    ArrowEntity? removedArrow,
    List<ArrowEntity>? removedArrows,
    this.unlockedArrowIds = const [],
    this.rotatedBefore,
    this.rotatedAfter,
    this.shatteredDeflectors = const [],
    this.gateStateBefore,
    this.gateStateAfter,
  }) : removedArrows = removedArrows ??
            (removedArrow != null ? [removedArrow] : const []);

  ArrowEntity? get removedArrow =>
      removedArrows.isNotEmpty ? removedArrows.first : null;

  bool get isClear => removedArrows.isNotEmpty;
  bool get isRotation => rotatedBefore != null && rotatedAfter != null;

  /// Serializes this move record for optional undo restoration.
  Map<String, dynamic> toJson() => {
        'removedArrows': removedArrows.map((a) => a.toJson()).toList(),
        'unlockedArrowIds': unlockedArrowIds,
        if (rotatedBefore != null) 'rotatedBefore': rotatedBefore!.toJson(),
        if (rotatedAfter != null) 'rotatedAfter': rotatedAfter!.toJson(),
        if (shatteredDeflectors.isNotEmpty)
          'shatteredDeflectors':
              shatteredDeflectors.map((d) => d.toJson()).toList(),
        if (gateStateBefore != null)
          'gateStateBefore': gateStateBefore!.toJson(),
        if (gateStateAfter != null) 'gateStateAfter': gateStateAfter!.toJson(),
      };

  /// Parses a [MoveRecord] from a JSON map.
  factory MoveRecord.fromJson(Map<String, dynamic> json) {
    final rawRemoved = json['removedArrows'];
    final removedArrows = rawRemoved is List
        ? rawRemoved
            .map((e) => ArrowEntity.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <ArrowEntity>[];
    final rawUnlocked = json['unlockedArrowIds'];
    final unlockedArrowIds = rawUnlocked is List
        ? rawUnlocked.map((e) => e as String).toList()
        : <String>[];
    final rawBefore = json['rotatedBefore'];
    final rawAfter = json['rotatedAfter'];
    final rawShattered = json['shatteredDeflectors'];
    final shatteredDeflectors = rawShattered is List
        ? rawShattered
            .map((e) =>
                DeflectorEntity.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <DeflectorEntity>[];
    final rawGateBefore = json['gateStateBefore'];
    final rawGateAfter = json['gateStateAfter'];
    return MoveRecord(
      removedArrows: removedArrows,
      unlockedArrowIds: unlockedArrowIds,
      rotatedBefore: rawBefore is Map
          ? ArrowEntity.fromJson(Map<String, dynamic>.from(rawBefore))
          : null,
      rotatedAfter: rawAfter is Map
          ? ArrowEntity.fromJson(Map<String, dynamic>.from(rawAfter))
          : null,
      shatteredDeflectors: shatteredDeflectors,
      gateStateBefore: rawGateBefore is Map
          ? ToggleGateState.fromJson(Map<String, dynamic>.from(rawGateBefore))
          : null,
      gateStateAfter: rawGateAfter is Map
          ? ToggleGateState.fromJson(Map<String, dynamic>.from(rawGateAfter))
          : null,
    );
  }
}

/// Suggested move produced by [BoardEngine.findBestHint].
class HintSuggestion {
  final ArrowEntity arrow;

  /// True when the player should tap this pivot arrow to rotate it toward an
  /// open path; false when the arrow can escape immediately.
  final bool requiresRotation;

  const HintSuggestion({
    required this.arrow,
    this.requiresRotation = false,
  });
}
