import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/palette.dart';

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

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  int get currentLevel => _prefs?.getInt(_kCurrentLevel) ?? 1;
  int get maxUnlockedLevel => _prefs?.getInt(_kMaxUnlockedLevel) ?? 1;
  int get highScore => _prefs?.getInt(_kHighScore) ?? 0;
  int get bestBlitzScore => _prefs?.getInt(_kBestBlitzScore) ?? 0;

  List<String> get unlockedThemeIds {
    final stored = _prefs?.getStringList(_kUnlockedThemes);
    if (stored == null || stored.isEmpty) {
      return [ArrowPalette.light.id, ArrowPalette.dark.id];
    }
    return stored;
  }

  String get selectedThemeId =>
      _prefs?.getString(_kSelectedTheme) ?? ArrowPalette.light.id;

  bool get soundEnabled => _prefs?.getBool(_kSoundEnabled) ?? true;
  bool get hapticsEnabled => _prefs?.getBool(_kHapticsEnabled) ?? true;

  Future<void> setCurrentLevel(int level) async {
    await _prefs?.setInt(_kCurrentLevel, level);
    if (level > maxUnlockedLevel) {
      await _prefs?.setInt(_kMaxUnlockedLevel, level);
    }
    // Unlock the bonus Sage palette upon reaching Level 5.
    if (level >= 5 && !unlockedThemeIds.contains(ArrowPalette.sage.id)) {
      await unlockTheme(ArrowPalette.sage.id);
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
