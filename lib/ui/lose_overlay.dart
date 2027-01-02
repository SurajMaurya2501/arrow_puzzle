import 'package:flutter/material.dart';

import '../game/arrow_flow_game.dart';
import '../theme/palette.dart';

/// Calm minimalist retry sheet shown on out-of-hearts or Blitz timeout.
class LoseOverlay extends StatelessWidget {
  final ArrowFlowGame game;

  const LoseOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final isDeadlocked = hud.isDeadlocked;
        final isTimeout = !isDeadlocked && hud.lives > 0 && hud.blitzSecondsLeft <= 0;

        final icon = isDeadlocked
            ? Icons.lock_clock_outlined
            : (isTimeout ? Icons.timer_off_outlined : Icons.heart_broken_outlined);
        final title = isDeadlocked
            ? 'Board Deadlocked'
            : (isTimeout ? "Time's Up" : 'Out of Hearts');
        final stageLabel = hud.isDailyPuzzle
            ? 'Daily #${hud.dailyNumber}'
            : 'Level ${hud.levelNumber}';
        final subtitle = isDeadlocked
            ? 'Arrows Cleared: ${hud.arrowsCleared} / ${hud.totalArrows}'
            : '${hud.remainingArrows} arrow${hud.remainingArrows == 1 ? '' : 's'} left on $stageLabel';
        final buttonLabel = isDeadlocked ? 'Retry Level' : 'Try Again';

        return ColoredBox(
          color: palette.background.withValues(alpha: 0.62),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 340),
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
                        color: palette.errorSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 26,
                        color: palette.error,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: palette.inkMuted,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: _LoseStat(
                            palette: palette,
                            label: 'SCORE',
                            value: '${hud.score}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _LoseStat(
                            palette: palette,
                            label: 'MAX FLOW',
                            value: '${hud.maxCombo}×',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: game.isUiTransitioning
                            ? null
                            : game.restartLevel,
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.ink,
                          foregroundColor: palette.background,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.refresh_rounded, size: 19),
                            const SizedBox(width: 8),
                            Text(
                              buttonLabel,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: game.isUiTransitioning
                          ? null
                          : game.returnToHome,
                      style: TextButton.styleFrom(
                        foregroundColor: palette.inkMuted,
                      ),
                      child: const Text('Back to Home'),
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

class _LoseStat extends StatelessWidget {
  final ArrowPalette palette;
  final String label;
  final String value;

  const _LoseStat({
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
