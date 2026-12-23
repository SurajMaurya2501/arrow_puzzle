import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_theme.dart';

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
}
