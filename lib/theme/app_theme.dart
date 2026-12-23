import 'package:flutter/material.dart';

/// Background animation styles rendered by `AnimatedThemeBackground`.
enum ThemeBgStyle {
  /// Slow drifting faint ambient glow orbs + subtle breathing dot grid.
  obsidianGlow,

  /// Calm floating translucent geometric arcs/rings like ink on paper.
  paperRings,

  /// Two large ultra-soft radial gradient blobs (teal & indigo) drifting diagonally.
  midnightAurora,

  /// Sparse tiny warm sparks/bokeh circles rising upward and gently fading out.
  sunsetEmbers,

  /// Subtle floating diagonal light ribbons / minimal leaf ovals drifting smoothly.
  matchaBreeze,
}

/// Complete theme definition for ArrowFlow combining background animation style,
/// surface colors, and high-contrast foreground puzzle palette.
@immutable
class ArrowTheme {
  final String id;
  final String name;
  final String subtitle;
  final bool isDark;
  final Color backgroundBaseColor;
  final Color boardCardColor;
  final Color gridDotColor;

  // Foreground puzzle palette
  final Color standardArrowColor;
  final Color keyArrowColor;
  final Color lockedArrowColor;
  final Color pivotArrowColor;
  final Color twinLinkColor;
  final Color deflectorColor;
  final Color accentColor;
  final Color textColor;

  // Secondary background tint for multi-blob/accent animations
  final Color secondaryBgAccent;

  final ThemeBgStyle bgStyle;

  const ArrowTheme({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.isDark,
    required this.backgroundBaseColor,
    required this.boardCardColor,
    required this.gridDotColor,
    required this.standardArrowColor,
    required this.keyArrowColor,
    required this.lockedArrowColor,
    required this.pivotArrowColor,
    required this.twinLinkColor,
    required this.deflectorColor,
    required this.accentColor,
    required this.textColor,
    required this.secondaryBgAccent,
    required this.bgStyle,
  });

  /// 1. Obsidian Flow (Default Dark)
  static const ArrowTheme obsidianFlow = ArrowTheme(
    id: 'obsidian_flow',
    name: 'Obsidian Flow',
    subtitle: 'Deep slate · ambient orbs',
    isDark: true,
    backgroundBaseColor: Color(0xFF121417),
    boardCardColor: Color(0xFF171A1E),
    gridDotColor: Color(0xFF343B45),
    standardArrowColor: Color(0xFFF2EFE9),
    keyArrowColor: Color(0xFFEAB354),
    lockedArrowColor: Color(0xFF58C4BD),
    pivotArrowColor: Color(0xFF78B7E0),
    twinLinkColor: Color(0xFFC98BE8),
    deflectorColor: Color(0xFF56D4E8),
    accentColor: Color(0xFF58C4BD),
    textColor: Color(0xFFF2EFE9),
    secondaryBgAccent: Color(0xFF3B82A6),
    bgStyle: ThemeBgStyle.obsidianGlow,
  );

  /// 2. Paper & Ink (Minimalist Light)
  static const ArrowTheme paperAndInk = ArrowTheme(
    id: 'paper_and_ink',
    name: 'Paper & Ink',
    subtitle: 'Warm ivory · drifting rings',
    isDark: false,
    backgroundBaseColor: Color(0xFFF7F5F0),
    boardCardColor: Color(0xFFFCFBF7),
    gridDotColor: Color(0xFFD5CFC2),
    standardArrowColor: Color(0xFF1F2421),
    keyArrowColor: Color(0xFFC88A2E),
    lockedArrowColor: Color(0xFF2B7A78),
    pivotArrowColor: Color(0xFF3E6B89),
    twinLinkColor: Color(0xFF9C5FA8),
    deflectorColor: Color(0xFF1A8CA6),
    accentColor: Color(0xFF2B7A78),
    textColor: Color(0xFF1F2421),
    secondaryBgAccent: Color(0xFF8C7B65),
    bgStyle: ThemeBgStyle.paperRings,
  );

  /// 3. Midnight Aurora (Dark)
  static const ArrowTheme midnightAurora = ArrowTheme(
    id: 'midnight_aurora',
    name: 'Midnight Aurora',
    subtitle: 'Deep navy · aurora glow',
    isDark: true,
    backgroundBaseColor: Color(0xFF0B1020),
    boardCardColor: Color(0xFF11182C),
    gridDotColor: Color(0xFF283556),
    standardArrowColor: Color(0xFFEDF4FF),
    keyArrowColor: Color(0xFFF0C674),
    lockedArrowColor: Color(0xFF2DD4BF),
    pivotArrowColor: Color(0xFF818CF8),
    twinLinkColor: Color(0xFFC084FC),
    deflectorColor: Color(0xFF38BDF8),
    accentColor: Color(0xFF2DD4BF),
    textColor: Color(0xFFEDF4FF),
    secondaryBgAccent: Color(0xFF6366F1),
    bgStyle: ThemeBgStyle.midnightAurora,
  );

  /// 4. Sunset Embers (Warm Dark)
  static const ArrowTheme sunsetEmbers = ArrowTheme(
    id: 'sunset_embers',
    name: 'Sunset Embers',
    subtitle: 'Charcoal plum · rising bokeh',
    isDark: true,
    backgroundBaseColor: Color(0xFF1A1318),
    boardCardColor: Color(0xFF221920),
    gridDotColor: Color(0xFF45333E),
    standardArrowColor: Color(0xFFFBF0E4),
    keyArrowColor: Color(0xFFF4A261),
    lockedArrowColor: Color(0xFFF28482),
    pivotArrowColor: Color(0xFFE9C46A),
    twinLinkColor: Color(0xFFE07A9A),
    deflectorColor: Color(0xFFF6BD60),
    accentColor: Color(0xFFF28482),
    textColor: Color(0xFFFBF0E4),
    secondaryBgAccent: Color(0xFFF4A261),
    bgStyle: ThemeBgStyle.sunsetEmbers,
  );

  /// 5. Matcha Breeze (Calm Light)
  static const ArrowTheme matchaBreeze = ArrowTheme(
    id: 'matcha_breeze',
    name: 'Matcha Breeze',
    subtitle: 'Soft sage · leaf ribbons',
    isDark: false,
    backgroundBaseColor: Color(0xFFF1F5F0),
    boardCardColor: Color(0xFFF8FAF7),
    gridDotColor: Color(0xFFC2CEC1),
    standardArrowColor: Color(0xFF1E2D24),
    keyArrowColor: Color(0xFFC48B2B),
    lockedArrowColor: Color(0xFF3A7B73),
    pivotArrowColor: Color(0xFF4B6D8A),
    twinLinkColor: Color(0xFF8C5D99),
    deflectorColor: Color(0xFF2F8B8A),
    accentColor: Color(0xFF4A7C59),
    textColor: Color(0xFF1E2D24),
    secondaryBgAccent: Color(0xFF7CA982),
    bgStyle: ThemeBgStyle.matchaBreeze,
  );

  static const List<ArrowTheme> all = [
    obsidianFlow,
    paperAndInk,
    midnightAurora,
    sunsetEmbers,
    matchaBreeze,
  ];

  /// Looks up a theme by ID, supporting legacy IDs from earlier builds.
  static ArrowTheme byId(String id) {
    switch (id) {
      case 'ink_dark':
        return obsidianFlow;
      case 'paper_light':
        return paperAndInk;
      case 'moss_sage':
        return matchaBreeze;
    }
    for (final theme in all) {
      if (theme.id == id) return theme;
    }
    return obsidianFlow;
  }
}
