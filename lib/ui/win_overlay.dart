import 'package:flutter/material.dart';

import '../game/arrow_flow_game.dart';
import '../game/logic/arrow_model.dart';
import '../theme/palette.dart';

/// Minimalist sheet shown when the player clears a level.
class WinOverlay extends StatelessWidget {
  final ArrowFlowGame game;

  const WinOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final unlockedSageNow = hud.levelNumber == 4;

        return ColoredBox(
          color: palette.background.withValues(alpha: 0.58),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 360),
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: palette.boardBorder, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: palette.accentSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 28,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Level ${hud.levelNumber} Cleared',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hud.levelTitle ?? 'Smooth flow.',
                      style: TextStyle(
                        color: palette.inkMuted,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: _WinStat(
                            palette: palette,
                            label: 'SCORE',
                            value: '${hud.score}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _WinStat(
                            palette: palette,
                            label: 'MAX FLOW',
                            value: '${hud.maxCombo}×',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _WinStat(
                            palette: palette,
                            label: hud.mode == GameMode.blitz ? 'BEST' : 'HEARTS',
                            value: hud.mode == GameMode.blitz
                                ? '${hud.bestBlitzScore}'
                                : '${hud.lives}/${hud.maxLives}',
                          ),
                        ),
                      ],
                    ),

                    if (unlockedSageNow) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: ArrowPalette.sage.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: ArrowPalette.sage.boardBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.palette_outlined,
                              size: 16,
                              color: ArrowPalette.sage.accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'New Theme Unlocked: Sage',
                              style: TextStyle(
                                color: ArrowPalette.sage.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: game.nextLevel,
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.ink,
                          foregroundColor: palette.background,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Next Level',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: game.restartLevel,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.inkMuted,
                          ),
                          child: const Text('Replay'),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: game.returnToHome,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.inkMuted,
                          ),
                          child: const Text('Home'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WinStat extends StatelessWidget {
  final ArrowPalette palette;
  final String label;
  final String value;

  const _WinStat({
    required this.palette,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.inkSubtle,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: palette.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
