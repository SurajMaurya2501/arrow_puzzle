import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_theme.dart';
import '../../theme/arrow_skins.dart';
import '../logic/arrow_model.dart';
import '../logic/daily_puzzle_service.dart';
import 'feedback_service.dart';

/// Lightweight JSON-serializable snapshot of an in-progress board so players
/// can resume exactly where they left off.
class SavedBoardState {
  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final int levelNumber;
  final GameMode mode;
  final int rows;
  final int cols;
  final String? shapeId;
  final String? levelTitle;
  final int totalArrows;
  final List<ArrowEntity> arrows;
  final List<DeflectorEntity> deflectors;
  final int heartsLeft;
  final int mistakesMade;
  final int hintsUsed;
  final int currentMoves;
  final int parMoves;
  final bool isBossLevel;
  final int flowCombo;
  final int maxFlowCombo;
  final int score;
  final double? blitzSecondsLeft;
  final List<MoveRecord> undoHistory;

  const SavedBoardState({
    this.schemaVersion = currentSchemaVersion,
    required this.levelNumber,
    required this.mode,
    required this.rows,
    required this.cols,
    this.shapeId,
    this.levelTitle,
    required this.totalArrows,
    required this.arrows,
    this.deflectors = const [],
    required this.heartsLeft,
    this.mistakesMade = 0,
    this.hintsUsed = 0,
    this.currentMoves = 0,
    this.parMoves = 0,
    this.isBossLevel = false,
    this.flowCombo = 0,
    this.maxFlowCombo = 0,
    this.score = 0,
    this.blitzSecondsLeft,
    this.undoHistory = const [],
  });

  int get remainingArrows => arrows.length;

  /// True when the snapshot represents a playable, non-empty in-progress board.
  bool get isValid =>
      schemaVersion == currentSchemaVersion &&
      levelNumber >= 1 &&
      rows > 0 &&
      cols > 0 &&
      totalArrows > 0 &&
      arrows.isNotEmpty &&
      heartsLeft > 0;

  Map<String, dynamic> toJson() => {
        'v': schemaVersion,
        'levelNumber': levelNumber,
        'mode': mode.name,
        'rows': rows,
        'cols': cols,
        if (shapeId != null) 'shapeId': shapeId,
        if (levelTitle != null) 'levelTitle': levelTitle,
        'totalArrows': totalArrows,
        'arrows': arrows.map((a) => a.toJson()).toList(),
        'deflectors': deflectors.map((d) => d.toJson()).toList(),
        'heartsLeft': heartsLeft,
        'mistakesMade': mistakesMade,
        'hintsUsed': hintsUsed,
        'currentMoves': currentMoves,
        'parMoves': parMoves,
        if (isBossLevel) 'isBossLevel': true,
        'flowCombo': flowCombo,
        'maxFlowCombo': maxFlowCombo,
        'score': score,
        if (blitzSecondsLeft != null) 'blitzSecondsLeft': blitzSecondsLeft,
        if (undoHistory.isNotEmpty)
          'undoHistory': undoHistory.map((m) => m.toJson()).toList(),
      };

  factory SavedBoardState.fromJson(Map<String, dynamic> json) {
    final version = json['v'] as int?;
    if (version != currentSchemaVersion) {
      throw FormatException('Unsupported SavedBoardState schema version: $version');
    }

    final modeName = json['mode'] as String?;
    final mode = GameMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => throw FormatException('Invalid game mode: $modeName'),
    );

    final rawArrows = json['arrows'];
    if (rawArrows is! List) {
      throw const FormatException('Missing arrows list');
    }
    final arrows = rawArrows
        .map((e) => ArrowEntity.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final rawDeflectors = json['deflectors'];
    final deflectors = rawDeflectors is List
        ? rawDeflectors
            .map((e) => DeflectorEntity.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <DeflectorEntity>[];

    final rawHistory = json['undoHistory'];
    final undoHistory = rawHistory is List
        ? rawHistory
            .map((e) => MoveRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <MoveRecord>[];

    final rows = json['rows'] as int;
    final cols = json['cols'] as int;
    final totalArrows = (json['totalArrows'] as int?) ?? arrows.length;
    final blitzRaw = json['blitzSecondsLeft'];

    final state = SavedBoardState(
      schemaVersion: version!,
      levelNumber: json['levelNumber'] as int,
      mode: mode,
      rows: rows,
      cols: cols,
      shapeId: json['shapeId'] as String?,
      levelTitle: json['levelTitle'] as String?,
      totalArrows: totalArrows < arrows.length ? arrows.length : totalArrows,
      arrows: arrows,
      deflectors: deflectors,
      heartsLeft: json['heartsLeft'] as int,
      mistakesMade: (json['mistakesMade'] as int?) ?? 0,
      hintsUsed: (json['hintsUsed'] as int?) ?? 0,
      currentMoves: (json['currentMoves'] as int?) ?? 0,
      parMoves: (json['parMoves'] as int?) ?? 0,
      isBossLevel: (json['isBossLevel'] as bool?) ?? false,
      flowCombo: (json['flowCombo'] as int?) ?? 0,
      maxFlowCombo: (json['maxFlowCombo'] as int?) ?? 0,
      score: (json['score'] as int?) ?? 0,
      blitzSecondsLeft: blitzRaw is num ? blitzRaw.toDouble() : null,
      undoHistory: undoHistory,
    );

    if (!state.isValid) {
      throw const FormatException('SavedBoardState failed validation');
    }
    return state;
  }
}

/// Persists player progress, high scores, theme unlocks, and preferences.
class StorageService {
  static const _kCurrentLevel = 'af_current_level';
  static const _kMaxUnlockedLevel = 'af_max_unlocked_level';
  static const _kHighScore = 'af_high_score';
  static const _kBestBlitzScore = 'af_best_blitz_score';
  static const _kUnlockedThemes = 'af_unlocked_themes';
  static const _kSelectedTheme = 'af_selected_theme';
  static const _kSoundEnabled = 'af_sound_enabled';
  static const _kHapticsEnabled = 'af_haptics_enabled';
  static const _kShowSeasonalEffects = 'af_show_seasonal_effects';
  static const _kSelectedSoundStyle = 'af_selected_sound_style';
  static const _kHasSeenGuide = 'af_has_seen_guide';
  static const _kSeenMechanics = 'af_seen_mechanics';
  static const _kLevelStars = 'af_level_stars';
  static const _kSavedBoardState = 'af_saved_board_state';
  static const _kCompletedDailyDates = 'af_completed_daily_dates';
  static const _kDailyStars = 'af_daily_stars';
  static const _kLongestDailyStreak = 'af_longest_daily_streak';
  static const _kDailyStreakCount = 'dailyStreakCount';
  static const _kLastDailyCompletedDate = 'lastDailyCompletedDate';
  static const _kTotalArrowsCleared = 'af_total_arrows_cleared';
  static const _kLongestFlowCombo = 'af_longest_flow_combo';
  static const _kFlawlessLevelsCleared = 'af_flawless_levels_cleared';
  static const _kBossLevelsCleared = 'af_boss_levels_cleared';
  static const _kClaimedMilestoneIds = 'af_claimed_milestone_ids';
  static const _kNotifiedMilestoneIds = 'af_notified_milestone_ids';
  static const _kRemindersEnabled = 'af_reminders_enabled';
  static const _kReminderFrequency = 'af_reminder_frequency';
  static const _kHasPromptedReminders = 'af_has_prompted_reminders';
  static const _kTotalCoins = 'af_total_coins';
  static const _kLevelScore = 'af_level_score';
  static const _kUnlockedArrowSkins = 'af_unlocked_arrow_skins';
  static const _kEquippedArrowSkinId = 'af_equipped_arrow_skin_id';
  static const _kRemainingDailyHints = 'remainingDailyHints';
  static const _kLastHintResetDate = 'lastHintResetDate';
  static const _kHasChosenGuestMode = 'hasChosenGuestMode';

  /// Maximum free hints granted each calendar day (local device time).
  static const int maxDailyHints = 3;

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Whether [initialize] has completed and preferences are ready to read.
  bool get isInitialized => _prefs != null;

  /// Whether the player explicitly chose to continue as a Guest without login.
  bool get hasChosenGuestMode => _prefs?.getBool(_kHasChosenGuestMode) ?? false;

  Future<void> setHasChosenGuestMode(bool value) async {
    await _prefs?.setBool(_kHasChosenGuestMode, value);
  }

  int get currentLevel => _prefs?.getInt(_kCurrentLevel) ?? 1;
  int get maxUnlockedLevel => _prefs?.getInt(_kMaxUnlockedLevel) ?? 1;
  int get highScore => _prefs?.getInt(_kHighScore) ?? 0;
  int get bestBlitzScore => _prefs?.getInt(_kBestBlitzScore) ?? 0;

  List<String> get unlockedThemeIds {
    final defaults = ArrowTheme.all.map((t) => t.id).toList();
    final stored = _prefs?.getStringList(_kUnlockedThemes);
    if (stored == null || stored.isEmpty) {
      return defaults;
    }
    final merged = <String>{...defaults, ...stored};
    return merged.toList();
  }

  String get selectedThemeId {
    final stored = _prefs?.getString(_kSelectedTheme);
    if (stored == null || stored.isEmpty) {
      return ArrowTheme.obsidianFlow.id;
    }
    return ArrowTheme.byId(stored).id;
  }

  bool get soundEnabled => _prefs?.getBool(_kSoundEnabled) ?? true;
  bool get hapticsEnabled => _prefs?.getBool(_kHapticsEnabled) ?? true;
  bool get showSeasonalEffects => _prefs?.getBool(_kShowSeasonalEffects) ?? true;
  String get selectedSoundStyleId {
    final stored = _prefs?.getString(_kSelectedSoundStyle);
    return ArrowSoundStyle.fromId(stored).id;
  }
  bool get hasSeenGuide => _prefs?.getBool(_kHasSeenGuide) ?? false;

  Set<String> get seenMechanics {
    final stored = _prefs?.getStringList(_kSeenMechanics);
    if (stored == null || stored.isEmpty) return <String>{};
    return stored.toSet();
  }

  Future<void> setHasSeenGuide(bool value) async {
    await _prefs?.setBool(_kHasSeenGuide, value);
  }

  Future<void> markMechanicSeen(String mechanicKey) async {
    final updated = seenMechanics..add(mechanicKey);
    await _prefs?.setStringList(_kSeenMechanics, updated.toList());
  }

  Future<void> setCurrentLevel(int level) async {
    await _prefs?.setInt(_kCurrentLevel, level);
    if (level > maxUnlockedLevel) {
      await _prefs?.setInt(_kMaxUnlockedLevel, level);
    }
  }

  Future<void> setHighScore(int score) async {
    if (score > highScore) {
      await _prefs?.setInt(_kHighScore, score);
    }
  }

  Future<void> setBestBlitzScore(int score) async {
    if (score > bestBlitzScore) {
      await _prefs?.setInt(_kBestBlitzScore, score);
    }
  }

  Future<void> unlockTheme(String themeId) async {
    final list = List<String>.from(unlockedThemeIds);
    if (!list.contains(themeId)) {
      list.add(themeId);
      await _prefs?.setStringList(_kUnlockedThemes, list);
    }
  }

  Future<void> setSelectedTheme(String themeId) async {
    await _prefs?.setString(_kSelectedTheme, themeId);
  }

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs?.setBool(_kSoundEnabled, enabled);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    await _prefs?.setBool(_kHapticsEnabled, enabled);
  }

  Future<void> setShowSeasonalEffects(bool enabled) async {
    await _prefs?.setBool(_kShowSeasonalEffects, enabled);
  }

  Future<void> setSelectedSoundStyle(String styleId) async {
    await _prefs?.setString(_kSelectedSoundStyle, styleId);
  }

  /// Returns an unmodifiable copy of saved best star ratings keyed by level number.
  Map<int, int> get levelStars {
    final raw = _prefs?.getString(_kLevelStars);
    if (raw == null || raw.isEmpty) return <int, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <int, int>{};
      final result = <int, int>{};
      for (final entry in decoded.entries) {
        final level = int.tryParse(entry.key.toString());
        final stars = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (level != null && stars != null && stars > 0) {
          result[level] = stars.clamp(1, 3);
        }
      }
      return result;
    } catch (_) {
      return <int, int>{};
    }
  }

  /// Returns the best saved star rating (0 if not yet cleared) for [level].
  int getLevelStars(int level) => levelStars[level] ?? 0;

  /// Saves [stars] for [level] only if strictly better than the previous best.
  /// Returns `true` when a new best record was saved.
  Future<bool> saveLevelStars(int level, int stars) async {
    final clamped = stars.clamp(1, 3);
    final currentMap = levelStars;
    final previous = currentMap[level] ?? 0;
    if (clamped <= previous) {
      return false;
    }
    currentMap[level] = clamped;
    final encoded = jsonEncode(
      currentMap.map((key, value) => MapEntry(key.toString(), value)),
    );
    await _prefs?.setString(_kLevelStars, encoded);
    return true;
  }

  /// Returns the total number of stars earned across all levels.
  int getTotalStars() {
    var total = 0;
    for (final stars in levelStars.values) {
      total += stars;
    }
    return total;
  }

  /// Returns the count of levels cleared with a perfect 3-star rating.
  int getPerfectLevelsCount() {
    var count = 0;
    for (final stars in levelStars.values) {
      if (stars >= 3) count += 1;
    }
    return count;
  }

  /// Persists the mid-level board snapshot as JSON.
  Future<void> saveBoardState(SavedBoardState state) async {
    if (!state.isValid) return;
    final encoded = jsonEncode(state.toJson());
    await _prefs?.setString(_kSavedBoardState, encoded);
  }

  /// Loads and validates the saved mid-level board snapshot.
  ///
  /// Gracefully discards corrupted or schema-mismatched snapshots and returns
  /// `null` instead of throwing.
  SavedBoardState? loadSavedBoardState() {
    final raw = _prefs?.getString(_kSavedBoardState);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        unawaited(clearSavedBoardState());
        return null;
      }
      return SavedBoardState.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      unawaited(clearSavedBoardState());
      return null;
    }
  }

  /// Returns a valid saved snapshot only when it matches [levelNumber]
  /// (and optionally [mode]).
  SavedBoardState? loadSavedBoardStateFor({
    required int levelNumber,
    GameMode? mode,
  }) {
    final saved = loadSavedBoardState();
    if (saved == null) return null;
    if (saved.levelNumber != levelNumber) return null;
    if (mode != null && saved.mode != mode) return null;
    return saved;
  }

  /// Immediately removes any persisted mid-level board snapshot.
  Future<void> clearSavedBoardState() async {
    await _prefs?.remove(_kSavedBoardState);
  }

  // ---------------------------------------------------------------------------
  // Daily Puzzle Progress & Streak Persistence
  // ---------------------------------------------------------------------------

  /// Returns all completed daily puzzle dates as `'YYYY-MM-DD'` strings.
  List<String> get completedDailyDates {
    try {
      final stored = _prefs?.getStringList(_kCompletedDailyDates);
      if (stored == null || stored.isEmpty) return <String>[];
      final unique = <String>{};
      for (final raw in stored) {
        if (DailyPuzzleService.parseDateKey(raw) != null) {
          unique.add(raw);
        }
      }
      return unique.toList()..sort();
    } catch (_) {
      return <String>[];
    }
  }

  /// Returns the best 1–3★ rating for each completed daily date.
  Map<String, int> get dailyStars {
    final raw = _prefs?.getString(_kDailyStars);
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, int>{};
      final result = <String, int>{};
      for (final entry in decoded.entries) {
        final key = entry.key.toString();
        if (DailyPuzzleService.parseDateKey(key) == null) continue;
        final stars = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (stars != null && stars > 0) {
          result[key] = stars.clamp(1, 3);
        }
      }
      return result;
    } catch (_) {
      return <String, int>{};
    }
  }

  /// Returns the best star rating saved for [dateKey] (0 if unplayed).
  int getDailyStars(String dateKey) => dailyStars[dateKey] ?? 0;

  /// Returns `true` if the daily puzzle for [dateKey] has been completed.
  bool isDailyCompleted(String dateKey) =>
      completedDailyDates.contains(dateKey);

  /// Last completed daily puzzle date formatted as `'YYYY-MM-DD'`.
  String? get lastDailyCompletedDate {
    final raw = _prefs?.getString(_kLastDailyCompletedDate);
    if (raw == null || raw.isEmpty) return null;
    return DailyPuzzleService.parseDateKey(raw) != null ? raw : null;
  }

  /// Raw persisted daily streak count (`0` when inactive or never played).
  int get storedDailyStreakCount => _prefs?.getInt(_kDailyStreakCount) ?? 0;

  /// Active daily streak relative to [now] (defaults to local device date).
  /// Returns `0` if [lastDailyCompletedDate] is older than yesterday.
  int getActiveDailyStreak({DateTime? now}) {
    final lastKey = lastDailyCompletedDate;
    if (lastKey != null) {
      final lastDate = DailyPuzzleService.parseDateKey(lastKey);
      if (lastDate == null) return 0;
      final today = DailyPuzzleService.normalizeDate(now ?? DateTime.now());
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final isToday = lastDate.year == today.year &&
          lastDate.month == today.month &&
          lastDate.day == today.day;
      final isYesterday = lastDate.year == yesterday.year &&
          lastDate.month == yesterday.month &&
          lastDate.day == yesterday.day;
      if (isToday || isYesterday) {
        return storedDailyStreakCount;
      }
      return 0;
    }
    return DailyPuzzleService.computeCurrentStreak(
      completedDailyDates,
      now: now,
    );
  }

  /// Active daily streak. Uses [dailyStreakCount] + [lastDailyCompletedDate]
  /// when present, and falls back to [completedDailyDates] history.
  /// Keeps the streak alive if yesterday was completed and today is unplayed.
  int get currentDailyStreak => getActiveDailyStreak();

  /// All-time longest daily streak across history.
  int get longestDailyStreak {
    final computed =
        DailyPuzzleService.computeLongestStreak(completedDailyDates);
    final stored = _prefs?.getInt(_kLongestDailyStreak) ?? 0;
    final current = storedDailyStreakCount;
    var best = computed > stored ? computed : stored;
    if (current > best) best = current;
    return best;
  }

  /// Records a completed Daily Puzzle date and updates best stars + streak.
  ///
  /// Streak rules:
  /// - If [lastDailyCompletedDate] is already [dateKey], keep streak unchanged.
  /// - If [lastDailyCompletedDate] was yesterday relative to [dateKey],
  ///   increment `dailyStreakCount += 1`.
  /// - Otherwise (gap of 2+ days or first time), reset `dailyStreakCount = 1`.
  ///
  /// Returns `true` when [stars] is a new personal best for that date.
  Future<bool> recordDailyCompletion(String dateKey, int stars) async {
    final clamped = stars.clamp(1, 3);

    final completedDate = DailyPuzzleService.parseDateKey(dateKey);
    if (completedDate != null) {
      final prevKey = lastDailyCompletedDate;
      final prevDate =
          prevKey != null ? DailyPuzzleService.parseDateKey(prevKey) : null;
      final prevCount = storedDailyStreakCount;

      int nextStreak;
      if (prevDate != null && prevKey == dateKey) {
        nextStreak = prevCount > 0 ? prevCount : 1;
      } else if (prevDate != null) {
        final expectedYesterday = DateTime(
          completedDate.year,
          completedDate.month,
          completedDate.day - 1,
        );
        final wasYesterday = prevDate.year == expectedYesterday.year &&
            prevDate.month == expectedYesterday.month &&
            prevDate.day == expectedYesterday.day;
        nextStreak = wasYesterday ? (prevCount + 1) : 1;
      } else {
        nextStreak = 1;
      }

      // Only advance lastDailyCompletedDate if not overwriting with an older date.
      if (prevDate == null || !completedDate.isBefore(prevDate)) {
        await _prefs?.setInt(_kDailyStreakCount, nextStreak);
        await _prefs?.setString(_kLastDailyCompletedDate, dateKey);
      }

      final storedLongest = _prefs?.getInt(_kLongestDailyStreak) ?? 0;
      if (nextStreak > storedLongest) {
        await _prefs?.setInt(_kLongestDailyStreak, nextStreak);
      }
    }

    final dates = completedDailyDates.toSet();
    final isNewDate = dates.add(dateKey);
    if (isNewDate) {
      await _prefs?.setStringList(
        _kCompletedDailyDates,
        dates.toList()..sort(),
      );
    }

    final starsMap = dailyStars;
    final previous = starsMap[dateKey] ?? 0;
    final isNewBest = clamped > previous;
    if (isNewBest) {
      starsMap[dateKey] = clamped;
      await _prefs?.setString(_kDailyStars, jsonEncode(starsMap));
    }

    final computedLongest = DailyPuzzleService.computeLongestStreak(dates);
    final storedLongest = _prefs?.getInt(_kLongestDailyStreak) ?? 0;
    if (computedLongest > storedLongest) {
      await _prefs?.setInt(_kLongestDailyStreak, computedLongest);
    }

    return isNewBest;
  }

  // ---------------------------------------------------------------------------
  // Personal Stats Tracking
  // ---------------------------------------------------------------------------

  /// Total unique campaign levels cleared (from saved star ratings).
  int get totalLevelsCleared => levelStars.length;

  /// Cumulative lifetime arrows escaped across all modes.
  int get totalArrowsCleared => _prefs?.getInt(_kTotalArrowsCleared) ?? 0;

  /// All-time highest Flow combo streak across all modes.
  int get longestFlowCombo => _prefs?.getInt(_kLongestFlowCombo) ?? 0;

  /// Total completed daily puzzles.
  int get totalDailyCompleted => completedDailyDates.length;

  /// Total stars earned across campaign levels (reuses 3-Star Mastery helper).
  int get totalStars => getTotalStars();

  /// Total 3★ perfect clears across campaign levels and daily puzzles.
  int get perfectBoardsCount {
    var count = getPerfectLevelsCount();
    for (final stars in dailyStars.values) {
      if (stars >= 3) count += 1;
    }
    return count;
  }

  /// Increments the lifetime arrows escaped counter by [count].
  Future<void> addArrowsCleared(int count) async {
    if (count <= 0) return;
    final next = totalArrowsCleared + count;
    await _prefs?.setInt(_kTotalArrowsCleared, next);
  }

  /// Updates the all-time best Flow combo if [combo] exceeds the stored record.
  Future<void> recordFlowCombo(int combo) async {
    if (combo <= longestFlowCombo) return;
    await _prefs?.setInt(_kLongestFlowCombo, combo);
  }

  // ---------------------------------------------------------------------------
  // Offline Milestone Counters & Claims
  // ---------------------------------------------------------------------------

  /// Total levels cleared without making a single mistake.
  int get flawlessLevelsCleared => _prefs?.getInt(_kFlawlessLevelsCleared) ?? 0;

  /// Total Boss / Master levels cleared.
  int get bossLevelsCleared => _prefs?.getInt(_kBossLevelsCleared) ?? 0;

  /// Milestone IDs whose coin rewards have already been claimed.
  Set<String> get claimedMilestoneIds {
    final stored = _prefs?.getStringList(_kClaimedMilestoneIds);
    if (stored == null || stored.isEmpty) return <String>{};
    return stored.toSet();
  }

  /// Milestone IDs for which the unlock toast has already been shown.
  Set<String> get notifiedMilestoneIds {
    final stored = _prefs?.getStringList(_kNotifiedMilestoneIds);
    if (stored == null || stored.isEmpty) return <String>{};
    return stored.toSet();
  }

  Future<void> incrementFlawlessLevelsCleared() async {
    final next = flawlessLevelsCleared + 1;
    await _prefs?.setInt(_kFlawlessLevelsCleared, next);
  }

  Future<void> incrementBossLevelsCleared() async {
    final next = bossLevelsCleared + 1;
    await _prefs?.setInt(_kBossLevelsCleared, next);
  }

  Future<void> markMilestoneClaimed(String milestoneId) async {
    final updated = claimedMilestoneIds..add(milestoneId);
    await _prefs?.setStringList(_kClaimedMilestoneIds, updated.toList());
  }

  Future<void> markMilestoneNotified(String milestoneId) async {
    final updated = notifiedMilestoneIds..add(milestoneId);
    await _prefs?.setStringList(_kNotifiedMilestoneIds, updated.toList());
  }

  // ---------------------------------------------------------------------------
  // Daily Reminder Preferences (100% Local / Offline)
  // ---------------------------------------------------------------------------

  /// Whether daily local reminder notifications are enabled (default `true`
  /// once permission is granted / user opts in).
  bool get remindersEnabled => _prefs?.getBool(_kRemindersEnabled) ?? true;

  /// Number of daily reminders per day: `1`, `2`, or `3` (default `3`).
  int get reminderFrequency =>
      (_prefs?.getInt(_kReminderFrequency) ?? 3).clamp(1, 3);

  /// Whether the player has already seen the gentle in-app reminder prompt
  /// (after finishing their first level or toggling in Settings).
  bool get hasPromptedReminders =>
      _prefs?.getBool(_kHasPromptedReminders) ?? false;

  Future<void> setRemindersEnabled(bool enabled) async {
    await _prefs?.setBool(_kRemindersEnabled, enabled);
  }

  Future<void> setReminderFrequency(int frequency) async {
    await _prefs?.setInt(_kReminderFrequency, frequency.clamp(1, 3));
  }

  Future<void> setHasPromptedReminders(bool value) async {
    await _prefs?.setBool(_kHasPromptedReminders, value);
  }

  // ---------------------------------------------------------------------------
  // Economy (Coins & Level Score) and Arrow Skins
  // ---------------------------------------------------------------------------

  /// Spendable currency earned across gameplay.
  int get totalCoins {
    try {
      final value = _prefs?.getInt(_kTotalCoins) ?? 0;
      return value < 0 ? 0 : value;
    } catch (_) {
      return 0;
    }
  }

  /// Score earned on the current active level.
  int get levelScore {
    try {
      final value = _prefs?.getInt(_kLevelScore) ?? 0;
      return value < 0 ? 0 : value;
    } catch (_) {
      return 0;
    }
  }

  Future<void> setTotalCoins(int coins) async {
    try {
      await _prefs?.setInt(_kTotalCoins, coins < 0 ? 0 : coins);
    } catch (_) {}
  }

  Future<void> addCoins(int amount) async {
    if (amount <= 0) return;
    await setTotalCoins(totalCoins + amount);
  }

  /// Attempts to deduct [amount] coins. Returns `true` on success.
  Future<bool> spendCoins(int amount) async {
    if (amount <= 0) return true;
    final current = totalCoins;
    if (current < amount) return false;
    await setTotalCoins(current - amount);
    return true;
  }

  Future<void> setLevelScore(int score) async {
    try {
      await _prefs?.setInt(_kLevelScore, score < 0 ? 0 : score);
    } catch (_) {}
  }

  /// IDs of unlocked basic arrow skins (always includes `classic_slate`).
  List<String> get unlockedArrowSkins {
    try {
      final stored = _prefs?.getStringList(_kUnlockedArrowSkins);
      final validIds = ArrowSkin.all.map((s) => s.id).toSet();
      final result = <String>{ArrowSkin.classicSlate.id};
      if (stored != null) {
        for (final id in stored) {
          if (validIds.contains(id)) {
            result.add(id);
          }
        }
      }
      return result.toList();
    } catch (_) {
      return [ArrowSkin.classicSlate.id];
    }
  }

  /// Currently equipped basic arrow skin ID (falls back to `classic_slate`).
  String get equippedArrowSkinId {
    try {
      final stored = _prefs?.getString(_kEquippedArrowSkinId);
      final resolved = ArrowSkin.byId(stored);
      if (unlockedArrowSkins.contains(resolved.id)) {
        return resolved.id;
      }
      return ArrowSkin.classicSlate.id;
    } catch (_) {
      return ArrowSkin.classicSlate.id;
    }
  }

  /// Unlocks [skinId] and persists the updated list.
  Future<void> unlockArrowSkin(String skinId) async {
    try {
      final current = unlockedArrowSkins;
      if (!current.contains(skinId)) {
        current.add(skinId);
        await _prefs?.setStringList(_kUnlockedArrowSkins, current);
      }
    } catch (_) {}
  }

  /// Persists [skinId] as the active equipped basic arrow skin.
  Future<void> setEquippedArrowSkinId(String skinId) async {
    try {
      final resolved = ArrowSkin.byId(skinId);
      await _prefs?.setString(_kEquippedArrowSkinId, resolved.id);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Daily Hint Limit (3 Hints / Day, Offline Local Date Reset)
  // ---------------------------------------------------------------------------

  /// Returns the persisted `lastHintResetDate` (`YYYY-MM-DD`), if any.
  String? get lastHintResetDate => _prefs?.getString(_kLastHintResetDate);

  /// Returns the remaining daily hints for [now] (defaults to local device
  /// time). Automatically returns [maxDailyHints] when the stored date is
  /// missing or earlier than today.
  int getRemainingDailyHints({DateTime? now}) {
    final todayKey = DailyPuzzleService.dateKey(now ?? DateTime.now());
    final savedDate = _prefs?.getString(_kLastHintResetDate);
    if (savedDate != todayKey) {
      return maxDailyHints;
    }
    final stored = _prefs?.getInt(_kRemainingDailyHints) ?? maxDailyHints;
    return stored.clamp(0, maxDailyHints);
  }

  /// Checks whether the local date has changed since [lastHintResetDate].
  /// If so, resets `remainingDailyHints` to [maxDailyHints] and persists both
  /// keys. Returns the up-to-date remaining hint count.
  Future<int> ensureDailyHintsFresh({DateTime? now}) async {
    final todayKey = DailyPuzzleService.dateKey(now ?? DateTime.now());
    final savedDate = _prefs?.getString(_kLastHintResetDate);
    if (savedDate != todayKey) {
      await _prefs?.setInt(_kRemainingDailyHints, maxDailyHints);
      await _prefs?.setString(_kLastHintResetDate, todayKey);
      return maxDailyHints;
    }
    final stored = _prefs?.getInt(_kRemainingDailyHints);
    if (stored == null) {
      await _prefs?.setInt(_kRemainingDailyHints, maxDailyHints);
      return maxDailyHints;
    }
    final clamped = stored.clamp(0, maxDailyHints);
    if (clamped != stored) {
      await _prefs?.setInt(_kRemainingDailyHints, clamped);
    }
    return clamped;
  }

  /// Consumes 1 daily hint if available for [now] (resetting automatically if
  /// it is a new day). Returns the remaining hint count after consumption, or
  /// `0` if none remained.
  Future<int> consumeDailyHint({DateTime? now}) async {
    final current = await ensureDailyHintsFresh(now: now);
    if (current <= 0) return 0;
    final next = current - 1;
    final todayKey = DailyPuzzleService.dateKey(now ?? DateTime.now());
    await _prefs?.setInt(_kRemainingDailyHints, next);
    await _prefs?.setString(_kLastHintResetDate, todayKey);
    return next;
  }

  // ---------------------------------------------------------------------------
  // Cloud Sync Merge Helpers
  // ---------------------------------------------------------------------------

  /// Applies a merged cloud-save snapshot to local `shared_preferences`.
  ///
  /// Uses monotonic max semantics for numeric progression fields and union
  /// semantics for unlocked arrow skins so local progress is never lost.
  Future<void> applyMergedCloudState({
    required int highestLevel,
    required int bestScore,
    required int totalCoins,
    required int dailyStreakCount,
    String? lastDailyCompletedDate,
    required List<String> unlockedArrowSkins,
    String? equippedArrowSkinId,
  }) async {
    final safeLevel = highestLevel < 1 ? 1 : highestLevel;
    final safeScore = bestScore < 0 ? 0 : bestScore;
    final safeCoins = totalCoins < 0 ? 0 : totalCoins;
    final safeStreak = dailyStreakCount < 0 ? 0 : dailyStreakCount;

    if (safeLevel > currentLevel) {
      await _prefs?.setInt(_kCurrentLevel, safeLevel);
    }
    if (safeLevel > maxUnlockedLevel) {
      await _prefs?.setInt(_kMaxUnlockedLevel, safeLevel);
    }
    if (safeScore > highScore) {
      await _prefs?.setInt(_kHighScore, safeScore);
    }
    if (safeCoins > this.totalCoins) {
      await _prefs?.setInt(_kTotalCoins, safeCoins);
    }
    if (safeStreak > storedDailyStreakCount) {
      await _prefs?.setInt(_kDailyStreakCount, safeStreak);
    }
    final storedLongest = _prefs?.getInt(_kLongestDailyStreak) ?? 0;
    if (safeStreak > storedLongest) {
      await _prefs?.setInt(_kLongestDailyStreak, safeStreak);
    }

    if (lastDailyCompletedDate != null &&
        DailyPuzzleService.parseDateKey(lastDailyCompletedDate) != null) {
      final localLast = this.lastDailyCompletedDate;
      if (localLast == null ||
          lastDailyCompletedDate.compareTo(localLast) > 0) {
        await _prefs?.setString(
          _kLastDailyCompletedDate,
          lastDailyCompletedDate,
        );
      }
    }

    final validIds = ArrowSkin.all.map((s) => s.id).toSet();
    final mergedSkins = <String>{
      ArrowSkin.classicSlate.id,
      ...this.unlockedArrowSkins,
    };
    for (final id in unlockedArrowSkins) {
      if (validIds.contains(id)) {
        mergedSkins.add(id);
      }
    }
    await _prefs?.setStringList(_kUnlockedArrowSkins, mergedSkins.toList());

    if (equippedArrowSkinId != null &&
        mergedSkins.contains(ArrowSkin.byId(equippedArrowSkinId).id)) {
      await _prefs?.setString(
        _kEquippedArrowSkinId,
        ArrowSkin.byId(equippedArrowSkinId).id,
      );
    }
  }
}
