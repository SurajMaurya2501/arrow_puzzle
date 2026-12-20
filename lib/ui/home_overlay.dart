import 'package:flutter/material.dart';

import '../game/arrow_flow_game.dart';
import '../game/logic/arrow_model.dart';
import '../theme/palette.dart';

/// Minimalist "Paper & Ink" home screen overlay floating above the live board.
class HomeOverlay extends StatelessWidget {
  final ArrowFlowGame game;

  const HomeOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.background.withValues(alpha: 0.84),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                children: [
                  // Top utility row: Theme dots + Sound/Haptic toggles
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _ThemeDots(
                        palette: palette,
                        unlockedIds: hud.unlockedThemeIds,
                        onSelect: game.selectTheme,
                      ),
                      Row(
                        children: [
                          _MiniIconButton(
                            palette: palette,
                            icon: hud.soundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            tooltip: 'Sound',
                            onTap: game.toggleSound,
                          ),
                          const SizedBox(width: 8),
                          _MiniIconButton(
                            palette: palette,
                            icon: hud.hapticsEnabled
                                ? Icons.vibration_rounded
                                : Icons.smartphone_rounded,
                            tooltip: 'Haptics',
                            active: hud.hapticsEnabled,
                            onTap: game.toggleHaptics,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Spacer(flex: 2),

                  // Minimalist geometric logo mark
                  _BrandMark(palette: palette),
                  const SizedBox(height: 18),
                  Text(
                    'ArrowFlow',
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.4,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Clear the path. Find the flow.',
                    style: TextStyle(
                      color: palette.inkMuted,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.2,
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Compact stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _StatPill(
                        palette: palette,
                        label: 'LEVEL',
                        value: '${hud.levelNumber}',
                      ),
                      const SizedBox(width: 12),
                      _StatPill(
                        palette: palette,
                        label: hud.mode == GameMode.blitz ? 'BLITZ BEST' : 'BEST',
                        value:
                            '${hud.mode == GameMode.blitz ? hud.bestBlitzScore : hud.highScore}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Zen / Blitz segmented mode toggle
                  _ModeSelector(
                    palette: palette,
                    mode: hud.mode,
                    onChanged: game.setMode,
                  ),
                  const SizedBox(height: 20),

                  // Primary Play CTA
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: FilledButton(
                      onPressed: () => game.startGame(selectedMode: hud.mode),
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.ink,
                        foregroundColor: palette.background,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            hud.mode == GameMode.blitz
                                ? 'Start Blitz · 60s'
                                : (hud.levelNumber > 1
                                    ? 'Continue · Level ${hud.levelNumber}'
                                    : 'Play'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Subtle quick feature legend
                  Text(
                    'Keys unlock locks (Lv 8) · Dots pivot safely (Lv 15)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.inkSubtle,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const Spacer(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BrandMark extends StatelessWidget {
  final ArrowPalette palette;
  const _BrandMark({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: palette.boardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.boardBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _LogoPainter(palette: palette),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final ArrowPalette palette;
  const _LogoPainter({required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final paint = Paint()
      ..color = palette.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4.2;

    // Upper accent arrow pointing right
    paint.color = palette.accent;
    canvas.drawLine(Offset(cx - 14, cy - 9), Offset(cx + 14, cy - 9), paint);
    final topHead = Path()
      ..moveTo(cx + 6, cy - 16)
      ..lineTo(cx + 14, cy - 9)
      ..lineTo(cx + 6, cy - 2);
    canvas.drawPath(topHead, paint);

    // Lower ink arrow pointing left
    paint.color = palette.ink;
    canvas.drawLine(Offset(cx + 14, cy + 9), Offset(cx - 14, cy + 9), paint);
    final botHead = Path()
      ..moveTo(cx - 6, cy + 2)
      ..lineTo(cx - 14, cy + 9)
      ..lineTo(cx - 6, cy + 16);
    canvas.drawPath(botHead, paint);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

class _ThemeDots extends StatelessWidget {
  final ArrowPalette palette;
  final List<String> unlockedIds;
  final ValueChanged<String> onSelect;

  const _ThemeDots({
    required this.palette,
    required this.unlockedIds,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ArrowPalette.all.map((p) {
          final unlocked = unlockedIds.contains(p.id);
          final selected = p.id == palette.id;
          return GestureDetector(
            onTap: unlocked ? () => onSelect(p.id) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: selected ? 20 : 16,
                height: selected ? 20 : 16,
                decoration: BoxDecoration(
                  color: unlocked ? p.background : palette.boardBorder,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? palette.accent : p.inkMuted.withValues(alpha: 0.4),
                    width: selected ? 2.4 : 1.2,
                  ),
                ),
                child: unlocked
                    ? null
                    : Icon(Icons.lock_rounded, size: 9, color: palette.inkMuted),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final ArrowPalette palette;
  final GameMode mode;
  final ValueChanged<GameMode> onChanged;

  const _ModeSelector({
    required this.palette,
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Row(
        children: [
          _segment('Zen Mode', Icons.spa_rounded, GameMode.zen),
          _segment('Blitz 60s', Icons.bolt_rounded, GameMode.blitz),
        ],
      ),
    );
  }

  Widget _segment(String label, IconData icon, GameMode target) {
    final active = mode == target;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(target),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? palette.accent : palette.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? palette.ink : palette.inkMuted,
                  fontSize: 14,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final ArrowPalette palette;
  final String label;
  final String value;

  const _StatPill({
    required this.palette,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.inkSubtle,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: palette.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _MiniIconButton({
    required this.palette,
    required this.icon,
    required this.tooltip,
    this.active = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: palette.surfaceElevated,
        foregroundColor: active ? palette.ink : palette.inkSubtle,
        side: BorderSide(color: palette.boardBorder),
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(icon, size: 19),
    );
  }
}
