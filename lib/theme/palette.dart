import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Resolved UI & Flame Canvas color tokens derived from an [ArrowTheme].
@immutable
class ArrowPalette {
  final ArrowTheme theme;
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
  final Color starGold;
  final Color starEmpty;
  final Color hintGlow;
  final Color shadow;
  final Color deflector;
  final Color deflectorGlow;
  final Color twin;
  final Color twinGlow;
  final List<Color> keyLockColors;

  const ArrowPalette({
    required this.theme,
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
    required this.starGold,
    required this.starEmpty,
    required this.hintGlow,
    required this.shadow,
    required this.deflector,
    required this.deflectorGlow,
    required this.twin,
    required this.twinGlow,
    required this.keyLockColors,
  });

  factory ArrowPalette.fromTheme(ArrowTheme theme) {
    final isDark = theme.isDark;
    final bg = theme.backgroundBaseColor;
    final board = theme.boardCardColor;
    final ink = theme.standardArrowColor;
    final accent = theme.accentColor;

    final surface = isDark
        ? Color.lerp(board, const Color(0xFFFFFFFF), 0.035)!
        : const Color(0xFFFFFFFF);
    final surfaceElevated = isDark
        ? Color.lerp(board, const Color(0xFFFFFFFF), 0.08)!
        : Color.lerp(bg, ink, 0.055)!;
    final boardBorder = isDark
        ? Color.lerp(board, const Color(0xFFFFFFFF), 0.11)!
        : Color.lerp(bg, ink, 0.12)!;
    final gridLine = isDark
        ? Color.lerp(board, const Color(0xFFFFFFFF), 0.05)!
        : Color.lerp(bg, ink, 0.06)!;
    final inkMuted = isDark
        ? Color.lerp(theme.textColor, bg, 0.36)!
        : Color.lerp(theme.textColor, bg, 0.34)!;
    final inkSubtle = isDark
        ? Color.lerp(theme.textColor, bg, 0.58)!
        : Color.lerp(theme.textColor, bg, 0.56)!;

    final errorColor =
        isDark ? const Color(0xFFFF6B66) : const Color(0xFFD9534F);
    final successColor =
        isDark ? const Color(0xFF58C497) : const Color(0xFF2E8B6E);
    final heartColor =
        isDark ? const Color(0xFFFF6B6B) : const Color(0xFFE05D58);
    final heartEmpty = isDark
        ? Color.lerp(board, const Color(0xFFFFFFFF), 0.14)!
        : Color.lerp(bg, ink, 0.15)!;
    final starGold =
        isDark ? const Color(0xFFF5B942) : const Color(0xFFD99A1E);
    final starEmpty = isDark
        ? Color.lerp(board, const Color(0xFFFFFFFF), 0.18)!
        : Color.lerp(bg, ink, 0.22)!;

    return ArrowPalette(
      theme: theme,
      id: theme.id,
      name: theme.name,
      isDark: isDark,
      background: bg,
      surface: surface,
      surfaceElevated: surfaceElevated,
      boardSurface: board,
      boardBorder: boardBorder,
      gridDot: theme.gridDotColor,
      gridLine: gridLine,
      ink: ink,
      inkMuted: inkMuted,
      inkSubtle: inkSubtle,
      accent: accent,
      accentSoft: accent.withValues(alpha: isDark ? 0.18 : 0.15),
      pivot: theme.pivotArrowColor,
      error: errorColor,
      errorSoft: errorColor.withValues(alpha: isDark ? 0.19 : 0.16),
      success: successColor,
      heart: heartColor,
      heartEmpty: heartEmpty,
      starGold: starGold,
      starEmpty: starEmpty,
      hintGlow: accent,
      shadow: isDark
          ? const Color(0x45000000)
          : ink.withValues(alpha: 0.08),
      deflector: theme.deflectorColor,
      deflectorGlow: theme.deflectorColor.withValues(alpha: isDark ? 0.27 : 0.22),
      twin: theme.twinLinkColor,
      twinGlow: theme.twinLinkColor.withValues(alpha: isDark ? 0.25 : 0.22),
      keyLockColors: [
        theme.keyArrowColor,
        theme.lockedArrowColor,
        theme.twinLinkColor,
      ],
    );
  }

  static final ArrowPalette obsidianFlow =
      ArrowPalette.fromTheme(ArrowTheme.obsidianFlow);
  static final ArrowPalette paperAndInk =
      ArrowPalette.fromTheme(ArrowTheme.paperAndInk);
  static final ArrowPalette midnightAurora =
      ArrowPalette.fromTheme(ArrowTheme.midnightAurora);
  static final ArrowPalette sunsetEmbers =
      ArrowPalette.fromTheme(ArrowTheme.sunsetEmbers);
  static final ArrowPalette matchaBreeze =
      ArrowPalette.fromTheme(ArrowTheme.matchaBreeze);

  // Backwards-compatible aliases
  static ArrowPalette get dark => obsidianFlow;
  static ArrowPalette get light => paperAndInk;
  static ArrowPalette get sage => matchaBreeze;

  static final List<ArrowPalette> all = [
    obsidianFlow,
    paperAndInk,
    midnightAurora,
    sunsetEmbers,
    matchaBreeze,
  ];

  static ArrowPalette byId(String id) {
    final resolved = ArrowTheme.byId(id);
    for (final p in all) {
      if (p.id == resolved.id) return p;
    }
    return obsidianFlow;
  }

  Color keyLockColorFor(int? lockId) {
    final idx = (lockId ?? 0).abs() % keyLockColors.length;
    return keyLockColors[idx];
  }
}
