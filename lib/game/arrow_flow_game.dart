import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../theme/palette.dart';
import 'components/arrow_component.dart';
import 'components/particle_burst.dart';
import 'logic/arrow_model.dart';
import 'logic/board_engine.dart';
import 'logic/level_generator.dart';
import 'services/feedback_service.dart';
import 'services/storage_service.dart';

/// Immutable UI snapshot published via [ValueNotifier] so thin Flutter overlays
/// stay reactive without ever triggering gameplay `setState()` loops.
@immutable
class HudSnapshot {
  final int levelNumber;
  final String? levelTitle;
  final GameMode mode;
  final int lives;
  final int maxLives;
  final int score;
  final int highScore;
  final int bestBlitzScore;
  final int combo;
  final int maxCombo;
  final int remainingArrows;
  final int totalArrows;
  final bool canUndo;
  final double blitzSecondsLeft;
  final ArrowPalette palette;
  final List<String> unlockedThemeIds;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool isPlaying;
  final bool hasKeyLock;
  final bool hasPivots;
  final String? statusBanner;
  final int bonusTimePulse;

  const HudSnapshot({
    required this.levelNumber,
    this.levelTitle,
    required this.mode,
    required this.lives,
    required this.maxLives,
    required this.score,
    required this.highScore,
    required this.bestBlitzScore,
    required this.combo,
    required this.maxCombo,
    required this.remainingArrows,
    required this.totalArrows,
    required this.canUndo,
    required this.blitzSecondsLeft,
    required this.palette,
    required this.unlockedThemeIds,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.isPlaying,
    required this.hasKeyLock,
    required this.hasPivots,
    this.statusBanner,
    this.bonusTimePulse = 0,
  });

  double get progress =>
      totalArrows == 0 ? 1.0 : ((totalArrows - remainingArrows) / totalArrows).clamp(0.0, 1.0);
}

/// Renders the minimalist paper board surface, subtle corner shadow, grid dots,
/// and optional calm hint ray preview on the Flame Canvas.
class _BoardSurfaceComponent extends PositionComponent {
  final ArrowFlowGame gameRef;

  final Paint _shadowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _bgPaint = Paint()..style = PaintingStyle.fill;
  final Paint _borderPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _dotPaint = Paint()..style = PaintingStyle.fill;
  final Paint _rayPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  _BoardSurfaceComponent(this.gameRef) : super(priority: 1);

  @override
  void render(Canvas canvas) {
    final rect = gameRef.boardRect;
    if (rect.width <= 0 || rect.height <= 0) return;

    final palette = gameRef.palette;
    final radius = Radius.circular((gameRef.cellSize * 0.42).clamp(16.0, 26.0));
    final outer = RRect.fromRectAndRadius(rect, radius);

    // Soft diffused card elevation.
    _shadowPaint.color = palette.shadow;
    canvas.drawRRect(outer.shift(const Offset(0, 6)), _shadowPaint);

    // Clean paper board fill & hairline border.
    _bgPaint.color = palette.boardSurface;
    canvas.drawRRect(outer, _bgPaint);

    _borderPaint
      ..color = palette.boardBorder
      ..strokeWidth = 1.4;
    canvas.drawRRect(outer, _borderPaint);

    // Minimalist grid intersection dots inside the board.
    final n = gameRef.engine?.gridSize ?? 0;
    if (n <= 0) return;

    final cell = gameRef.cellSize;
    final dotR = (cell * 0.042).clamp(1.6, 3.0);
    _dotPaint.color = palette.gridDot.withValues(alpha: 0.72);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final center = gameRef.cellCenter(r, c);
        canvas.drawCircle(Offset(center.x, center.y), dotR, _dotPaint);
      }
    }

    // Optional calm ray preview along the active hint arrow.
    final hint = gameRef.activeHint;
    if (hint != null && !hint.requiresRotation) {
      final arrow = gameRef.engine?.getArrowById(hint.arrow.id);
      if (arrow != null) {
        final start = gameRef.cellCenter(arrow.row, arrow.col);
        final endX = switch (arrow.direction) {
          Direction.right => rect.right + cell * 0.10,
          Direction.left => rect.left - cell * 0.10,
          _ => start.x,
        };
        final endY = switch (arrow.direction) {
          Direction.down => rect.bottom + cell * 0.10,
          Direction.up => rect.top - cell * 0.10,
          _ => start.y,
        };

        final pulse = 0.5 + 0.5 * math.sin(gameRef.elapsedTime * 4.5);
        _rayPaint
          ..color = palette.hintGlow.withValues(alpha: 0.16 + pulse * 0.18)
          ..strokeWidth = (cell * 0.06).clamp(2.0, 4.0);
        canvas.drawLine(Offset(start.x, start.y), Offset(endX, endY), _rayPaint);
      }
    }
  }
}

/// Core FlameGame coordinating board layout, pure logic engine, animations,
/// particle bursts, haptics/audio feedback, persistence, and thin overlays.
class ArrowFlowGame extends FlameGame {
  static const String overlayHome = 'home';
  static const String overlayHud = 'hud';
  static const String overlayWin = 'win';
  static const String overlayLose = 'lose';

  static const int maxLives = 3;
  static const double blitzInitialSeconds = 60.0;
  static const double blitzComboBonusSeconds = 2.0;

  final LevelGenerator levelGenerator;
  final FeedbackService feedback;
  final StorageService storage;

  BoardEngine? _engine;
  LevelData? _currentLevel;
  final Map<String, ArrowComponent> _arrowComponents = {};
  late final _BoardSurfaceComponent _boardSurface;

  ArrowPalette _palette = ArrowPalette.light;
  GameMode _mode = GameMode.zen;
  int _levelNumber = 1;
  int _lives = maxLives;
  int _score = 0;
  int _combo = 0;
  int _maxCombo = 0;
  int _totalArrows = 0;
  double _blitzSecondsLeft = blitzInitialSeconds;
  int _lastDisplayedSecond = 60;
  int _bonusTimePulse = 0;
  bool _isPlaying = false;
  bool _isTransitioning = false;
  HintSuggestion? _activeHint;
  String? _statusBanner;
  double _statusBannerTimer = 0;
  double _elapsedTime = 0;

  // Layout geometry computed dynamically in _recomputeLayout().
  Rect _boardRect = Rect.zero;
  double _cellSize = 56;
  double _boardPadding = 16;

  /// Reactive snapshot consumed strictly by thin Flutter overlays.
  late final ValueNotifier<HudSnapshot> hudNotifier;

  ArrowFlowGame({
    LevelGenerator? levelGenerator,
    FeedbackService? feedback,
    StorageService? storage,
  }) : levelGenerator = levelGenerator ?? const LevelGenerator(),
       feedback = feedback ?? FeedbackService(),
       storage = storage ?? StorageService() {
    hudNotifier = ValueNotifier<HudSnapshot>(_buildSnapshot());
  }

  BoardEngine? get engine => _engine;
  ArrowPalette get palette => _palette;
  Rect get boardRect => _boardRect;
  double get cellSize => _cellSize;
  HintSuggestion? get activeHint => _activeHint;
  double get elapsedTime => _elapsedTime;
  GameMode get mode => _mode;

  @override
  Color backgroundColor() => _palette.background;

  @override
  Future<void> onLoad() async {
    await storage.initialize();
    feedback.soundEnabled = storage.soundEnabled;
    feedback.hapticsEnabled = storage.hapticsEnabled;
    await feedback.initialize();

    _palette = ArrowPalette.byId(storage.selectedThemeId);
    _levelNumber = storage.currentLevel;

    _boardSurface = _BoardSurfaceComponent(this);
    add(_boardSurface);

    // Preload the player's current board behind the minimalist home overlay
    // so the app feels alive immediately on launch.
    _loadLevelInternal(_levelNumber, resetScore: true, markPlaying: false);
    overlays.add(overlayHome);
    _publishSnapshot();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _recomputeLayout();
    _layoutAllArrows();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsedTime += dt;

    if (_statusBannerTimer > 0) {
      _statusBannerTimer -= dt;
      if (_statusBannerTimer <= 0) {
        _statusBanner = null;
        _publishSnapshot();
      }
    }

    if (_isPlaying && !_isTransitioning && _mode == GameMode.blitz) {
      _blitzSecondsLeft = math.max(0.0, _blitzSecondsLeft - dt);
      final wholeSec = _blitzSecondsLeft.ceil();
      if (wholeSec != _lastDisplayedSecond) {
        _lastDisplayedSecond = wholeSec;
        _publishSnapshot();
      }
      if (_blitzSecondsLeft <= 0) {
        _triggerGameOver(reason: 'Time is up');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Public Actions Called by Thin Flutter Overlays
  // ---------------------------------------------------------------------------

  void startGame({GameMode? selectedMode, int? levelOverride}) {
    _mode = selectedMode ?? _mode;
    final targetLevel = levelOverride ?? _levelNumber;
    _levelNumber = targetLevel;
    _isTransitioning = false;
    _score = 0;
    _blitzSecondsLeft = blitzInitialSeconds;
    _lastDisplayedSecond = blitzInitialSeconds.ceil();

    overlays.remove(overlayHome);
    overlays.remove(overlayWin);
    overlays.remove(overlayLose);
    overlays.add(overlayHud);

    _loadLevelInternal(targetLevel, resetScore: true, markPlaying: true);
  }

  void returnToHome() {
    _isPlaying = false;
    _isTransitioning = false;
    _activeHint = null;
    overlays.remove(overlayHud);
    overlays.remove(overlayWin);
    overlays.remove(overlayLose);
    overlays.add(overlayHome);
    _publishSnapshot();
  }

  void restartLevel() {
    _isTransitioning = false;
    overlays.remove(overlayWin);
    overlays.remove(overlayLose);
    overlays.add(overlayHud);

    if (_mode == GameMode.blitz) {
      _blitzSecondsLeft = blitzInitialSeconds;
      _lastDisplayedSecond = blitzInitialSeconds.ceil();
      _score = 0;
    }
    _loadLevelInternal(_levelNumber, resetScore: _mode == GameMode.blitz, markPlaying: true);
  }

  void nextLevel() {
    _isTransitioning = false;
    _levelNumber += 1;
    unawaited(storage.setCurrentLevel(_levelNumber));

    overlays.remove(overlayWin);
    overlays.remove(overlayLose);
    overlays.add(overlayHud);

    if (_mode == GameMode.blitz) {
      // Carry momentum and grant a gentle time refresh between Blitz boards.
      _blitzSecondsLeft = math.min(90.0, _blitzSecondsLeft + 15.0);
      _lastDisplayedSecond = _blitzSecondsLeft.ceil();
    }

    _loadLevelInternal(_levelNumber, resetScore: false, markPlaying: true);
  }

  void triggerHint() {
    if (!_isPlaying || _isTransitioning || _engine == null) return;
    final suggestion = _engine!.findBestHint();
    if (suggestion == null) return;

    _clearHintHighlight();
    _activeHint = suggestion;
    final comp = _arrowComponents[suggestion.arrow.id];
    comp?.setHint(true, requiresRotation: suggestion.requiresRotation);
    comp?.playSubtlePulse();

    if (suggestion.requiresRotation) {
      _showBanner('Tap the dotted arrow to rotate it');
    }

    unawaited(feedback.playHint());
    _publishSnapshot();
  }

  void triggerUndo() {
    if (!_isPlaying || _isTransitioning || _engine == null) return;
    final record = _engine!.undo();
    if (record == null) return;

    _clearHintHighlight();
    _combo = 0;

    if (record.isClear) {
      final restored = record.removedArrow!;
      _score = math.max(0, _score - 10);

      // Re-lock any arrows that were unlocked by this key.
      for (final lockedId in record.unlockedArrowIds) {
        final updated = _engine!.getArrowById(lockedId);
        if (updated != null) {
          _arrowComponents[lockedId]?.syncEntity(updated);
        }
      }

      // Remove any stray exiting component sharing the same ID.
      final existing = _arrowComponents[restored.id];
      existing?.removeFromParent();

      final comp = ArrowComponent(
        entity: restored,
        palette: _palette,
        homePosition: cellCenter(restored.row, restored.col),
        cellSize: _cellSize,
        onTapArrow: _handleArrowTap,
        entranceDelay: 0,
      );
      _arrowComponents[restored.id] = comp;
      add(comp);
      comp.playRestoreAnimation();
    } else if (record.isRotation) {
      final before = record.rotatedBefore!;
      _arrowComponents[before.id]?.rotateTo(before, counterClockwise: true);
    }

    unawaited(feedback.playUndo());
    _publishSnapshot();
  }

  void toggleSound() {
    feedback.soundEnabled = !feedback.soundEnabled;
    unawaited(storage.setSoundEnabled(feedback.soundEnabled));
    _publishSnapshot();
  }

  void toggleHaptics() {
    feedback.hapticsEnabled = !feedback.hapticsEnabled;
    unawaited(storage.setHapticsEnabled(feedback.hapticsEnabled));
    _publishSnapshot();
  }

  void setMode(GameMode newMode) {
    _mode = newMode;
    _publishSnapshot();
  }

  void cycleTheme() {
    final unlocked = storage.unlockedThemeIds;
    final candidates = ArrowPalette.all
        .where((p) => unlocked.contains(p.id))
        .toList();
    if (candidates.isEmpty) return;

    final currentIdx = candidates.indexWhere((p) => p.id == _palette.id);
    final next = candidates[(currentIdx + 1) % candidates.length];
    selectTheme(next.id);
  }

  void selectTheme(String themeId) {
    _palette = ArrowPalette.byId(themeId);
    unawaited(storage.setSelectedTheme(_palette.id));
    for (final comp in _arrowComponents.values) {
      comp.updatePalette(_palette);
    }
    _publishSnapshot();
  }

  // ---------------------------------------------------------------------------
  // Internal Gameplay Flow
  // ---------------------------------------------------------------------------

  void _loadLevelInternal(
    int levelNumber, {
    required bool resetScore,
    required bool markPlaying,
  }) {
    // Clear existing arrow components & transient particles.
    for (final comp in _arrowComponents.values) {
      comp.removeFromParent();
    }
    _arrowComponents.clear();
    children.whereType<ParticleBurstComponent>().forEach((p) => p.removeFromParent());

    _currentLevel = levelGenerator.generateLevel(levelNumber);
    _engine = BoardEngine.fromLevel(_currentLevel!);
    _totalArrows = _currentLevel!.arrows.length;
    _lives = maxLives;
    _combo = 0;
    _maxCombo = 0;
    _activeHint = null;
    _statusBanner = null;
    _statusBannerTimer = 0;
    if (resetScore) _score = 0;
    _isPlaying = markPlaying;

    _recomputeLayout();

    // Stagger entrance animation smoothly outward from board center.
    final n = _currentLevel!.gridSize;
    final centerIdx = (n - 1) / 2.0;
    for (final arrow in _currentLevel!.arrows) {
      final dist = math.sqrt(
        math.pow(arrow.row - centerIdx, 2) + math.pow(arrow.col - centerIdx, 2),
      );
      final delay = (dist * 0.045).clamp(0.0, 0.28);

      final comp = ArrowComponent(
        entity: arrow,
        palette: _palette,
        homePosition: cellCenter(arrow.row, arrow.col),
        cellSize: _cellSize,
        onTapArrow: _handleArrowTap,
        entranceDelay: delay,
      );
      _arrowComponents[arrow.id] = comp;
      add(comp);
    }

    // Brief contextual intro note on milestone levels.
    if (markPlaying) {
      if (levelNumber == 8 && _currentLevel!.hasKeyLock) {
        _showBanner('Clear the Key arrow to unlock matching locks');
      } else if (levelNumber == 15 && _currentLevel!.hasPivots) {
        _showBanner('Tap dotted Pivot arrows to rotate safely');
      }
    }

    _publishSnapshot();
  }

  void _handleArrowTap(String arrowId) {
    if (!_isPlaying || _isTransitioning || _engine == null) return;
    final comp = _arrowComponents[arrowId];
    if (comp == null || comp.isEscaping) return;

    final result = _engine!.tapArrow(arrowId);

    switch (result.kind) {
      case TapOutcomeKind.invalid:
        return;

      case TapOutcomeKind.cleared:
        final arrow = result.arrow!;
        _combo += 1;
        if (_combo > _maxCombo) _maxCombo = _combo;

        final points = 10 + math.min(_combo - 1, 10) * 5;
        _score += points;

        // Blitz Mode: +2s bonus on every 5-combo streak!
        if (_mode == GameMode.blitz && _combo > 0 && _combo % 5 == 0) {
          _blitzSecondsLeft = math.min(99.0, _blitzSecondsLeft + blitzComboBonusSeconds);
          _lastDisplayedSecond = _blitzSecondsLeft.ceil();
          _bonusTimePulse += 1;
          _showBanner('+2s Flow Bonus!');
        }

        if (_activeHint?.arrow.id == arrowId) {
          _activeHint = null;
        }

        unawaited(feedback.playArrowEscape(combo: _combo));

        final exitPos = _computeExitPosition(arrow);
        final burstColor = arrow.type == ArrowType.key
            ? _palette.keyLockColorFor(arrow.lockId)
            : (arrow.type == ArrowType.pivot ? _palette.pivot : _palette.accent);

        add(
          ParticleBurstComponent(
            origin: cellCenter(arrow.row, arrow.col),
            color: burstColor,
            count: 9,
            speedMin: _cellSize * 0.9,
            speedMax: _cellSize * 2.5,
            radiusMin: 1.8,
            radiusMax: 3.8,
            directionalAngle: arrow.direction.angleRadians,
            spreadRadians: math.pi * 0.65,
          ),
        );

        _arrowComponents.remove(arrowId);
        comp.playEscapeAnimation(
          exitPosition: exitPos,
          onComplete: () => comp.removeFromParent(),
        );

        // Handle Key unlocking matching Locked arrows.
        if (result.unlockedIds.isNotEmpty) {
          unawaited(feedback.playUnlock());
          for (final lockedId in result.unlockedIds) {
            final updated = _engine!.getArrowById(lockedId);
            final lockedComp = _arrowComponents[lockedId];
            if (updated != null && lockedComp != null) {
              lockedComp.syncEntity(updated, animateUnlock: true);
              add(
                ParticleBurstComponent.unlockPulse(
                  origin: cellCenter(updated.row, updated.col),
                  color: _palette.keyLockColorFor(updated.lockId),
                  cellSize: _cellSize,
                ),
              );
            }
          }
        }

        _publishSnapshot();

        if (_engine!.isCleared) {
          _triggerLevelClear();
        }

      case TapOutcomeKind.rotated:
        final updated = result.updatedArrow!;
        comp.rotateTo(updated);
        if (_activeHint?.arrow.id == arrowId && _engine!.canEscape(updated)) {
          comp.setHint(true, requiresRotation: false);
          _activeHint = HintSuggestion(arrow: updated, requiresRotation: false);
        }
        unawaited(feedback.playPivotRotate());
        _publishSnapshot();

      case TapOutcomeKind.lockedBlocked:
        comp.playBlockedAnimation();
        unawaited(feedback.playLockedTap());
        if (result.arrow?.lockId != null) {
          final keys = _engine!.findKeysForLock(result.arrow!.lockId!);
          for (final k in keys) {
            _arrowComponents[k.id]?.playSubtlePulse(emphasizeKey: true);
          }
          _showBanner('Unlock the matching Key arrow first');
        }
        _publishSnapshot();

      case TapOutcomeKind.blocked:
        _combo = 0;
        _lives = math.max(0, _lives - 1);
        comp.playBlockedAnimation();
        if (result.blocker != null) {
          _arrowComponents[result.blocker!.id]?.playSubtlePulse();
        }
        unawaited(feedback.playBlocked());
        _publishSnapshot();

        if (_lives <= 0) {
          _triggerGameOver(reason: 'Out of hearts');
        }
    }
  }

  void _triggerLevelClear() {
    _isTransitioning = true;
    _isPlaying = false;
    _activeHint = null;

    // Award a crisp level bonus for remaining lives.
    _score += _lives * 25;
    if (_mode == GameMode.blitz) {
      unawaited(storage.setBestBlitzScore(_score));
    }
    unawaited(storage.setHighScore(_score));
    unawaited(storage.setCurrentLevel(_levelNumber + 1));

    unawaited(feedback.playLevelClear());

    final center = Vector2(_boardRect.center.dx, _boardRect.center.dy);
    add(
      ParticleBurstComponent.levelClear(
        origin: center,
        colors: [
          _palette.accent,
          _palette.ink,
          _palette.keyLockColors.first,
          _palette.success,
        ],
        boardSize: _boardRect.width,
      ),
    );

    _publishSnapshot();

    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (!isMounted) return;
      overlays.remove(overlayHud);
      overlays.add(overlayWin);
    });
  }

  void _triggerGameOver({required String reason}) {
    _isTransitioning = true;
    _isPlaying = false;
    _activeHint = null;
    _showBanner(reason);

    if (_mode == GameMode.blitz) {
      unawaited(storage.setBestBlitzScore(_score));
    }
    unawaited(storage.setHighScore(_score));
    unawaited(feedback.playGameOver());
    _publishSnapshot();

    Future<void>.delayed(const Duration(milliseconds: 360), () {
      if (!isMounted) return;
      overlays.remove(overlayHud);
      overlays.add(overlayLose);
    });
  }

  void _clearHintHighlight() {
    if (_activeHint != null) {
      _arrowComponents[_activeHint!.arrow.id]?.setHint(false);
      _activeHint = null;
    }
  }

  void _showBanner(String message) {
    _statusBanner = message;
    _statusBannerTimer = 2.0;
  }

  // ---------------------------------------------------------------------------
  // Responsive Board Layout Geometry
  // ---------------------------------------------------------------------------

  void _recomputeLayout() {
    final n = _engine?.gridSize ?? 4;
    if (size.x <= 0 || size.y <= 0) return;

    // Leave generous vertical breathing room for top HUD and bottom action bar.
    final horizontalMargin = math.max(20.0, size.x * 0.065);
    final topReserve = math.max(108.0, size.y * 0.145);
    final bottomReserve = math.max(104.0, size.y * 0.145);

    final availW = math.max(120.0, size.x - horizontalMargin * 2);
    final availH = math.max(120.0, size.y - topReserve - bottomReserve);
    final boardOuterSize = math.min(availW, math.min(availH, 540.0));

    _boardPadding = (boardOuterSize * 0.055).clamp(12.0, 22.0);
    _cellSize = (boardOuterSize - _boardPadding * 2) / n;

    final left = (size.x - boardOuterSize) * 0.5;
    final top = topReserve + (availH - boardOuterSize) * 0.45;
    _boardRect = Rect.fromLTWH(left, top, boardOuterSize, boardOuterSize);
  }

  void _layoutAllArrows() {
    for (final comp in _arrowComponents.values) {
      comp.updateLayout(
        newHomePosition: cellCenter(comp.entity.row, comp.entity.col),
        newCellSize: _cellSize,
      );
    }
  }

  Vector2 cellCenter(int row, int col) {
    return Vector2(
      _boardRect.left + _boardPadding + (col + 0.5) * _cellSize,
      _boardRect.top + _boardPadding + (row + 0.5) * _cellSize,
    );
  }

  Vector2 _computeExitPosition(ArrowEntity arrow) {
    final origin = cellCenter(arrow.row, arrow.col);
    final travel = math.max(size.x, size.y) * 0.72 + _cellSize * 2;
    return Vector2(
      origin.x + arrow.direction.dCol * travel,
      origin.y + arrow.direction.dRow * travel,
    );
  }

  void _publishSnapshot() {
    hudNotifier.value = _buildSnapshot();
  }

  HudSnapshot _buildSnapshot() {
    final level = _currentLevel;
    return HudSnapshot(
      levelNumber: _levelNumber,
      levelTitle: level?.title,
      mode: _mode,
      lives: _lives,
      maxLives: maxLives,
      score: _score,
      highScore: math.max(storage.highScore, _score),
      bestBlitzScore:
          _mode == GameMode.blitz ? math.max(storage.bestBlitzScore, _score) : storage.bestBlitzScore,
      combo: _combo,
      maxCombo: _maxCombo,
      remainingArrows: _engine?.remainingCount ?? 0,
      totalArrows: _totalArrows,
      canUndo: _engine?.canUndo ?? false,
      blitzSecondsLeft: _blitzSecondsLeft,
      palette: _palette,
      unlockedThemeIds: storage.unlockedThemeIds,
      soundEnabled: feedback.soundEnabled,
      hapticsEnabled: feedback.hapticsEnabled,
      isPlaying: _isPlaying,
      hasKeyLock: level?.hasKeyLock ?? false,
      hasPivots: level?.hasPivots ?? false,
      statusBanner: _statusBanner,
      bonusTimePulse: _bonusTimePulse,
    );
  }
}
