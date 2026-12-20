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

/// Pure data model representing a single arrow on the board.
class ArrowEntity {
  final String id;
  final int row;
  final int col;
  final Direction direction;
  final ArrowType type;
  final int? lockId;
  final bool isUnlocked;

  const ArrowEntity({
    required this.id,
    required this.row,
    required this.col,
    required this.direction,
    this.type = ArrowType.standard,
    this.lockId,
    this.isUnlocked = false,
  });

  /// True if this arrow is currently sealed by an uncollected key.
  bool get isLocked => type == ArrowType.locked && !isUnlocked;

  ArrowEntity copyWith({
    String? id,
    int? row,
    int? col,
    Direction? direction,
    ArrowType? type,
    int? lockId,
    bool? isUnlocked,
  }) {
    return ArrowEntity(
      id: id ?? this.id,
      row: row ?? this.row,
      col: col ?? this.col,
      direction: direction ?? this.direction,
      type: type ?? this.type,
      lockId: lockId ?? this.lockId,
      isUnlocked: isUnlocked ?? this.isUnlocked,
    );
  }

  @override
  String toString() =>
      'ArrowEntity($id @ ($row,$col) $direction $type lock:$lockId unlocked:$isUnlocked)';
}

/// Immutable definition of a playable level.
class LevelData {
  final int levelNumber;
  final int gridSize;
  final List<ArrowEntity> arrows;
  final bool isHandcrafted;
  final String? title;

  const LevelData({
    required this.levelNumber,
    required this.gridSize,
    required this.arrows,
    this.isHandcrafted = false,
    this.title,
  });

  bool get hasKeyLock =>
      arrows.any((a) => a.type == ArrowType.key || a.type == ArrowType.locked);

  bool get hasPivots => arrows.any((a) => a.type == ArrowType.pivot);
}

/// Outcome category for tapping an arrow.
enum TapOutcomeKind {
  /// Arrow escaped off the board.
  cleared,

  /// Arrow's ray is blocked by another arrow (costs 1 life).
  blocked,

  /// Arrow is locked by a matching Key arrow that hasn't escaped yet.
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

  const TapResult({
    required this.kind,
    this.arrow,
    this.updatedArrow,
    this.blocker,
    this.unlockedIds = const [],
    this.previousCombo = 0,
  });
}

/// Reversible action stored in [BoardEngine]'s move history for Undo.
class MoveRecord {
  final ArrowEntity? removedArrow;
  final List<String> unlockedArrowIds;
  final ArrowEntity? rotatedBefore;
  final ArrowEntity? rotatedAfter;

  const MoveRecord({
    this.removedArrow,
    this.unlockedArrowIds = const [],
    this.rotatedBefore,
    this.rotatedAfter,
  });

  bool get isClear => removedArrow != null;
  bool get isRotation => rotatedBefore != null && rotatedAfter != null;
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
