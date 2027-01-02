import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart' show WidgetsBinding;

import '../theme/arrow_skins.dart';
import '../theme/palette.dart';
import '../ui/widgets/game_transition_loader.dart';
import 'components/arrow_component.dart';
import 'components/combo_popup.dart';
import 'components/deflector_component.dart';
import 'components/particle_burst.dart';
import 'logic/arrow_model.dart';
import 'logic/board_engine.dart';
import 'logic/daily_puzzle_service.dart';
import 'logic/level_generator.dart';
import 'logic/star_rating.dart';
import 'services/cloud_sync_service.dart';
import 'services/economy_service.dart';
import 'services/feedback_service.dart';
import 'services/milestone_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

/// Immutable UI snapshot published via [ValueNotifier] so thin Flutter overlays
/// stay reactive without ever triggering gameplay `setState()` loops.
@immutable
class HudSnapshot {
  final int levelNumber;
  final int maxUnlockedLevel;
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
  final bool showSeasonalEffects;
  final ArrowSoundStyle soundStyle;
  final bool remindersEnabled;
  final int reminderFrequency;
  final bool notificationsPermitted;
  final bool hasPromptedReminders;
  final bool isPlaying;
  final bool isOnHome;
  final bool hasKeyLock;
  final bool hasPivots;
  final bool hasDeflectors;
  final bool hasFragileMirrors;
  final bool hasTwins;
  final bool isBossLevel;
  final int currentMoves;
  final int parMoves;
  final bool isDeadlocked;
  final String? gameOverReason;
  final String? statusBanner;
  final String? spotlightHint;
  final String? spotlightMechanic;
  final int bonusTimePulse;
  final int mistakesMade;
  final int hintsUsed;
  final int remainingDailyHints;
  final int earnedStars;
  final bool isNewBestStars;
  final Map<int, int> levelStars;
  final int totalStars;
  final int perfectLevelsCount;
  final bool hasSavedBoard;
  final int savedArrowsLeft;
  final GameMode? savedBoardMode;
  final bool isDailyPuzzle;
  final int dailyNumber;
  final String todayDateKey;
  final int todayDailyNumber;
  final bool isTodayDailyCompleted;
  final int todayDailyStars;
  final int currentDailyStreak;
  final int longestDailyStreak;
  final List<String> completedDailyDates;
  final Map<String, int> dailyStars;
  final int totalLevelsCleared;
  final int totalArrowsCleared;
  final int longestFlowCombo;
  final int perfectBoardsCount;
  final int totalDailyCompleted;
  final int totalCoins;
  final int levelScore;
  final int lastCoinsEarned;
  final List<String> unlockedArrowSkins;
  final String equippedArrowSkinId;
  final List<Milestone> milestones;
  final bool hasUnclaimedMilestones;
  final bool isCloudSignedIn;
  final bool hasChosenGuestMode;
  final String? cloudDisplayName;
  final String? cloudPhotoUrl;

  const HudSnapshot({
    required this.levelNumber,
    required this.maxUnlockedLevel,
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
    this.showSeasonalEffects = true,
    this.soundStyle = ArrowSoundStyle.zip,
    this.remindersEnabled = true,
    this.reminderFrequency = 3,
    this.notificationsPermitted = true,
    this.hasPromptedReminders = false,
    required this.isPlaying,
    this.isOnHome = true,
    required this.hasKeyLock,
    required this.hasPivots,
    this.hasDeflectors = false,
    this.hasFragileMirrors = false,
    this.hasTwins = false,
    this.isBossLevel = false,
    this.currentMoves = 0,
    this.parMoves = 0,
    this.isDeadlocked = false,
    this.gameOverReason,
    this.statusBanner,
    this.spotlightHint,
    this.spotlightMechanic,
    this.bonusTimePulse = 0,
    this.mistakesMade = 0,
    this.hintsUsed = 0,
    this.remainingDailyHints = StorageService.maxDailyHints,
    this.earnedStars = 0,
    this.isNewBestStars = false,
    this.levelStars = const {},
    this.totalStars = 0,
    this.perfectLevelsCount = 0,
    this.hasSavedBoard = false,
    this.savedArrowsLeft = 0,
    this.savedBoardMode,
    this.isDailyPuzzle = false,
    this.dailyNumber = 1,
    this.todayDateKey = '',
    this.todayDailyNumber = 1,
    this.isTodayDailyCompleted = false,
    this.todayDailyStars = 0,
    this.currentDailyStreak = 0,
    this.longestDailyStreak = 0,
    this.completedDailyDates = const [],
    this.dailyStars = const {},
    this.totalLevelsCleared = 0,
    this.totalArrowsCleared = 0,
    this.longestFlowCombo = 0,
    this.perfectBoardsCount = 0,
    this.totalDailyCompleted = 0,
    this.totalCoins = 0,
    this.levelScore = 0,
    this.lastCoinsEarned = 0,
    this.unlockedArrowSkins = const ['classic_slate'],
    this.equippedArrowSkinId = 'classic_slate',
    this.milestones = const [],
    this.hasUnclaimedMilestones = false,
    this.isCloudSignedIn = false,
    this.hasChosenGuestMode = false,
    this.cloudDisplayName,
    this.cloudPhotoUrl,
  });

  int get arrowsCleared => math.max(0, totalArrows - remainingArrows);

  double get progress =>
      totalArrows == 0 ? 1.0 : ((totalArrows - remainingArrows) / totalArrows).clamp(0.0, 1.0);
}

/// Lightweight transient state for a single 5×+ Flow Combo radial ripple
/// rendered in one pass inside [_BoardSurfaceComponent].
class ComboRipple {
  final Offset origin;
  final Color color;
  final double duration;
  final double delay;
  double age = 0.0;

  ComboRipple({
    required this.origin,
    required this.color,
    this.duration = 0.45,
    this.delay = 0.0,
  });

  bool get isExpired => age >= delay + duration;

  /// Normalized animation progress in `[0.0, 1.0]`, or negative while delayed.
  double get progress => (age - delay) / duration;
}

/// Renders the minimalist paper board surface, subtle corner shadow, grid dots,
/// 5×+ Flow Combo radial ripples, and optional calm hint ray preview on the
/// Flame Canvas.
class _BoardSurfaceComponent extends PositionComponent {
  final ArrowFlowGame gameRef;

  final Paint _shadowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _bgPaint = Paint()..style = PaintingStyle.fill;
  final Paint _borderPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _dotPaint = Paint()..style = PaintingStyle.fill;
  final Paint _rippleWavePaint = Paint()..style = PaintingStyle.fill;
  final Paint _rippleRingPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _rayPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _twinLinkPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Path _rayPath = Path();

  _BoardSurfaceComponent(this.gameRef) : super(priority: 1);

  @override
  void render(Canvas canvas) {
    final rect = gameRef.boardRect;
    if (rect.width <= 0 || rect.height <= 0) return;

    final palette = gameRef.palette;
    final radius = Radius.circular((gameRef.cellSize * 0.42).clamp(16.0, 26.0));
    final outer = RRect.fromRectAndRadius(rect, radius);

    _shadowPaint.color = palette.shadow;
    canvas.drawRRect(outer.shift(const Offset(0, 6)), _shadowPaint);

    _bgPaint.color = gameRef.isBossLevel
        ? (palette.isDark
            ? Color.lerp(palette.boardSurface, const Color(0xFF0A0805), 0.22)!
            : Color.lerp(palette.boardSurface, const Color(0xFFFEF8EC), 0.28)!)
        : palette.boardSurface;
    canvas.drawRRect(outer, _bgPaint);

    if (gameRef.isBossLevel) {
      final masterGold = palette.starGold;
      _borderPaint
        ..color = masterGold.withValues(alpha: palette.isDark ? 0.34 : 0.26)
        ..strokeWidth = 6.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.0);
      canvas.drawRRect(outer, _borderPaint);

      _borderPaint
        ..maskFilter = null
        ..color = masterGold.withValues(alpha: palette.isDark ? 0.85 : 0.78)
        ..strokeWidth = 2.2;
      canvas.drawRRect(outer, _borderPaint);
    } else {
      _borderPaint
        ..maskFilter = null
        ..color = palette.boardBorder
        ..strokeWidth = 1.4;
      canvas.drawRRect(outer, _borderPaint);
    }

    final engine = gameRef.engine;
    if (engine == null) return;

    // 5×+ Flow Combo radial chain ripples, clipped cleanly inside the board.
    final ripples = gameRef.comboRipples;
    if (ripples.isNotEmpty) {
      final maxRadius = math.max(rect.width, rect.height) * 0.72;
      canvas.save();
      canvas.clipRRect(outer);
      for (final ripple in ripples) {
        final rawT = ripple.progress;
        if (rawT < 0.0 || rawT > 1.0) continue;
        final eased = Curves.easeOutCubic.transform(rawT);
        final alpha = 0.35 * (1.0 - eased);
        final r = gameRef.cellSize * 0.35 + maxRadius * eased;

        _rippleWavePaint.color = ripple.color.withValues(alpha: alpha * 0.36);
        canvas.drawCircle(ripple.origin, r, _rippleWavePaint);

        _rippleRingPaint
          ..color = ripple.color.withValues(alpha: alpha)
          ..strokeWidth = (2.8 - 1.4 * eased).clamp(1.2, 2.8);
        canvas.drawCircle(ripple.origin, r, _rippleRingPaint);
      }
      canvas.restore();
    }

    final cell = gameRef.cellSize;
    final dotR = (cell * 0.042).clamp(1.6, 3.0);
    _dotPaint.color = palette.gridDot.withValues(alpha: 0.72);
    for (var r = 0; r < engine.rows; r++) {
      for (var c = 0; c < engine.cols; c++) {
        final center = gameRef.cellCenter(r, c);
        canvas.drawCircle(Offset(center.x, center.y), dotR, _dotPaint);
      }
    }

    // Draw subtle low-opacity dashed glowing link lines between twin pairs.
    final drawnGroups = <String>{};
    for (final arrow in engine.activeArrows) {
      final groupId = arrow.twinGroupId;
      if (groupId == null || !drawnGroups.add(groupId)) continue;
      final partner = engine.getTwinPartner(arrow);
      if (partner == null) continue;

      final p1 = gameRef.cellCenter(arrow.row, arrow.col);
      final p2 = gameRef.cellCenter(partner.row, partner.col);
      final isPulsing = gameRef.pulsingTwinGroupId == groupId && gameRef.twinPulseAlpha > 0.01;
      final pulseStrength = isPulsing ? gameRef.twinPulseAlpha : 0.0;

      final linkColor = isPulsing
          ? Color.lerp(palette.twin, palette.error, pulseStrength * 0.85)!
          : palette.twin;
      final baseAlpha = 0.24 + pulseStrength * 0.68;
      final strokeW = (cell * 0.04).clamp(1.6, 2.8) + pulseStrength * 2.2;

      _twinLinkPaint
        ..color = linkColor.withValues(alpha: baseAlpha)
        ..strokeWidth = strokeW;
      _drawDashedLine(
        canvas,
        Offset(p1.x, p1.y),
        Offset(p2.x, p2.y),
        dashLength: (cell * 0.14).clamp(5.0, 9.0),
        gapLength: (cell * 0.11).clamp(4.0, 7.0),
        paint: _twinLinkPaint,
      );

      if (isPulsing) {
        _twinLinkPaint
          ..color = linkColor.withValues(alpha: pulseStrength * 0.28)
          ..strokeWidth = strokeW * 2.4;
        canvas.drawLine(Offset(p1.x, p1.y), Offset(p2.x, p2.y), _twinLinkPaint);
      }
    }

    // Hint ray preview (follows deflector mirror bounces cleanly).
    final hint = gameRef.activeHint;
    if (hint != null && !hint.requiresRotation) {
      final arrow = engine.getArrowById(hint.arrow.id);
      if (arrow != null) {
        final trace = engine.traceRay(arrow);
        final start = gameRef.cellCenter(arrow.row, arrow.col);
        _rayPath
          ..reset()
          ..moveTo(start.x, start.y);

        for (final wp in trace.bounceWaypoints) {
          final center = gameRef.cellCenter(wp.cell.row, wp.cell.col);
          _rayPath.lineTo(center.x, center.y);
        }

        final lastCenter = gameRef.cellCenter(trace.lastCell.row, trace.lastCell.col);
        final endX = switch (trace.exitDirection) {
          Direction.right => rect.right + cell * 0.10,
          Direction.left => rect.left - cell * 0.10,
          _ => lastCenter.x,
        };
        final endY = switch (trace.exitDirection) {
          Direction.down => rect.bottom + cell * 0.10,
          Direction.up => rect.top - cell * 0.10,
          _ => lastCenter.y,
        };
        _rayPath.lineTo(endX, endY);

        final pulse = 0.5 + 0.5 * math.sin(gameRef.elapsedTime * 4.5);
        _rayPaint
          ..color = palette.hintGlow.withValues(alpha: 0.16 + pulse * 0.18)
          ..strokeWidth = (cell * 0.06).clamp(2.0, 4.0);
        canvas.drawPath(_rayPath, _rayPaint);
      }
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end, {
    required double dashLength,
    required double gapLength,
    required Paint paint,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance < 0.001) return;

    final ux = dx / distance;
    final uy = dy / distance;
    var walked = 0.0;

    while (walked < distance) {
      final segEnd = math.min(walked + dashLength, distance);
      canvas.drawLine(
        Offset(start.dx + ux * walked, start.dy + uy * walked),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      walked += dashLength + gapLength;
    }
  }
}

LevelData _generateLevelInIsolate(int levelNumber) {
  return const LevelGenerator().generateLevel(levelNumber);
}

LevelData _generateDailyPuzzleInIsolate(DateTime date) {
  return const DailyPuzzleService().generateDailyPuzzle(date: date);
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

  /// Time window (in seconds) within which the next arrow escape must occur
  /// to continue the active Flow Combo chain.
  static const double comboWindowSeconds = 2.6;

  final LevelGenerator levelGenerator;
  final DailyPuzzleService dailyPuzzleService;
  final FeedbackService feedback;
  final NotificationService notifications;
  final StorageService storage;
  final CloudSyncService cloudSync;

  BoardEngine? _engine;
  LevelData? _currentLevel;
  final Map<String, ArrowComponent> _arrowComponents = {};
  final Map<String, DeflectorComponent> _deflectorComponents = {};
  late final _BoardSurfaceComponent _boardSurface;

  ArrowPalette _palette = ArrowPalette.obsidianFlow;
  ArrowSkin _equippedArrowSkin = ArrowSkin.classicSlate;
  List<String> _cachedUnlockedArrowSkins = const ['classic_slate'];
  int _cachedTotalCoins = 0;
  int _levelScore = 0;
  int _lastCoinsEarned = 0;
  GameMode _mode = GameMode.zen;
  int _levelNumber = 1;
  int _lives = maxLives;
  int _score = 0;
  int _combo = 0;
  double _comboTimer = 0.0;
  int _maxCombo = 0;
  int _totalArrows = 0;
  int _currentMoves = 0;
  int _parMoves = 0;
  bool _isBossLevel = false;
  int _mistakesMade = 0;
  int _hintsUsed = 0;
  int _cachedRemainingDailyHints = StorageService.maxDailyHints;
  int _earnedStars = 0;
  bool _isNewBestStars = false;
  Map<int, int> _cachedLevelStars = const {};
  int _cachedTotalStars = 0;
  int _cachedPerfectLevelsCount = 0;
  List<String> _cachedCompletedDailyDates = const [];
  Map<String, int> _cachedDailyStars = const {};
  int _cachedCurrentStreak = 0;
  int _cachedLongestStreak = 0;
  int _cachedTotalArrowsCleared = 0;
  int _cachedLongestFlowCombo = 0;
  bool _cachedRemindersEnabled = true;
  int _cachedReminderFrequency = 3;
  bool _notificationsPermitted = true;
  bool _cachedHasPromptedReminders = false;
  bool _cachedShowSeasonalEffects = true;
  bool _isDailyPuzzle = false;
  DateTime? _dailyDate;
  String? _dailyDateKey;
  int _dailyNumber = 1;
  SavedBoardState? _savedBoardState;
  double _blitzSecondsLeft = blitzInitialSeconds;
  int _lastDisplayedSecond = 60;
  int _bonusTimePulse = 0;
  bool _isPlaying = false;
  bool _isOnHome = true;
  bool _isTransitioning = false;
  bool _isUiTransitioning = false;
  bool _isGuidePaused = false;
  bool _suppressTipsOnce = false;
  bool _isDeadlocked = false;
  final List<String> _pendingMechanicQueue = [];
  String? _gameOverReason;
  HintSuggestion? _activeHint;
  String? _statusBanner;
  double _statusBannerTimer = 0;
  String? _spotlightMechanic;
  String? _spotlightArrowId;
  String? _spotlightHint;
  String? _pulsingTwinGroupId;
  double _twinPulseAlpha = 0;
  double _elapsedTime = 0;
  final List<ComboRipple> _comboRipples = [];
  final List<ComboPopupComponent> _comboPopupPool = [];
  static const int _maxComboPopupPool = 6;
  List<Milestone> _cachedMilestones = const [];
  double _milestoneToastTimer = 0;

  // Layout geometry computed dynamically in _recomputeLayout().
  Rect _boardRect = Rect.zero;
  double _cellSize = 56;
  double _boardPadding = 16;

  /// Reactive snapshot consumed strictly by thin Flutter overlays.
  late final ValueNotifier<HudSnapshot> hudNotifier;

  /// Reactive active theme ID consumed by the Theme Picker sheet.
  late final ValueNotifier<String> themeIdNotifier;

  /// Reactive active arrow-exit sound style consumed by the Sound Picker sheet.
  late final ValueNotifier<ArrowSoundStyle> soundStyleNotifier;

  /// Reactive pending contextual mechanic tip key (`'key_lock'`, `'pivot'`,
  /// `'deflector'`, `'twin'`) shown once on first encounter.
  final ValueNotifier<String?> pendingMechanicTipNotifier =
      ValueNotifier<String?>(null);

  /// Incremented when a celebratory seasonal flyby pass should launch
  /// immediately (e.g., on a 5x+ Flow Combo or level win).
  final ValueNotifier<int> seasonalFlybyTriggerNotifier =
      ValueNotifier<int>(0);

  /// Reactive toast notification for newly unlocked offline milestones.
  final ValueNotifier<Milestone?> milestoneToastNotifier =
      ValueNotifier<Milestone?>(null);

  /// Reactive state driving the theme-aware [GameTransitionLoader] overlay.
  final ValueNotifier<TransitionOverlayState> transitionLoaderNotifier =
      ValueNotifier<TransitionOverlayState>(
        const TransitionOverlayState.hidden(),
      );

  /// Incremented whenever the player loses a heart on a blocked arrow tap,
  /// triggering the broken-heart split pop and subtle border vignette pulse.
  final ValueNotifier<int> heartLossTriggerNotifier = ValueNotifier<int>(0);

  /// Incremented when the player taps Hint with `0` daily hints remaining,
  /// triggering the subtle horizontal shake animation on the Hint button.
  final ValueNotifier<int> hintDeniedTriggerNotifier = ValueNotifier<int>(0);

  ArrowFlowGame({
    LevelGenerator? levelGenerator,
    DailyPuzzleService? dailyPuzzleService,
    FeedbackService? feedback,
    NotificationService? notifications,
    StorageService? storage,
    CloudSyncService? cloudSync,
  }) : levelGenerator = levelGenerator ?? const LevelGenerator(),
       dailyPuzzleService = dailyPuzzleService ?? const DailyPuzzleService(),
       feedback = feedback ?? FeedbackService(),
       notifications = notifications ?? NotificationService.instance,
       storage = storage ?? StorageService(),
       cloudSync = cloudSync ?? CloudSyncService.instance {
    themeIdNotifier = ValueNotifier<String>(_palette.id);
    soundStyleNotifier = ValueNotifier<ArrowSoundStyle>(this.feedback.soundStyle);
    hudNotifier = ValueNotifier<HudSnapshot>(_buildSnapshot());
  }

  BoardEngine? get engine => _engine;
  ArrowPalette get palette => _palette;
  ArrowSkin get equippedArrowSkin => _equippedArrowSkin;
  Rect get boardRect => _boardRect;
  double get cellSize => _cellSize;
  HintSuggestion? get activeHint => _activeHint;
  double get elapsedTime => _elapsedTime;
  GameMode get mode => _mode;
  bool get isBossLevel => _isBossLevel;
  int get currentMoves => _currentMoves;
  int get parMoves => _parMoves;
  String? get pulsingTwinGroupId => _pulsingTwinGroupId;
  double get twinPulseAlpha => _twinPulseAlpha;
  List<ComboRipple> get comboRipples => _comboRipples;
  bool get isUiTransitioning => _isUiTransitioning;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await storage.initialize();
    feedback.soundEnabled = storage.soundEnabled;
    feedback.hapticsEnabled = storage.hapticsEnabled;
    _cachedShowSeasonalEffects = storage.showSeasonalEffects;
    feedback.soundStyle = ArrowSoundStyle.fromId(storage.selectedSoundStyleId);
    soundStyleNotifier.value = feedback.soundStyle;
    // Preload audio pools in the background during onLoad so the home screen
    // appears instantly and all pools are warm before the first tap.
    unawaited(feedback.initialize());

    _palette = ArrowPalette.byId(storage.selectedThemeId);
    themeIdNotifier.value = _palette.id;
    _levelNumber = storage.currentLevel;
    _syncStarStatsFromStorage();
    _syncDailyAndPersonalStatsFromStorage();
    _syncReminderPrefsFromStorage();
    _syncEconomyAndSkinsFromStorage();
    _syncMilestonesFromStorage();
    _cachedRemainingDailyHints = await storage.ensureDailyHintsFresh();
    _savedBoardState = storage.loadSavedBoardStateFor(levelNumber: _levelNumber);

    // Initialize local notifications silently (never prompts permission on launch).
    unawaited(
      notifications.initialize().then((_) async {
        _notificationsPermitted = await notifications.areNotificationsEnabled();
        await notifications.rescheduleReminders(storage: storage);
        _publishSnapshot();
      }),
    );

    // Initialize optional Firebase Cloud Save silently in the background.
    // Gameplay remains 100% offline-first even if Firebase is unconfigured.
    cloudSync.stateNotifier.addListener(_onCloudAuthStateChanged);
    unawaited(
      cloudSync.initialize(storage: storage).then((ready) {
        if (!ready || !isMounted) return;
        _refreshAfterCloudMerge();
      }),
    );

    _boardSurface = _BoardSurfaceComponent(this);
    add(_boardSurface);

    // Preload the player's current board behind the minimalist home overlay
    // so the app feels alive immediately on launch.
    _loadLevelInternal(_levelNumber, resetScore: true, markPlaying: false);
    _isOnHome = true;
    overlays.add(overlayHome);
    _publishSnapshot();
  }

  @override
  void onRemove() {
    cloudSync.stateNotifier.removeListener(_onCloudAuthStateChanged);
    unawaited(feedback.dispose());
    super.onRemove();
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

    if (_milestoneToastTimer > 0) {
      _milestoneToastTimer -= dt;
      if (_milestoneToastTimer <= 0) {
        _milestoneToastTimer = 0;
        milestoneToastNotifier.value = null;
      }
    }

    if (_twinPulseAlpha > 0) {
      _twinPulseAlpha = math.max(0.0, _twinPulseAlpha - dt * 1.65);
      if (_twinPulseAlpha <= 0) {
        _pulsingTwinGroupId = null;
      }
    }

    if (_comboRipples.isNotEmpty) {
      for (final ripple in _comboRipples) {
        ripple.age += dt;
      }
      _comboRipples.removeWhere((r) => r.isExpired);
    }

    if (_combo > 0 &&
        _isPlaying &&
        !_isTransitioning &&
        !_isUiTransitioning &&
        !_isGuidePaused) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) {
        _comboTimer = 0.0;
        _combo = 0;
        feedback.resetCombo();
        _publishSnapshot();
      }
    }

    if (_isPlaying &&
        !_isTransitioning &&
        !_isUiTransitioning &&
        !_isGuidePaused &&
        _mode == GameMode.blitz) {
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

  /// Runs [task] behind the game-friendly [GameTransitionLoader] overlay:
  /// 1. Shows the overlay immediately and guards against double-taps.
  /// 2. Yields a frame so Flutter paints the loader before heavy work.
  /// 3. Executes [task] (e.g. isolate level generation / board rebuild).
  /// 4. Smoothly fades the overlay out (`~160ms`).
  Future<void> _runWithTransitionLoader({
    required String label,
    required Future<void> Function() task,
  }) async {
    if (_isUiTransitioning) return;
    _isUiTransitioning = true;
    transitionLoaderNotifier.value = TransitionOverlayState(
      isVisible: true,
      label: label,
    );

    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!isMounted) return;
      await task();
    } finally {
      transitionLoaderNotifier.value = const TransitionOverlayState.hidden();
      await Future<void>.delayed(const Duration(milliseconds: 160));
      _isUiTransitioning = false;
    }
  }

  void startGame({
    GameMode? selectedMode,
    int? levelOverride,
    bool forceRestart = false,
  }) {
    if (_isUiTransitioning) return;
    final targetMode = selectedMode ?? _mode;
    final targetLevel = levelOverride ?? _levelNumber;

    // Resume from mid-level snapshot when launching the current saved level
    // without an explicit restart or level switch.
    final saved = _savedBoardState;
    final canResume = !forceRestart &&
        levelOverride == null &&
        saved != null &&
        saved.levelNumber == targetLevel &&
        saved.mode == targetMode &&
        saved.isValid;

    _mode = targetMode;
    _levelNumber = targetLevel;
    _isDailyPuzzle = false;
    _dailyDate = null;
    _dailyDateKey = null;
    _isTransitioning = false;
    _isOnHome = false;

    overlays.remove(overlayHome);
    overlays.remove(overlayWin);
    overlays.remove(overlayLose);
    overlays.add(overlayHud);

    if (canResume) {
      _restoreFromSavedState(saved);
      return;
    }

    _clearSavedBoardState();
    _score = 0;
    _blitzSecondsLeft = blitzInitialSeconds;
    _lastDisplayedSecond = blitzInitialSeconds.ceil();
    _loadLevelInternal(targetLevel, resetScore: true, markPlaying: true);
  }

  /// Launches the deterministic offline Daily Puzzle without disturbing the
  /// player's campaign level progress or saved mid-level campaign board.
  Future<void> startDailyPuzzle({DateTime? date}) async {
    final targetDate = DailyPuzzleService.normalizeDate(date ?? DateTime.now());
    await _runWithTransitionLoader(
      label: 'Loading Daily Puzzle...',
      task: () async {
        final dailyLevel = await compute(
          _generateDailyPuzzleInIsolate,
          targetDate,
        );
        if (!isMounted) return;

        _isDailyPuzzle = true;
        _dailyDate = targetDate;
        _dailyDateKey = DailyPuzzleService.dateKey(targetDate);
        _dailyNumber = DailyPuzzleService.dailyNumber(targetDate);
        _mode = GameMode.zen;
        _isTransitioning = false;
        _isOnHome = false;
        _score = 0;

        overlays.remove(overlayHome);
        overlays.remove(overlayWin);
        overlays.remove(overlayLose);
        overlays.add(overlayHud);

        _loadCustomLevelInternal(
          dailyLevel,
          resetScore: true,
          markPlaying: true,
        );
      },
    );
  }

  /// Called by [WidgetsBindingObserver] when the app enters background/inactive.
  void saveActiveGameIfNeeded() {
    if (_isDailyPuzzle) return;
    if (_isPlaying && !_isTransitioning && _engine != null && !_engine!.isCleared && _lives > 0) {
      _persistBoardState();
    }
  }

  void setGuidePaused(bool paused) {
    _isGuidePaused = paused;
  }

  void suppressTipsForNextLoad() {
    _suppressTipsOnce = true;
  }

  Future<void> markAllMechanicsSeen() async {
    await storage.markMechanicSeen('key_lock');
    await storage.markMechanicSeen('pivot');
    await storage.markMechanicSeen('deflector');
    await storage.markMechanicSeen('twin');
    await storage.markMechanicSeen('fragile_mirror');
  }

  void dismissMechanicTip(String mechanicKey) {
    unawaited(storage.markMechanicSeen(mechanicKey));
    _pendingMechanicQueue.clear();
    pendingMechanicTipNotifier.value = null;
    _isGuidePaused = false;
    _activateSpotlightForMechanic(mechanicKey);
    _publishSnapshot();
  }

  void _activateSpotlightForMechanic(String mechanicKey) {
    _clearSpotlight();
    final engine = _engine;
    if (engine == null || !_isPlaying || _isDailyPuzzle) return;

    ArrowEntity? target;
    String? hintText;
    Color? color;

    switch (mechanicKey) {
      case 'key_lock':
        for (final arrow in engine.activeArrows) {
          if (arrow.type == ArrowType.key) {
            target = arrow;
            break;
          }
        }
        hintText = 'Tap the Key first';
        color = _palette.theme.keyArrowColor;
      case 'pivot':
        for (final arrow in engine.activeArrows) {
          if (arrow.type == ArrowType.pivot) {
            target = arrow;
            break;
          }
        }
        hintText = 'Tap to rotate';
        color = _palette.theme.pivotArrowColor;
      case 'deflector':
        for (final arrow in engine.activeArrows) {
          final trace = engine.traceRay(arrow);
          if (trace.isClear && trace.bounceWaypoints.isNotEmpty) {
            target = arrow;
            break;
          }
        }
        hintText = 'Watch the bounce';
        color = _palette.theme.deflectorColor;
      case 'twin':
        for (final arrow in engine.activeArrows) {
          if (arrow.isTwin && engine.canEscape(arrow)) {
            target = arrow;
            break;
          }
        }
        target ??= engine.activeArrows
            .cast<ArrowEntity?>()
            .firstWhere((a) => a != null && a.isTwin, orElse: () => null);
        hintText = 'Both fly together';
        color = _palette.theme.twinLinkColor;
    }

    if (target == null || hintText == null) return;
    _spotlightMechanic = mechanicKey;
    _spotlightArrowId = target.id;
    _spotlightHint = hintText;
    _arrowComponents[target.id]?.setSpotlight(true, color: color);
  }

  void _clearSpotlight() {
    if (_spotlightArrowId != null) {
      _arrowComponents[_spotlightArrowId]?.setSpotlight(false);
    }
    _spotlightMechanic = null;
    _spotlightArrowId = null;
    _spotlightHint = null;
  }

  void _checkFirstEncounterMechanics(LevelData level) {
    if (_suppressTipsOnce) {
      _suppressTipsOnce = false;
      _pendingMechanicQueue.clear();
      pendingMechanicTipNotifier.value = null;
      return;
    }

    final seen = storage.seenMechanics;
    _pendingMechanicQueue.clear();
    if (level.hasKeyLock && !seen.contains('key_lock')) {
      _pendingMechanicQueue.add('key_lock');
    } else if (level.hasPivots && !seen.contains('pivot')) {
      _pendingMechanicQueue.add('pivot');
    } else if (level.hasDeflectors && !seen.contains('deflector')) {
      _pendingMechanicQueue.add('deflector');
    } else if (level.hasTwins && !seen.contains('twin')) {
      _pendingMechanicQueue.add('twin');
    } else if (level.hasFragileMirrors && !seen.contains('fragile_mirror')) {
      _pendingMechanicQueue.add('fragile_mirror');
    }

    if (_pendingMechanicQueue.isNotEmpty) {
      _isGuidePaused = true;
      pendingMechanicTipNotifier.value = _pendingMechanicQueue.first;
    } else {
      pendingMechanicTipNotifier.value = null;
    }
  }

  Future<void> returnToHome() async {
    await _runWithTransitionLoader(
      label: 'Returning home...',
      task: () async {
        _isPlaying = false;
        _isOnHome = true;
        _isTransitioning = false;
        _isGuidePaused = false;
        _isDailyPuzzle = false;
        _dailyDate = null;
        _dailyDateKey = null;
        _pendingMechanicQueue.clear();
        pendingMechanicTipNotifier.value = null;
        _clearSpotlight();
        _activeHint = null;
        overlays.remove(overlayHud);
        overlays.remove(overlayWin);
        overlays.remove(overlayLose);
        overlays.add(overlayHome);
        _syncStarStatsFromStorage();
        _syncDailyAndPersonalStatsFromStorage();
        _syncMilestonesFromStorage();
        // Restore background board preview to the campaign level so home stays clean.
        final previewLevel = await compute(
          _generateLevelInIsolate,
          _levelNumber,
        );
        if (!isMounted) return;
        _loadCustomLevelInternal(
          previewLevel,
          resetScore: false,
          markPlaying: false,
        );
        _publishSnapshot();
      },
    );
  }

  Future<void> restartLevel() async {
    await _runWithTransitionLoader(
      label: 'Resetting board...',
      task: () async {
        _isTransitioning = false;
        overlays.remove(overlayWin);
        overlays.remove(overlayLose);
        overlays.add(overlayHud);

        if (_isDailyPuzzle && _dailyDate != null) {
          final dailyLevel = await compute(
            _generateDailyPuzzleInIsolate,
            _dailyDate!,
          );
          if (!isMounted) return;
          _loadCustomLevelInternal(
            dailyLevel,
            resetScore: true,
            markPlaying: true,
          );
          return;
        }

        _clearSavedBoardState();
        if (_mode == GameMode.blitz) {
          _blitzSecondsLeft = blitzInitialSeconds;
          _lastDisplayedSecond = blitzInitialSeconds.ceil();
          _score = 0;
        }
        final level = await compute(_generateLevelInIsolate, _levelNumber);
        if (!isMounted) return;
        _loadCustomLevelInternal(
          level,
          resetScore: _mode == GameMode.blitz,
          markPlaying: true,
        );
      },
    );
  }

  Future<void> nextLevel() async {
    final targetLevel = _levelNumber + 1;
    await _runWithTransitionLoader(
      label: 'Preparing Level $targetLevel...',
      task: () async {
        final level = await compute(_generateLevelInIsolate, targetLevel);
        if (!isMounted) return;

        _isTransitioning = false;
        _clearSavedBoardState();
        _levelNumber = targetLevel;
        unawaited(storage.setCurrentLevel(_levelNumber));

        overlays.remove(overlayWin);
        overlays.remove(overlayLose);
        overlays.add(overlayHud);

        if (_mode == GameMode.blitz) {
          // Ensure each Blitz board starts with at least the full 60s, while
          // rewarding fast clears with a small carry-over bonus (capped at 90s).
          _blitzSecondsLeft = math.min(
            90.0,
            math.max(blitzInitialSeconds, _blitzSecondsLeft + 15.0),
          );
          _lastDisplayedSecond = _blitzSecondsLeft.ceil();
        }

        _loadCustomLevelInternal(level, resetScore: false, markPlaying: true);
      },
    );
  }

  Future<void> triggerHint() async {
    if (!_isPlaying || _isTransitioning || _engine == null) return;

    // Re-check local date so midnight rollovers refill automatically even if
    // the app stays open across days.
    final freshRemaining = await storage.ensureDailyHintsFresh();
    _cachedRemainingDailyHints = freshRemaining;

    if (freshRemaining <= 0) {
      hintDeniedTriggerNotifier.value += 1;
      _showBanner('No hints left today — refills tomorrow');
      if (feedback.hapticsEnabled) {
        unawaited(HapticFeedback.lightImpact());
      }
      _publishSnapshot();
      return;
    }

    final suggestion = _engine!.findBestHint();
    if (suggestion == null) return;

    _cachedRemainingDailyHints = await storage.consumeDailyHint();
    _hintsUsed += 1;
    _clearHintHighlight();
    _activeHint = suggestion;
    final comp = _arrowComponents[suggestion.arrow.id];
    comp?.setHint(true, requiresRotation: suggestion.requiresRotation);
    comp?.playSubtlePulse();

    if (suggestion.requiresRotation) {
      _showBanner('Tap the curved Pivot arrow to rotate it');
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
    _comboTimer = 0.0;
    _currentMoves = math.max(0, _currentMoves - 1);

    if (record.isClear) {
      final undoPenalty = EconomyService.scoreForEscape(
        flowCombo: _combo,
        isTwinEscape: record.removedArrows.length >= 2,
      );
      _score = math.max(0, _score - undoPenalty);
      _levelScore = math.max(0, _levelScore - undoPenalty);
      unawaited(storage.setLevelScore(_levelScore));

      // Re-lock any arrows that were unlocked by this key.
      for (final lockedId in record.unlockedArrowIds) {
        final updated = _engine!.getArrowById(lockedId);
        if (updated != null) {
          _arrowComponents[lockedId]?.syncEntity(updated);
        }
      }

      // Restore shattered fragile mirrors.
      for (final defl in record.shatteredDeflectors) {
        final existing = _deflectorComponents.remove(defl.id);
        existing?.removeFromParent();
        final deflComp = DeflectorComponent(
          entity: defl,
          palette: _palette,
          homePosition: cellCenter(defl.row, defl.col),
          cellSize: _cellSize,
        );
        _deflectorComponents[defl.id] = deflComp;
        add(deflComp);
      }

      for (final restored in record.removedArrows) {
        // Remove any stray exiting component sharing the same ID.
        final existing = _arrowComponents[restored.id];
        existing?.removeFromParent();

        final comp = ArrowComponent(
          entity: restored,
          palette: _palette,
          skin: _equippedArrowSkin,
          homePosition: cellCenter(restored.row, restored.col),
          cellSize: _cellSize,
          onTapArrow: _handleArrowTap,
          entranceDelay: 0,
        );
        _arrowComponents[restored.id] = comp;
        add(comp);
        comp.playRestoreAnimation();
      }
    } else if (record.isRotation) {
      final before = record.rotatedBefore!;
      _arrowComponents[before.id]?.rotateTo(before, counterClockwise: true);
    }

    unawaited(feedback.playUndo());
    _persistBoardState();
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

  void toggleSeasonalEffects() {
    setShowSeasonalEffects(!_cachedShowSeasonalEffects);
  }

  void setShowSeasonalEffects(bool enabled) {
    _cachedShowSeasonalEffects = enabled;
    unawaited(storage.setShowSeasonalEffects(enabled));
    _publishSnapshot();
  }

  /// Awards the seasonal flyby tap easter egg bonus coins (offline).
  void awardSeasonalBonusCoins({
    int amount = EconomyService.seasonalFlybyBonusCoins,
  }) {
    if (amount <= 0) return;
    _cachedTotalCoins += amount;
    unawaited(storage.addCoins(amount));
    unawaited(feedback.playCoinTick());
    _publishSnapshot();
  }

  void _triggerSeasonalFlyby() {
    if (!_cachedShowSeasonalEffects) return;
    seasonalFlybyTriggerNotifier.value += 1;
  }

  void selectSoundStyle(ArrowSoundStyle style, {bool preview = true}) {
    feedback.soundStyle = style;
    soundStyleNotifier.value = style;
    unawaited(storage.setSelectedSoundStyle(style.id));
    if (preview) {
      unawaited(feedback.playSoundPreview(style));
    }
    _publishSnapshot();
  }

  /// Triggers the OS notification permission prompt once when the player
  /// first enters the home screen.
  Future<void> requestNotificationPermissionOnFirstHomeEntry() async {
    await notifications.initialize();
    if (_cachedHasPromptedReminders) {
      await refreshNotificationPermissionStatus();
      return;
    }

    _cachedHasPromptedReminders = true;
    _cachedRemindersEnabled = true;
    await storage.setHasPromptedReminders(true);
    await storage.setRemindersEnabled(true);

    var permitted = await notifications.areNotificationsEnabled();
    if (!permitted) {
      permitted = await notifications.requestPermissions();
    }
    _notificationsPermitted = permitted;

    if (permitted) {
      await notifications.rescheduleReminders(storage: storage);
    }
    _publishSnapshot();
  }

  /// Attempts to enable notifications from the Home screen when previously
  /// denied. Falls back to opening system notification settings if the OS
  /// permission dialog can no longer be shown.
  Future<void> enableNotificationsFromHome() async {
    final permitted = await toggleReminders(true);
    if (!permitted) {
      await notifications.openAppNotificationSettings();
    }
  }

  /// Enables or disables local daily reminder notifications.
  ///
  /// When enabling for the first time, requests the OS runtime notification
  /// permission (Android 13+ / iOS). Returns `true` if notifications are
  /// permitted after this call.
  Future<bool> toggleReminders(bool enabled) async {
    _cachedRemindersEnabled = enabled;
    _cachedHasPromptedReminders = true;
    await storage.setHasPromptedReminders(true);
    await storage.setRemindersEnabled(enabled);

    if (!enabled) {
      await notifications.cancelAll();
      _publishSnapshot();
      return false;
    }

    var permitted = await notifications.areNotificationsEnabled();
    if (!permitted) {
      permitted = await notifications.requestPermissions();
    }
    _notificationsPermitted = permitted;

    if (permitted) {
      await notifications.rescheduleReminders(storage: storage);
    }
    _publishSnapshot();
    return permitted;
  }

  /// Sets daily reminder frequency (`1`, `2`, or `3` times per day) and
  /// reschedules local notifications immediately.
  Future<void> setReminderFrequency(int frequency) async {
    final clamped = frequency.clamp(1, 3);
    _cachedReminderFrequency = clamped;
    _cachedRemindersEnabled = true;
    await storage.setReminderFrequency(clamped);
    await storage.setRemindersEnabled(true);

    if (!_cachedHasPromptedReminders) {
      _cachedHasPromptedReminders = true;
      await storage.setHasPromptedReminders(true);
      var permitted = await notifications.areNotificationsEnabled();
      if (!permitted) {
        permitted = await notifications.requestPermissions();
      }
      _notificationsPermitted = permitted;
    }

    if (_notificationsPermitted) {
      await notifications.rescheduleReminders(storage: storage);
    }
    _publishSnapshot();
  }

  /// Dismisses the soft post-level reminder prompt without requesting OS permission.
  Future<void> dismissReminderPrompt() async {
    _cachedHasPromptedReminders = true;
    _cachedRemindersEnabled = false;
    await storage.setHasPromptedReminders(true);
    await storage.setRemindersEnabled(false);
    await notifications.cancelAll();
    _publishSnapshot();
  }

  /// Opens the Android system notification settings screen for ArrowFlow.
  Future<bool> openNotificationSettings() {
    return notifications.openAppNotificationSettings();
  }

  /// Re-checks OS notification permission and re-syncs schedules when the app
  /// returns to the foreground (e.g., after returning from system Settings).
  Future<void> refreshNotificationPermissionStatus() async {
    if (!notifications.isInitialized) return;
    final permitted = await notifications.areNotificationsEnabled();
    _notificationsPermitted = permitted;
    if (_cachedRemindersEnabled && _cachedHasPromptedReminders && permitted) {
      await notifications.rescheduleReminders(storage: storage);
    }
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
    themeIdNotifier.value = _palette.id;
    unawaited(storage.setSelectedTheme(_palette.id));
    for (final comp in _arrowComponents.values) {
      comp.updatePalette(_palette);
    }
    for (final defl in _deflectorComponents.values) {
      defl.updatePalette(_palette);
    }
    _publishSnapshot();
  }

  /// Equips an already-unlocked basic arrow skin and immediately updates all
  /// arrows on the live Flame canvas.
  void equipArrowSkin(String skinId) {
    final skin = ArrowSkin.byId(skinId);
    if (!_cachedUnlockedArrowSkins.contains(skin.id) && !skin.isFree) {
      return;
    }
    _equippedArrowSkin = skin;
    unawaited(storage.setEquippedArrowSkinId(skin.id));
    for (final comp in _arrowComponents.values) {
      comp.updateSkin(skin);
    }
    _publishSnapshot();
  }

  /// Purchases a locked basic arrow skin if affordable, saves it to
  /// `shared_preferences`, auto-equips it, and updates the live board.
  /// Returns `true` when unlocked and equipped.
  Future<bool> purchaseArrowSkin(String skinId) async {
    final skin = ArrowSkin.byId(skinId);
    if (_cachedUnlockedArrowSkins.contains(skin.id) || skin.isFree) {
      equipArrowSkin(skin.id);
      return true;
    }
    if (_cachedTotalCoins < skin.price) {
      return false;
    }

    final spent = await storage.spendCoins(skin.price);
    if (!spent) return false;

    _cachedTotalCoins = storage.totalCoins;
    final updatedUnlocked = List<String>.from(_cachedUnlockedArrowSkins);
    if (!updatedUnlocked.contains(skin.id)) {
      updatedUnlocked.add(skin.id);
    }
    _cachedUnlockedArrowSkins = List.unmodifiable(updatedUnlocked);
    await storage.unlockArrowSkin(skin.id);

    _equippedArrowSkin = skin;
    await storage.setEquippedArrowSkinId(skin.id);
    for (final comp in _arrowComponents.values) {
      comp.updateSkin(skin);
    }

    unawaited(feedback.playSkinUnlock());
    _checkMilestonesForUnlock();
    unawaited(cloudSync.syncProgressIfSignedIn(storage));
    _publishSnapshot();
    return true;
  }

  /// Signs in with Google, merges local & cloud progress, and updates UI caches.
  Future<SignInOutcome> signInWithGoogle() async {
    final outcome = await cloudSync.signInWithGoogle(storage);
    if (outcome == SignInOutcome.success) {
      _refreshAfterCloudMerge();
    } else {
      _publishSnapshot();
    }
    return outcome;
  }

  /// Marks Guest Mode so the first-launch welcome sheet is not shown again.
  Future<void> chooseGuestMode() async {
    await storage.setHasChosenGuestMode(true);
    _publishSnapshot();
  }

  /// Signs out from Google & Firebase while keeping all local progress intact.
  Future<void> signOutFromCloud() async {
    await cloudSync.signOut();
    _publishSnapshot();
  }

  /// Permanently deletes the Firestore user document and Firebase Auth account.
  Future<bool> deleteCloudAccountAndData() async {
    final deleted = await cloudSync.deleteAccountAndData();
    _publishSnapshot();
    return deleted;
  }

  void _onCloudAuthStateChanged() {
    if (!isMounted) return;
    _publishSnapshot();
  }

  void _refreshAfterCloudMerge() {
    if (!storage.isInitialized) return;
    if (_levelNumber < storage.currentLevel) {
      _levelNumber = storage.currentLevel;
    }
    _syncEconomyAndSkinsFromStorage();
    _syncDailyAndPersonalStatsFromStorage();
    _syncStarStatsFromStorage();
    _syncMilestonesFromStorage();
    for (final comp in _arrowComponents.values) {
      comp.updateSkin(_equippedArrowSkin);
    }
    _publishSnapshot();
  }

  /// Claims an unlocked offline milestone badge once and awards its coins.
  Future<int> claimMilestone(String milestoneId) async {
    final reward = await MilestoneService.claimMilestone(storage, milestoneId);
    if (reward > 0) {
      _cachedTotalCoins = storage.totalCoins;
      _syncMilestonesFromStorage();
      unawaited(feedback.playSkinUnlock());
      unawaited(feedback.playCoinTick());
      _publishSnapshot();
    }
    return reward;
  }

  /// Dismisses the active mid-session milestone unlock toast immediately.
  void dismissMilestoneToast() {
    _milestoneToastTimer = 0;
    milestoneToastNotifier.value = null;
  }

  void _spawnComboPopup({required Vector2 origin, required int combo}) {
    if (combo < 2 || _boardRect.width <= 0 || _boardRect.height <= 0) return;

    final spawnPos = Vector2(origin.x, origin.y - _cellSize * 0.52);
    ComboPopupComponent popup;
    if (_comboPopupPool.isNotEmpty) {
      popup = _comboPopupPool.removeLast();
    } else {
      popup = ComboPopupComponent(
        onComplete: (comp) {
          if (_comboPopupPool.length < _maxComboPopupPool) {
            _comboPopupPool.add(comp);
          }
        },
      );
    }

    popup.reset(
      spawnPosition: spawnPos,
      combo: combo,
      palette: _palette,
      boardWidth: _boardRect.width,
      boardRect: _boardRect,
    );
    add(popup);
  }

  void _spawnComboRipple({required Vector2 origin, required int combo}) {
    if (combo < 5) return;
    final tint = _equippedArrowSkin.resolveGlowColor(_palette);
    final center = Offset(origin.x, origin.y);
    _comboRipples.add(
      ComboRipple(origin: center, color: tint, duration: 0.45),
    );
    if (feedback.hapticsEnabled) {
      unawaited(HapticFeedback.lightImpact());
    }
    if (combo >= 8) {
      _comboRipples.add(
        ComboRipple(
          origin: center,
          color: _equippedArrowSkin.resolveTrailColor(_palette),
          duration: 0.45,
          delay: 0.09,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Internal Gameplay Flow
  // ---------------------------------------------------------------------------

  void _loadLevelInternal(
    int levelNumber, {
    required bool resetScore,
    required bool markPlaying,
  }) {
    final level = levelGenerator.generateLevel(levelNumber);
    _loadCustomLevelInternal(
      level,
      resetScore: resetScore,
      markPlaying: markPlaying,
    );
  }

  void _loadCustomLevelInternal(
    LevelData level, {
    required bool resetScore,
    required bool markPlaying,
  }) {
    for (final comp in _arrowComponents.values) {
      comp.removeFromParent();
    }
    _arrowComponents.clear();
    for (final defl in _deflectorComponents.values) {
      defl.removeFromParent();
    }
    _deflectorComponents.clear();
    children.whereType<ParticleBurstComponent>().forEach((p) => p.removeFromParent());

    _currentLevel = level;
    _engine = BoardEngine.fromLevel(_currentLevel!);
    _totalArrows = _currentLevel!.arrows.length;
    _currentMoves = 0;
    _parMoves = _currentLevel!.parMoves;
    _isBossLevel = _currentLevel!.isBossLevel;
    _lives = maxLives;
    _combo = 0;
    _comboTimer = 0.0;
    _maxCombo = 0;
    _mistakesMade = 0;
    _hintsUsed = 0;
    _earnedStars = 0;
    _isNewBestStars = false;
    feedback.resetCombo();
    _activeHint = null;
    _clearSpotlight();
    _isDeadlocked = false;
    _gameOverReason = null;
    _pulsingTwinGroupId = null;
    _twinPulseAlpha = 0;
    _statusBanner = null;
    _statusBannerTimer = 0;
    if (resetScore) _score = 0;
    _levelScore = 0;
    _lastCoinsEarned = 0;
    unawaited(storage.setLevelScore(0));
    _isPlaying = markPlaying;

    _recomputeLayout();

    // Mount deflector mirrors first (underneath arrows).
    for (final defl in _currentLevel!.deflectors) {
      final comp = DeflectorComponent(
        entity: defl,
        palette: _palette,
        homePosition: cellCenter(defl.row, defl.col),
        cellSize: _cellSize,
      );
      _deflectorComponents[defl.id] = comp;
      add(comp);
    }

    // Stagger entrance animation smoothly outward from board center.
    final centerR = (_currentLevel!.rows - 1) / 2.0;
    final centerC = (_currentLevel!.cols - 1) / 2.0;
    for (final arrow in _currentLevel!.arrows) {
      final dist = math.sqrt(
        math.pow(arrow.row - centerR, 2) + math.pow(arrow.col - centerC, 2),
      );
      final delay = (dist * 0.045).clamp(0.0, 0.28);

      final comp = ArrowComponent(
        entity: arrow,
        palette: _palette,
        skin: _equippedArrowSkin,
        homePosition: cellCenter(arrow.row, arrow.col),
        cellSize: _cellSize,
        onTapArrow: _handleArrowTap,
        entranceDelay: delay,
      );
      _arrowComponents[arrow.id] = comp;
      add(comp);
    }

    if (markPlaying && !_isDailyPuzzle) {
      _checkFirstEncounterMechanics(_currentLevel!);
    } else if (markPlaying && _isDailyPuzzle) {
      _checkFirstEncounterMechanics(_currentLevel!);
    }

    _publishSnapshot();
  }

  void _handleArrowTap(String arrowId) {
    if (!_isPlaying || _isTransitioning || _isUiTransitioning || _engine == null) return;
    final comp = _arrowComponents[arrowId];
    if (comp == null || comp.isEscaping) return;

    final result = _engine!.tapArrow(arrowId);

    switch (result.kind) {
      case TapOutcomeKind.invalid:
        return;

      case TapOutcomeKind.cleared:
        final clearedList = result.clearedArrows.isNotEmpty
            ? result.clearedArrows
            : [result.arrow!];

        // Track par move counter (1 per valid escape).
        _currentMoves += 1;

        // Time-windowed combo: only chains when the next escape happens
        // within [comboWindowSeconds]; twin pair counts as one combo step.
        if (_combo > 0 && _comboTimer > 0) {
          _combo += 1;
        } else {
          _combo = 1;
        }
        _comboTimer = comboWindowSeconds;
        if (_combo > _maxCombo) _maxCombo = _combo;
        if (_combo > _cachedLongestFlowCombo) {
          _cachedLongestFlowCombo = _combo;
          unawaited(storage.recordFlowCombo(_combo));
        }
        _cachedTotalArrowsCleared += clearedList.length;
        unawaited(storage.addArrowsCleared(clearedList.length));

        final isTwinEscape =
            clearedList.length >= 2 || clearedList.any((a) => a.isTwin);
        final escapePoints = EconomyService.scoreForEscape(
          flowCombo: _combo,
          isTwinEscape: isTwinEscape,
        );
        _score += escapePoints;
        _levelScore += escapePoints;
        unawaited(storage.setLevelScore(_levelScore));

        // Trigger a celebratory seasonal flyby on every 5x+ Flow Combo milestone.
        if (_combo >= 5 && _combo % 5 == 0) {
          _triggerSeasonalFlyby();
        }

        // Candy Crush–style floating combo popup + praise callout (2×+).
        if (_combo >= 2) {
          final lead = clearedList.first;
          _spawnComboPopup(
            origin: cellCenter(lead.row, lead.col),
            combo: _combo,
          );
        }

        // 5×+ Flow Combo radial chain ripple tinted by equipped ArrowSkin.
        if (_combo >= 5) {
          final lead = clearedList.first;
          _spawnComboRipple(
            origin: cellCenter(lead.row, lead.col),
            combo: _combo,
          );
        }

        // Check for newly unlocked combo milestones (e.g., 8× Flow Master).
        if (_combo == 8) {
          _checkMilestonesForUnlock();
        }

        // Blitz Mode: +2s bonus on every 5-combo streak!
        if (_mode == GameMode.blitz && _combo > 0 && _combo % 5 == 0) {
          _blitzSecondsLeft = math.min(99.0, _blitzSecondsLeft + blitzComboBonusSeconds);
          _lastDisplayedSecond = _blitzSecondsLeft.ceil();
          _bonusTimePulse += 1;
          _showBanner('+2s Flow Bonus!');
        }

        if (_activeHint != null &&
            clearedList.any((a) => a.id == _activeHint!.arrow.id)) {
          _activeHint = null;
        }

        final isPivotEscape =
            clearedList.any((a) => a.type == ArrowType.pivot);
        final isKeyUnlock = result.unlockedIds.isNotEmpty;
        final isFinalArrow = _engine!.isCleared;
        final isCascade = _engine!.remainingCount == 1;
        final isDeflectorBoost = clearedList.any((a) {
          final trace = result.escapeTraces[a.id];
          return trace != null && trace.bounceWaypoints.isNotEmpty;
        });

        // Dismiss first-encounter spotlight once the mechanic is used.
        if (_spotlightMechanic == 'key_lock' &&
            clearedList.any((a) => a.type == ArrowType.key)) {
          _clearSpotlight();
        } else if (_spotlightMechanic == 'deflector' && isDeflectorBoost) {
          _clearSpotlight();
        } else if (_spotlightMechanic == 'twin' && isTwinEscape) {
          _clearSpotlight();
        } else if (_spotlightMechanic == 'pivot' && isPivotEscape) {
          _clearSpotlight();
        }
        final isRocketEscape = isFinalArrow || _combo >= 8 || isDeflectorBoost;
        unawaited(
          feedback.playArrowEscape(
            combo: _combo,
            isTwin: isTwinEscape,
            isPivot: isPivotEscape,
            isKeyUnlock: isKeyUnlock,
            isFinalArrow: isFinalArrow,
            isCascade: isCascade,
            isDeflectorBoost: isDeflectorBoost,
          ),
        );

        for (final arrow in clearedList) {
          final arrowComp = _arrowComponents.remove(arrow.id);
          if (arrowComp == null) continue;

          final burstColor = arrow.isTwin
              ? _palette.twin
              : (arrow.type == ArrowType.key
                  ? _palette.keyLockColorFor(arrow.lockId)
                  : (arrow.type == ArrowType.pivot
                      ? _palette.pivot
                      : _equippedArrowSkin.resolveGlowColor(_palette)));

          add(
            ParticleBurstComponent(
              origin: cellCenter(arrow.row, arrow.col),
              color: burstColor,
              count: isRocketEscape ? 14 : 9,
              speedMin: _cellSize * (isRocketEscape ? 1.2 : 0.9),
              speedMax: _cellSize * (isRocketEscape ? 3.2 : 2.5),
              radiusMin: 1.8,
              radiusMax: isRocketEscape ? 4.4 : 3.8,
              directionalAngle: arrow.direction.angleRadians,
              spreadRadians: math.pi * (isRocketEscape ? 0.55 : 0.65),
            ),
          );

          final trace = result.escapeTraces[arrow.id];
          final shatteredSet = result.shatteredDeflectorIds.toSet();
          if (trace != null && trace.bounceWaypoints.isNotEmpty) {
            final waypoints = <Vector2>[];
            final segDirs = <Direction>[arrow.direction];
            for (final wp in trace.bounceWaypoints) {
              waypoints.add(cellCenter(wp.cell.row, wp.cell.col));
              segDirs.add(wp.outgoingDirection);
            }
            waypoints.add(_computeExitPositionFromCell(trace.lastCell, trace.exitDirection));

            arrowComp.playEscapeAlongPath(
              waypoints: waypoints,
              segmentDirections: segDirs,
              hitDeflectorIds: trace.hitDeflectorIds,
              onHitDeflector: (deflId) {
                final deflComp = _deflectorComponents[deflId];
                if (deflComp != null) {
                  deflComp.triggerSparkFlash();
                  unawaited(feedback.playDeflectorBounce());
                  if (shatteredSet.contains(deflId)) {
                    _deflectorComponents.remove(deflId);
                    unawaited(feedback.playFragileShatter());
                    add(
                      ParticleBurstComponent.glassShatter(
                        origin: deflComp.position,
                        cellSize: _cellSize,
                      ),
                    );
                    deflComp.removeFromParent();
                  } else {
                    add(
                      ParticleBurstComponent(
                        origin: deflComp.position,
                        color: _palette.deflector,
                        count: 6,
                        speedMin: _cellSize * 0.6,
                        speedMax: _cellSize * 1.6,
                        radiusMin: 1.4,
                        radiusMax: 2.8,
                      ),
                    );
                  }
                }
              },
              onComplete: () => arrowComp.removeFromParent(),
            );
          } else {
            final exitPos = _computeExitPosition(arrow);
            arrowComp.playEscapeAnimation(
              exitPosition: exitPos,
              onComplete: () => arrowComp.removeFromParent(),
            );
          }
        }

        if (result.unlockedIds.isNotEmpty) {
          unawaited(feedback.playUnlock(delayed: true));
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
        } else if (_engine!.isDeadlocked()) {
          _triggerGameOver(reason: 'Board Deadlocked', isDeadlocked: true);
        } else {
          _persistBoardState();
        }

      case TapOutcomeKind.rotated:
        _currentMoves += 1;
        final updated = result.updatedArrow!;
        comp.rotateTo(updated);
        if (_spotlightMechanic == 'pivot') {
          _clearSpotlight();
        }
        if (_activeHint?.arrow.id == arrowId && _engine!.canEscape(updated)) {
          comp.setHint(true, requiresRotation: false);
          _activeHint = HintSuggestion(arrow: updated, requiresRotation: false);
        }
        unawaited(feedback.playPivotRotate());
        _publishSnapshot();

        if (_engine!.isDeadlocked()) {
          _triggerGameOver(reason: 'Board Deadlocked', isDeadlocked: true);
        } else {
          _persistBoardState();
        }

      case TapOutcomeKind.lockedBlocked:
        comp.playBlockedAnimation();
        if (result.twinPartner != null) {
          _arrowComponents[result.twinPartner!.id]?.playBlockedAnimation();
          if (result.failedTwinGroupId != null) {
            _pulsingTwinGroupId = result.failedTwinGroupId;
            _twinPulseAlpha = 1.0;
          }
        }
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
        _comboTimer = 0.0;
        _mistakesMade += 1;
        _lives = math.max(0, _lives - 1);
        comp.playBlockedAnimation();
        if (result.twinPartner != null) {
          _arrowComponents[result.twinPartner!.id]?.playBlockedAnimation();
          if (result.failedTwinGroupId != null) {
            _pulsingTwinGroupId = result.failedTwinGroupId;
            _twinPulseAlpha = 1.0;
          }
          _showBanner(result.looped ? 'Twin path loops back!' : 'Twin path is blocked');
        } else if (result.looped) {
          _showBanner('Mirror loop! Path never exits');
        }
        if (result.blocker != null) {
          _arrowComponents[result.blocker!.id]?.playSubtlePulse();
        }
        heartLossTriggerNotifier.value += 1;
        unawaited(feedback.playBlocked());
        _publishSnapshot();

        if (_lives <= 0) {
          _triggerGameOver(reason: 'Out of hearts');
        } else {
          _persistBoardState();
        }
    }
  }

  void _triggerLevelClear() {
    _isTransitioning = true;
    _isPlaying = false;
    _activeHint = null;
    if (!_isDailyPuzzle) {
      _clearSavedBoardState();
    }

    // Award a crisp level bonus for remaining lives.
    _score += _lives * 25;
    _earnedStars = StarRating.calculate(
      mistakesMade: _mistakesMade,
      hintsUsed: _hintsUsed,
      currentMoves: _currentMoves,
      parMoves: _parMoves,
      levelNumber: _isDailyPuzzle ? 1 : _levelNumber,
    );

    if (_isDailyPuzzle && _dailyDateKey != null) {
      final dateKey = _dailyDateKey!;
      final previousBest = _cachedDailyStars[dateKey] ?? 0;
      _isNewBestStars = _earnedStars > previousBest;
      _lastCoinsEarned = EconomyService.calculateLevelClearCoins(
        newStars: _earnedStars,
        previousStars: previousBest,
        isDaily: true,
      );
      if (_lastCoinsEarned > 0) {
        _cachedTotalCoins += _lastCoinsEarned;
        unawaited(storage.addCoins(_lastCoinsEarned));
      }

      final updatedDates = List<String>.from(_cachedCompletedDailyDates);
      if (!updatedDates.contains(dateKey)) {
        updatedDates
          ..add(dateKey)
          ..sort();
      }
      _cachedCompletedDailyDates = List.unmodifiable(updatedDates);

      if (_isNewBestStars) {
        final updatedStars = Map<String, int>.from(_cachedDailyStars);
        updatedStars[dateKey] = _earnedStars;
        _cachedDailyStars = Map.unmodifiable(updatedStars);
      }

      _cachedCurrentStreak =
          DailyPuzzleService.computeCurrentStreak(_cachedCompletedDailyDates);
      final computedLongest =
          DailyPuzzleService.computeLongestStreak(_cachedCompletedDailyDates);
      if (computedLongest > _cachedLongestStreak) {
        _cachedLongestStreak = computedLongest;
      }

      unawaited(
        storage.recordDailyCompletion(dateKey, _earnedStars).then((_) {
          return notifications.rescheduleReminders(storage: storage);
        }),
      );
    } else {
      final previousBest = storage.getLevelStars(_levelNumber);
      _isNewBestStars = _earnedStars > previousBest;
      _lastCoinsEarned = EconomyService.calculateLevelClearCoins(
        newStars: _earnedStars,
        previousStars: previousBest,
        isDaily: false,
        isBossLevel: _isBossLevel,
      );
      if (_lastCoinsEarned > 0) {
        _cachedTotalCoins += _lastCoinsEarned;
        unawaited(storage.addCoins(_lastCoinsEarned));
      }
      if (_isNewBestStars) {
        final updated = Map<int, int>.from(_cachedLevelStars);
        updated[_levelNumber] = _earnedStars;
        _cachedLevelStars = Map.unmodifiable(updated);
        _recomputeStarAggregates();
      }
      unawaited(storage.saveLevelStars(_levelNumber, _earnedStars));

      if (_mode == GameMode.blitz) {
        unawaited(storage.setBestBlitzScore(_score));
      }
      unawaited(storage.setCurrentLevel(_levelNumber + 1));
    }

    unawaited(storage.setHighScore(_score));
    // Throttled cloud push on meaningful events: level win, daily completion,
    // or new best score.
    unawaited(cloudSync.syncProgressIfSignedIn(storage));
    if (_mistakesMade == 0) {
      unawaited(storage.incrementFlawlessLevelsCleared().then((_) {
        _checkMilestonesForUnlock();
        _publishSnapshot();
      }));
    }
    if (_isBossLevel || (!_isDailyPuzzle && _levelNumber == 10)) {
      unawaited(storage.incrementBossLevelsCleared().then((_) {
        _checkMilestonesForUnlock();
        _publishSnapshot();
      }));
    }
    _checkMilestonesForUnlock();
    unawaited(feedback.playLevelClear());
    _triggerSeasonalFlyby();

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

  void _triggerGameOver({required String reason, bool isDeadlocked = false}) {
    _isTransitioning = true;
    _isPlaying = false;
    _isDeadlocked = isDeadlocked;
    _gameOverReason = reason;
    _activeHint = null;
    if (!_isDailyPuzzle) {
      _clearSavedBoardState();
    }
    _showBanner(reason);

    if (_mode == GameMode.blitz) {
      unawaited(storage.setBestBlitzScore(_score));
    }
    final isNewBest = _score > storage.highScore;
    unawaited(storage.setHighScore(_score));
    if (isNewBest) {
      unawaited(cloudSync.syncProgressIfSignedIn(storage));
    }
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
    final rows = _engine?.rows ?? 4;
    final cols = _engine?.cols ?? 4;
    if (size.x <= 0 || size.y <= 0) return;

    final horizontalMargin = math.max(20.0, size.x * 0.065);
    final topReserve = math.max(158.0, size.y * 0.20);
    final bottomReserve = math.max(106.0, size.y * 0.145);

    final availW = math.max(120.0, size.x - horizontalMargin * 2);
    final availH = math.max(120.0, size.y - topReserve - bottomReserve);

    final maxOuterW = math.min(availW, 540.0);
    final maxOuterH = math.min(availH, 600.0);

    // Reserve roughly 11% of the shorter dimension for padding (5.5% each side).
    final cellByW = (maxOuterW * 0.89) / cols;
    final cellByH = (maxOuterH * 0.89) / rows;
    _cellSize = math.min(cellByW, cellByH);
    _boardPadding = (_cellSize * math.min(rows, cols) * 0.055).clamp(12.0, 22.0);

    final boardW = cols * _cellSize + _boardPadding * 2;
    final boardH = rows * _cellSize + _boardPadding * 2;

    final left = (size.x - boardW) * 0.5;
    final top = topReserve + (availH - boardH) * 0.45;
    _boardRect = Rect.fromLTWH(left, top, boardW, boardH);
  }

  void _layoutAllArrows() {
    for (final comp in _arrowComponents.values) {
      comp.updateLayout(
        newHomePosition: cellCenter(comp.entity.row, comp.entity.col),
        newCellSize: _cellSize,
      );
    }
    for (final defl in _deflectorComponents.values) {
      defl.updateLayout(
        newHomePosition: cellCenter(defl.entity.row, defl.entity.col),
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
    return _computeExitPositionFromCell(
      GridCell(arrow.row, arrow.col),
      arrow.direction,
    );
  }

  Vector2 _computeExitPositionFromCell(GridCell cell, Direction dir) {
    final origin = cellCenter(cell.row, cell.col);
    final travel = math.max(size.x, size.y) * 0.72 + _cellSize * 2;
    return Vector2(
      origin.x + dir.dCol * travel,
      origin.y + dir.dRow * travel,
    );
  }

  void _persistBoardState() {
    if (_isDailyPuzzle) return;
    final engine = _engine;
    if (engine == null || engine.isCleared || _lives <= 0) return;

    final snapshot = SavedBoardState(
      levelNumber: _levelNumber,
      mode: _mode,
      rows: engine.rows,
      cols: engine.cols,
      levelTitle: _currentLevel?.title,
      totalArrows: math.max(_totalArrows, engine.remainingCount),
      arrows: engine.activeArrows.toList(growable: false),
      deflectors: engine.deflectors.toList(growable: false),
      heartsLeft: _lives,
      mistakesMade: _mistakesMade,
      hintsUsed: _hintsUsed,
      currentMoves: _currentMoves,
      parMoves: _parMoves,
      isBossLevel: _isBossLevel,
      flowCombo: _combo,
      maxFlowCombo: _maxCombo,
      score: _score,
      blitzSecondsLeft: _mode == GameMode.blitz ? _blitzSecondsLeft : null,
      undoHistory: engine.history,
    );
    _savedBoardState = snapshot;
    unawaited(storage.saveBoardState(snapshot));
  }

  void _clearSavedBoardState() {
    _savedBoardState = null;
    unawaited(storage.clearSavedBoardState());
  }

  void _restoreFromSavedState(SavedBoardState saved) {
    for (final comp in _arrowComponents.values) {
      comp.removeFromParent();
    }
    _arrowComponents.clear();
    for (final defl in _deflectorComponents.values) {
      defl.removeFromParent();
    }
    _deflectorComponents.clear();
    children.whereType<ParticleBurstComponent>().forEach((p) => p.removeFromParent());

    try {
      _engine = BoardEngine(
        rows: saved.rows,
        cols: saved.cols,
        initialArrows: saved.arrows,
        initialDeflectors: saved.deflectors,
        initialHistory: saved.undoHistory,
      );
    } catch (_) {
      // Safeguard against corrupted coordinates or overlaps in a stale snapshot.
      _clearSavedBoardState();
      _loadLevelInternal(saved.levelNumber, resetScore: true, markPlaying: true);
      return;
    }

    _currentLevel = LevelData(
      levelNumber: saved.levelNumber,
      rows: saved.rows,
      cols: saved.cols,
      arrows: saved.arrows,
      deflectors: saved.deflectors,
      parMoves: saved.parMoves,
      isBossLevel: saved.isBossLevel,
      title: saved.levelTitle,
    );

    _levelNumber = saved.levelNumber;
    _mode = saved.mode;
    _totalArrows = math.max(saved.totalArrows, saved.arrows.length);
    _currentMoves = saved.currentMoves;
    _parMoves = saved.parMoves > 0
        ? saved.parMoves
        : _engine!.computeOptimalParMoves();
    _isBossLevel = saved.isBossLevel || LevelGenerator.isBossLevelNumber(saved.levelNumber);
    _lives = saved.heartsLeft.clamp(1, maxLives);
    _mistakesMade = saved.mistakesMade;
    _hintsUsed = saved.hintsUsed;
    _combo = saved.flowCombo;
    _comboTimer = saved.flowCombo > 0 ? comboWindowSeconds : 0.0;
    _maxCombo = saved.maxFlowCombo;
    _score = saved.score;
    _levelScore = saved.score;
    _lastCoinsEarned = 0;
    _blitzSecondsLeft = saved.blitzSecondsLeft ?? blitzInitialSeconds;
    _lastDisplayedSecond = _blitzSecondsLeft.ceil();
    _earnedStars = 0;
    _isNewBestStars = false;
    feedback.resetCombo();
    _activeHint = null;
    _clearSpotlight();
    _isDeadlocked = false;
    _gameOverReason = null;
    _pulsingTwinGroupId = null;
    _twinPulseAlpha = 0;
    _statusBanner = null;
    _statusBannerTimer = 0;
    _isPlaying = true;

    _recomputeLayout();

    for (final defl in saved.deflectors) {
      final comp = DeflectorComponent(
        entity: defl,
        palette: _palette,
        homePosition: cellCenter(defl.row, defl.col),
        cellSize: _cellSize,
      );
      _deflectorComponents[defl.id] = comp;
      add(comp);
    }

    final centerR = (saved.rows - 1) / 2.0;
    final centerC = (saved.cols - 1) / 2.0;
    for (final arrow in saved.arrows) {
      final dist = math.sqrt(
        math.pow(arrow.row - centerR, 2) + math.pow(arrow.col - centerC, 2),
      );
      final delay = (dist * 0.045).clamp(0.0, 0.28);

      final comp = ArrowComponent(
        entity: arrow,
        palette: _palette,
        skin: _equippedArrowSkin,
        homePosition: cellCenter(arrow.row, arrow.col),
        cellSize: _cellSize,
        onTapArrow: _handleArrowTap,
        entranceDelay: delay,
      );
      _arrowComponents[arrow.id] = comp;
      add(comp);
    }

    _publishSnapshot();
  }

  void _syncStarStatsFromStorage() {
    _cachedLevelStars = Map.unmodifiable(storage.levelStars);
    _recomputeStarAggregates();
  }

  void _recomputeStarAggregates() {
    var total = 0;
    var perfect = 0;
    for (final stars in _cachedLevelStars.values) {
      total += stars;
      if (stars >= StarRating.maxStars) perfect += 1;
    }
    _cachedTotalStars = total;
    _cachedPerfectLevelsCount = perfect;
  }

  void _syncDailyAndPersonalStatsFromStorage() {
    _cachedCompletedDailyDates = List.unmodifiable(storage.completedDailyDates);
    _cachedDailyStars = Map.unmodifiable(storage.dailyStars);
    _cachedCurrentStreak = storage.currentDailyStreak;
    _cachedLongestStreak = storage.longestDailyStreak;
    _cachedTotalArrowsCleared = storage.totalArrowsCleared;
    _cachedLongestFlowCombo = storage.longestFlowCombo;
  }

  void _syncReminderPrefsFromStorage() {
    _cachedRemindersEnabled = storage.remindersEnabled;
    _cachedReminderFrequency = storage.reminderFrequency;
    _cachedHasPromptedReminders = storage.hasPromptedReminders;
  }

  void _syncEconomyAndSkinsFromStorage() {
    _cachedTotalCoins = storage.totalCoins;
    _cachedUnlockedArrowSkins = List.unmodifiable(storage.unlockedArrowSkins);
    _equippedArrowSkin = ArrowSkin.byId(storage.equippedArrowSkinId);
  }

  void _syncMilestonesFromStorage() {
    _cachedMilestones = List.unmodifiable(MilestoneService.evaluate(storage));
  }

  void _checkMilestonesForUnlock() {
    _syncMilestonesFromStorage();
    final newlyUnlocked = MilestoneService.findUnnotifiedUnlocks(storage);
    if (newlyUnlocked.isEmpty) return;

    final first = newlyUnlocked.first;
    for (final m in newlyUnlocked) {
      unawaited(storage.markMilestoneNotified(m.id));
    }
    milestoneToastNotifier.value = first;
    _milestoneToastTimer = 4.0;
  }

  void _publishSnapshot() {
    hudNotifier.value = _buildSnapshot();
  }

  HudSnapshot _buildSnapshot() {
    final level = _currentLevel;
    final today = DailyPuzzleService.normalizeDate(DateTime.now());
    final todayKey = DailyPuzzleService.dateKey(today);
    final todayNum = DailyPuzzleService.dailyNumber(today);
    final todayStars = _cachedDailyStars[todayKey] ?? 0;
    final isTodayDone = _cachedCompletedDailyDates.contains(todayKey);

    var dailyPerfectCount = 0;
    for (final stars in _cachedDailyStars.values) {
      if (stars >= StarRating.maxStars) dailyPerfectCount += 1;
    }

    return HudSnapshot(
      levelNumber: _levelNumber,
      maxUnlockedLevel: math.max(storage.maxUnlockedLevel, _levelNumber),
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
      showSeasonalEffects: _cachedShowSeasonalEffects,
      soundStyle: feedback.soundStyle,
      remindersEnabled: _cachedRemindersEnabled,
      reminderFrequency: _cachedReminderFrequency,
      notificationsPermitted: _notificationsPermitted,
      hasPromptedReminders: _cachedHasPromptedReminders,
      isPlaying: _isPlaying,
      isOnHome: _isOnHome,
      hasKeyLock: level?.hasKeyLock ?? false,
      hasPivots: level?.hasPivots ?? false,
      hasDeflectors: level?.hasDeflectors ?? false,
      hasFragileMirrors: level?.hasFragileMirrors ?? false,
      hasTwins: level?.hasTwins ?? false,
      isBossLevel: _isBossLevel,
      currentMoves: _currentMoves,
      parMoves: _parMoves,
      isDeadlocked: _isDeadlocked,
      gameOverReason: _gameOverReason,
      statusBanner: _statusBanner,
      spotlightHint: _spotlightHint,
      spotlightMechanic: _spotlightMechanic,
      bonusTimePulse: _bonusTimePulse,
      mistakesMade: _mistakesMade,
      hintsUsed: _hintsUsed,
      remainingDailyHints: _cachedRemainingDailyHints,
      earnedStars: _earnedStars,
      isNewBestStars: _isNewBestStars,
      levelStars: _cachedLevelStars,
      totalStars: _cachedTotalStars,
      perfectLevelsCount: _cachedPerfectLevelsCount,
      hasSavedBoard: _savedBoardState != null &&
          _savedBoardState!.levelNumber == _levelNumber &&
          _savedBoardState!.isValid,
      savedArrowsLeft: _savedBoardState?.remainingArrows ?? 0,
      savedBoardMode: _savedBoardState?.mode,
      isDailyPuzzle: _isDailyPuzzle,
      dailyNumber: _isDailyPuzzle ? _dailyNumber : todayNum,
      todayDateKey: todayKey,
      todayDailyNumber: todayNum,
      isTodayDailyCompleted: isTodayDone,
      todayDailyStars: todayStars,
      currentDailyStreak: _cachedCurrentStreak,
      longestDailyStreak: _cachedLongestStreak,
      completedDailyDates: _cachedCompletedDailyDates,
      dailyStars: _cachedDailyStars,
      totalLevelsCleared: _cachedLevelStars.length,
      totalArrowsCleared: _cachedTotalArrowsCleared,
      longestFlowCombo: _cachedLongestFlowCombo,
      perfectBoardsCount: _cachedPerfectLevelsCount + dailyPerfectCount,
      totalDailyCompleted: _cachedCompletedDailyDates.length,
      totalCoins: _cachedTotalCoins,
      levelScore: _levelScore,
      lastCoinsEarned: _lastCoinsEarned,
      unlockedArrowSkins: _cachedUnlockedArrowSkins,
      equippedArrowSkinId: _equippedArrowSkin.id,
      milestones: _cachedMilestones,
      hasUnclaimedMilestones: MilestoneService.hasUnclaimed(_cachedMilestones),
      isCloudSignedIn: cloudSync.isSignedIn,
      hasChosenGuestMode: storage.hasChosenGuestMode,
      cloudDisplayName: cloudSync.state.displayName,
      cloudPhotoUrl: cloudSync.state.photoUrl,
    );
  }
}
