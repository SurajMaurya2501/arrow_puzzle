import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_theme.dart';
import '../logic/arrow_model.dart';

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
  static const _kHasSeenGuide = 'af_has_seen_guide';
  static const _kSeenMechanics = 'af_seen_mechanics';
  static const _kLevelStars = 'af_level_stars';
  static const _kSavedBoardState = 'af_saved_board_state';

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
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
}
