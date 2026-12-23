import 'package:flutter/material.dart';

/// Minimalist "Paper & Ink" color palettes for ArrowFlow.
@immutable
class ArrowPalette {
  final String id;
  final String name;
  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color boardSurface;
  final Color boardBorder;
  final Color gridDot;
  final Color gridLine;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color accent;
  final Color accentSoft;
  final Color pivot;
  final Color error;
  final Color errorSoft;
  final Color success;
  final Color heart;
  final Color heartEmpty;
  final Color hintGlow;
  final Color shadow;
  final Color deflector;
  final Color deflectorGlow;
  final Color twin;
  final Color twinGlow;
  final List<Color> keyLockColors;

  const ArrowPalette({
    required this.id,
    required this.name,
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.boardSurface,
    required this.boardBorder,
    required this.gridDot,
    required this.gridLine,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.accent,
    required this.accentSoft,
    required this.pivot,
    required this.error,
    required this.errorSoft,
    required this.success,
    required this.heart,
    required this.heartEmpty,
    required this.hintGlow,
    required this.shadow,
    required this.deflector,
    required this.deflectorGlow,
    required this.twin,
    required this.twinGlow,
    required this.keyLockColors,
  });

  /// Warm off-white "Paper & Ink" light mode.
  static const ArrowPalette light = ArrowPalette(
    id: 'paper_light',
    name: 'Paper',
    isDark: false,
    background: Color(0xFFF7F5F0),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0EDE5),
    boardSurface: Color(0xFFFCFBF7),
    boardBorder: Color(0xFFE3DED3),
    gridDot: Color(0xFFD5CFC2),
    gridLine: Color(0xFFECE8DF),
    ink: Color(0xFF1F2421),
    inkMuted: Color(0xFF636A65),
    inkSubtle: Color(0xFF9EA5A0),
    accent: Color(0xFF2B7A78),
    accentSoft: Color(0x262B7A78),
    pivot: Color(0xFF3E6B89),
    error: Color(0xFFD9534F),
    errorSoft: Color(0x28D9534F),
    success: Color(0xFF2E8B6E),
    heart: Color(0xFFE05D58),
    heartEmpty: Color(0xFFDDD8CD),
    hintGlow: Color(0xFF2B7A78),
    shadow: Color(0x141F2421),
    deflector: Color(0xFF1A8CA6),
    deflectorGlow: Color(0x3822B8CF),
    twin: Color(0xFF9C5FA8),
    twinGlow: Color(0x38B97AC4),
    keyLockColors: [
      Color(0xFFC88A2E), // warm ochre gold
      Color(0xFF2B7A78), // muted teal
      Color(0xFF7B5E8D), // dusty plum
    ],
  );

  /// Rich slate dark mode with soft cream and teal accents.
  static const ArrowPalette dark = ArrowPalette(
    id: 'ink_dark',
    name: 'Slate',
    isDark: true,
    background: Color(0xFF121417),
    surface: Color(0xFF1B1F24),
    surfaceElevated: Color(0xFF242930),
    boardSurface: Color(0xFF171A1E),
    boardBorder: Color(0xFF2A3038),
    gridDot: Color(0xFF343B45),
    gridLine: Color(0xFF20252C),
    ink: Color(0xFFF2EFE9),
    inkMuted: Color(0xFF9EA6B0),
    inkSubtle: Color(0xFF5D6672),
    accent: Color(0xFF58C4BD),
    accentSoft: Color(0x2B58C4BD),
    pivot: Color(0xFF78B7E0),
    error: Color(0xFFFF6B66),
    errorSoft: Color(0x30FF6B66),
    success: Color(0xFF58C497),
    heart: Color(0xFFFF6B6B),
    heartEmpty: Color(0xFF2F353E),
    hintGlow: Color(0xFF58C4BD),
    shadow: Color(0x40000000),
    deflector: Color(0xFF56D4E8),
    deflectorGlow: Color(0x4456D4E8),
    twin: Color(0xFFC98BE8),
    twinGlow: Color(0x40C98BE8),
    keyLockColors: [
      Color(0xFFEAB354), // soft amber gold
      Color(0xFF58C4BD), // seafoam teal
      Color(0xFFB491C8), // soft lavender
    ],
  );

  /// Bonus unlockable warm sage palette (unlocked at Level 5).
  static const ArrowPalette sage = ArrowPalette(
    id: 'moss_sage',
    name: 'Sage',
    isDark: false,
    background: Color(0xFFF1F4EF),
    surface: Color(0xFFFAFBF9),
    surfaceElevated: Color(0xFFE4EAE0),
    boardSurface: Color(0xFFF7F9F5),
    boardBorder: Color(0xFFD5DDD0),
    gridDot: Color(0xFFC2CCC0),
    gridLine: Color(0xFFE6ECE2),
    ink: Color(0xFF1E2B24),
    inkMuted: Color(0xFF58695F),
    inkSubtle: Color(0xFF93A398),
    accent: Color(0xFF4A7C59),
    accentSoft: Color(0x264A7C59),
    pivot: Color(0xFF4B6D8A),
    error: Color(0xFFD45B4E),
    errorSoft: Color(0x26D45B4E),
    success: Color(0xFF3E7A56),
    heart: Color(0xFFD95F55),
    heartEmpty: Color(0xFFD3DDD0),
    hintGlow: Color(0xFF4A7C59),
    shadow: Color(0x141E2B24),
    deflector: Color(0xFF2F8B8A),
    deflectorGlow: Color(0x382F8B8A),
    twin: Color(0xFF8C5D99),
    twinGlow: Color(0x388C5D99),
    keyLockColors: [
      Color(0xFFC48B2B),
      Color(0xFF3A7B73),
      Color(0xFF7B5B82),
    ],
  );

  static const List<ArrowPalette> all = [light, dark, sage];

  static ArrowPalette byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return light;
  }

  Color keyLockColorFor(int? lockId) {
    final idx = (lockId ?? 0).abs() % keyLockColors.length;
    return keyLockColors[idx];
  }
}
