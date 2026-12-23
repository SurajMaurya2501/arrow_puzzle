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
}
