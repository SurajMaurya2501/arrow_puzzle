import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../theme/palette.dart';

/// Opens the clean minimalist Theme Picker bottom sheet displaying all 5
/// animated themes as live mini preview cards.
Future<void> showThemePickerSheet({
  required BuildContext context,
  required ValueNotifier<String> selectedThemeIdListenable,
  required ValueChanged<String> onSelectTheme,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _ThemePickerSheet(
      selectedThemeIdListenable: selectedThemeIdListenable,
      onSelectTheme: onSelectTheme,
    ),
  );
}

class _ThemePickerSheet extends StatelessWidget {
  final ValueNotifier<String> selectedThemeIdListenable;
  final ValueChanged<String> onSelectTheme;

  const _ThemePickerSheet({
    required this.selectedThemeIdListenable,
    required this.onSelectTheme,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: selectedThemeIdListenable,
      builder: (context, selectedId, _) {
        final palette = ArrowPalette.byId(selectedId);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: palette.boardBorder, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: palette.shadow,
                blurRadius: 28,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.boardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.palette_outlined,
                      size: 20,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Themes',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${ArrowTheme.all.length} styles',
                      style: TextStyle(
                        color: palette.inkSubtle,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...ArrowTheme.all.map((theme) {
                  final isSelected = theme.id == selectedId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ThemePreviewCard(
                      theme: theme,
                      activePalette: palette,
                      selected: isSelected,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelectTheme(theme.id);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  final ArrowTheme theme;
  final ArrowPalette activePalette;
  final bool selected;
  final VoidCallback onTap;

  const _ThemePreviewCard({
    required this.theme,
    required this.activePalette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? theme.accentColor
        : activePalette.boardBorder.withValues(alpha: 0.9);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? theme.accentColor.withValues(alpha: activePalette.isDark ? 0.14 : 0.10)
                : activePalette.surfaceElevated.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              // Mini swatch showing background gradient + board card + mini arrows
              _MiniThemeSwatch(theme: theme),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          theme.name,
                          style: TextStyle(
                            color: activePalette.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: activePalette.boardBorder.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            theme.isDark ? 'DARK' : 'LIGHT',
                            style: TextStyle(
                              color: activePalette.inkMuted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      theme.subtitle,
                      style: TextStyle(
                        color: activePalette.inkMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Foreground arrow color dots
                    Row(
                      children: [
                        _MiniDot(color: theme.standardArrowColor, border: theme.gridDotColor),
                        const SizedBox(width: 5),
                        _MiniDot(color: theme.keyArrowColor),
                        const SizedBox(width: 5),
                        _MiniDot(color: theme.lockedArrowColor),
                        const SizedBox(width: 5),
                        _MiniDot(color: theme.pivotArrowColor),
                        const SizedBox(width: 5),
                        _MiniDot(color: theme.twinLinkColor),
                        const SizedBox(width: 5),
                        _MiniDot(color: theme.deflectorColor),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? theme.accentColor : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? theme.accentColor
                        : activePalette.inkSubtle.withValues(alpha: 0.45),
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: theme.isDark
                            ? const Color(0xFF0E1216)
                            : Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniDot extends StatelessWidget {
  final Color color;
  final Color? border;

  const _MiniDot({required this.color, this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: border != null ? Border.all(color: border!, width: 0.8) : null,
      ),
    );
  }
}

class _MiniThemeSwatch extends StatelessWidget {
  final ArrowTheme theme;

  const _MiniThemeSwatch({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.gridDotColor.withValues(alpha: 0.7),
          width: 1.0,
        ),
        gradient: RadialGradient(
          center: const Alignment(-0.45, -0.45),
          radius: 1.35,
          colors: [
            Color.lerp(theme.backgroundBaseColor, theme.accentColor, 0.24)!,
            Color.lerp(
              theme.backgroundBaseColor,
              theme.secondaryBgAccent,
              0.16,
            )!,
            theme.backgroundBaseColor,
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: 40,
          height: 30,
          decoration: BoxDecoration(
            color: theme.boardCardColor,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: theme.gridDotColor.withValues(alpha: 0.6),
              width: 0.9,
            ),
          ),
          child: CustomPaint(
            painter: _MiniArrowsPainter(theme: theme),
          ),
        ),
      ),
    );
  }
}

class _MiniArrowsPainter extends CustomPainter {
  final ArrowTheme theme;

  _MiniArrowsPainter({required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Standard arrow (top-left, right)
    p.color = theme.standardArrowColor;
    _drawArrow(canvas, Offset(size.width * 0.28, size.height * 0.34), 6.0, 0, p);

    // Key arrow (top-right, down)
    p.color = theme.keyArrowColor;
    _drawArrow(canvas, Offset(size.width * 0.72, size.height * 0.34), 5.5, 1.57, p);

    // Accent/locked arrow (bottom-left, up)
    p.color = theme.accentColor;
    _drawArrow(canvas, Offset(size.width * 0.28, size.height * 0.70), 5.5, -1.57, p);

    // Pivot/twin arrow (bottom-right, left)
    p.color = theme.pivotArrowColor;
    _drawArrow(canvas, Offset(size.width * 0.72, size.height * 0.70), 6.0, 3.14, p);
  }

  void _drawArrow(Canvas canvas, Offset center, double halfLen, double angle, Paint p) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawLine(Offset(-halfLen * 0.75, 0), Offset(halfLen * 0.75, 0), p);
    final path = Path()
      ..moveTo(halfLen * 0.25, -halfLen * 0.5)
      ..lineTo(halfLen * 0.75, 0)
      ..lineTo(halfLen * 0.25, halfLen * 0.5);
    canvas.drawPath(path, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniArrowsPainter oldDelegate) =>
      oldDelegate.theme != theme;
}
