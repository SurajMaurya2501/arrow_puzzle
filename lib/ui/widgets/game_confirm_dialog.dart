import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/logic/arrow_model.dart';
import '../../theme/palette.dart';

/// Visual variant used by [GameConfirmDialog] to pick its icon art and colors.
enum GameConfirmVariant {
  leaveLevel,
  exitApp,
}

/// Shows a game-styled confirmation dialog when the user tries to leave an
/// active level back to the Home screen.
///
/// Returns `true` if the user chose to go back to Home, `false` otherwise.
Future<bool> showLeaveLevelDialog({
  required BuildContext context,
  required ArrowPalette palette,
  required HudSnapshot hud,
}) async {
  final stageLabel = hud.isDailyPuzzle
      ? 'Daily #${hud.dailyNumber}'
      : 'Level ${hud.levelNumber}';
  final cleared = hud.arrowsCleared;
  final total = hud.totalArrows;
  final message = hud.isDailyPuzzle
      ? 'Your current run on $stageLabel will reset if you leave now.'
      : 'Your board progress on $stageLabel is saved so you can resume anytime.';

  final result = await _showGameConfirmDialog(
    context: context,
    palette: palette,
    variant: GameConfirmVariant.leaveLevel,
    badgeLabel: stageLabel.toUpperCase(),
    title: 'Pause & Head Home?',
    message: message,
    confirmLabel: 'Home',
    confirmIcon: Icons.home_rounded,
    cancelLabel: 'Keep Playing',
    cancelIcon: Icons.play_arrow_rounded,
    progressValue: hud.progress,
    progressLabel: total > 0 ? '$cleared / $total cleared' : null,
    secondaryStatIcon: hud.mode == GameMode.blitz
        ? Icons.bolt_rounded
        : Icons.favorite_rounded,
    secondaryStatLabel: hud.mode == GameMode.blitz
        ? '${hud.blitzSecondsLeft.ceil()}s left'
        : '${hud.lives} / ${hud.maxLives}',
    secondaryStatColor: hud.mode == GameMode.blitz
        ? palette.accent
        : palette.heart,
  );
  return result ?? false;
}

/// Shows a game-styled confirmation dialog when the user tries to exit the app
/// from the Home screen.
///
/// Returns `true` if the user chose to exit the application, `false` otherwise.
Future<bool> showExitGameDialog({
  required BuildContext context,
  required ArrowPalette palette,
  required HudSnapshot hud,
}) async {
  final hasStreak = hud.currentDailyStreak > 0;
  final subtitle = hasStreak
      ? 'Your ${hud.currentDailyStreak}-day streak and progress are safely stored.'
      : 'Your level progress and coins are saved. Ready to call it a day?';

  final result = await _showGameConfirmDialog(
    context: context,
    palette: palette,
    variant: GameConfirmVariant.exitApp,
    badgeLabel: 'ARROWFLOW',
    title: 'Leaving So Soon?',
    message: subtitle,
    confirmLabel: 'Exit Game',
    confirmIcon: Icons.power_settings_new_rounded,
    cancelLabel: 'Stay & Play',
    cancelIcon: Icons.arrow_forward_rounded,
    secondaryStatIcon: Icons.star_rounded,
    secondaryStatLabel: 'Level ${hud.levelNumber}',
    secondaryStatColor: palette.starGold,
    extraStatIcon: Icons.monetization_on_rounded,
    extraStatLabel: '${hud.totalCoins}',
    extraStatColor: palette.starGold,
  );
  return result ?? false;
}

Future<bool?> _showGameConfirmDialog({
  required BuildContext context,
  required ArrowPalette palette,
  required GameConfirmVariant variant,
  required String badgeLabel,
  required String title,
  required String message,
  required String confirmLabel,
  required IconData confirmIcon,
  required String cancelLabel,
  required IconData cancelIcon,
  double? progressValue,
  String? progressLabel,
  IconData? secondaryStatIcon,
  String? secondaryStatLabel,
  Color? secondaryStatColor,
  IconData? extraStatIcon,
  String? extraStatLabel,
  Color? extraStatColor,
}) {
  HapticFeedback.lightImpact();
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss dialog',
    barrierColor: Colors.black.withValues(alpha: palette.isDark ? 0.72 : 0.48),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return RepaintBoundary(
        child: _GameConfirmDialog(
          palette: palette,
          variant: variant,
          badgeLabel: badgeLabel,
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          confirmIcon: confirmIcon,
          cancelLabel: cancelLabel,
          cancelIcon: cancelIcon,
          progressValue: progressValue,
          progressLabel: progressLabel,
          secondaryStatIcon: secondaryStatIcon,
          secondaryStatLabel: secondaryStatLabel,
          secondaryStatColor: secondaryStatColor,
          extraStatIcon: extraStatIcon,
          extraStatLabel: extraStatLabel,
          extraStatColor: extraStatColor,
        ),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final scale = Tween<double>(begin: 0.92, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        ),
      );
      final slide = Tween<Offset>(
        begin: const Offset(0, 0.035),
        end: Offset.zero,
      ).animate(fade);

      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: slide,
          child: ScaleTransition(
            scale: scale,
            child: child,
          ),
        ),
      );
    },
  );
}

class _GameConfirmDialog extends StatefulWidget {
  final ArrowPalette palette;
  final GameConfirmVariant variant;
  final String badgeLabel;
  final String title;
  final String message;
  final String confirmLabel;
  final IconData confirmIcon;
  final String cancelLabel;
  final IconData cancelIcon;
  final double? progressValue;
  final String? progressLabel;
  final IconData? secondaryStatIcon;
  final String? secondaryStatLabel;
  final Color? secondaryStatColor;
  final IconData? extraStatIcon;
  final String? extraStatLabel;
  final Color? extraStatColor;

  const _GameConfirmDialog({
    required this.palette,
    required this.variant,
    required this.badgeLabel,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.confirmIcon,
    required this.cancelLabel,
    required this.cancelIcon,
    this.progressValue,
    this.progressLabel,
    this.secondaryStatIcon,
    this.secondaryStatLabel,
    this.secondaryStatColor,
    this.extraStatIcon,
    this.extraStatLabel,
    this.extraStatColor,
  });

  @override
  State<_GameConfirmDialog> createState() => _GameConfirmDialogState();
}

class _GameConfirmDialogState extends State<_GameConfirmDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _emblemController;

  @override
  void initState() {
    super.initState();
    _emblemController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _emblemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isExit = widget.variant == GameConfirmVariant.exitApp;
    final toneColor = isExit ? palette.error : palette.accent;
    final cardBgTop = palette.isDark
        ? Color.lerp(palette.surface, toneColor, 0.08)!
        : Color.lerp(palette.surface, toneColor, 0.05)!;
    final cardBgBottom = palette.surface;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 356),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: toneColor.withValues(alpha: palette.isDark ? 0.22 : 0.14),
                  blurRadius: 24,
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: palette.isDark ? 0.50 : 0.18),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [cardBgTop, cardBgBottom],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: toneColor.withValues(alpha: palette.isDark ? 0.42 : 0.34),
                    width: 1.5,
                  ),
                ),
                child: Stack(
                  children: [
                    // Subtle decorative corner dot grid matching the game board.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _DialogGridAccentPainter(
                            color: toneColor.withValues(
                              alpha: palette.isDark ? 0.07 : 0.06,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Content
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Top pill badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: toneColor.withValues(
                                alpha: palette.isDark ? 0.18 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: toneColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: toneColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  widget.badgeLabel,
                                  style: TextStyle(
                                    color: toneColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Animated floating emblem with arrow motif
                          _AnimatedEmblem(
                            palette: palette,
                            toneColor: toneColor,
                            variant: widget.variant,
                            controller: _emblemController,
                          ),

                          const SizedBox(height: 16),

                          Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              height: 1.15,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.inkMuted,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),

                          // Optional progress strip + stat pills
                          if (widget.progressValue != null ||
                              widget.secondaryStatLabel != null ||
                              widget.extraStatLabel != null) ...[
                            const SizedBox(height: 18),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surfaceElevated.withValues(
                                  alpha: palette.isDark ? 0.72 : 0.85,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: palette.boardBorder,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget.secondaryStatLabel != null ||
                                      widget.progressLabel != null)
                                    Row(
                                      mainAxisAlignment: widget.extraStatLabel != null
                                          ? MainAxisAlignment.spaceEvenly
                                          : MainAxisAlignment.spaceBetween,
                                      children: [
                                        if (widget.progressLabel != null)
                                          Text(
                                            widget.progressLabel!,
                                            style: TextStyle(
                                              color: palette.ink,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        if (widget.secondaryStatLabel != null)
                                          _StatChip(
                                            icon: widget.secondaryStatIcon,
                                            label: widget.secondaryStatLabel!,
                                            color: widget.secondaryStatColor ??
                                                palette.accent,
                                            textColor: palette.ink,
                                          ),
                                        if (widget.extraStatLabel != null)
                                          _StatChip(
                                            icon: widget.extraStatIcon,
                                            label: widget.extraStatLabel!,
                                            color: widget.extraStatColor ??
                                                palette.starGold,
                                            textColor: palette.ink,
                                          ),
                                      ],
                                    ),
                                  if (widget.progressValue != null) ...[
                                    const SizedBox(height: 9),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: widget.progressValue!.clamp(0.0, 1.0),
                                        minHeight: 7,
                                        backgroundColor: palette.boardBorder,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          palette.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 22),

                          // Primary "Stay / Keep Playing" button + Secondary "Home / Exit"
                          _GameActionButton(
                            label: widget.cancelLabel,
                            icon: widget.cancelIcon,
                            backgroundColor: palette.accent,
                            foregroundColor: _contrastOn(palette.accent),
                            shadowColor: palette.accent,
                            isPrimary: true,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).pop(false);
                            },
                          ),
                          const SizedBox(height: 10),
                          _GameActionButton(
                            label: widget.confirmLabel,
                            icon: widget.confirmIcon,
                            backgroundColor: isExit
                                ? palette.errorSoft
                                : palette.surfaceElevated,
                            foregroundColor: isExit
                                ? palette.error
                                : palette.ink,
                            borderColor: isExit
                                ? palette.error.withValues(alpha: 0.38)
                                : palette.boardBorder,
                            isPrimary: false,
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              Navigator.of(context).pop(true);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _contrastOn(Color color) {
    return color.computeLuminance() > 0.5
        ? const Color(0xFF0E1117)
        : Colors.white;
  }
}

class _StatChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;
  final Color textColor;

  const _StatChip({
    this.icon,
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _AnimatedEmblem extends StatelessWidget {
  final ArrowPalette palette;
  final Color toneColor;
  final GameConfirmVariant variant;
  final AnimationController controller;

  const _AnimatedEmblem({
    required this.palette,
    required this.toneColor,
    required this.variant,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final isExit = variant == GameConfirmVariant.exitApp;

    // Pre-build static medallion and ring once so the animation loop only
    // updates GPU-friendly transforms and opacity without triggering layout.
    final staticRing = Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: toneColor.withValues(alpha: 0.34),
          width: 1.5,
        ),
      ),
    );

    final staticMedallion = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            toneColor.withValues(alpha: palette.isDark ? 0.28 : 0.20),
            toneColor.withValues(alpha: palette.isDark ? 0.10 : 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: toneColor.withValues(alpha: 0.55),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: toneColor.withValues(
              alpha: palette.isDark ? 0.24 : 0.16,
            ),
            blurRadius: 14,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Icon(
        isExit ? Icons.logout_rounded : Icons.home_outlined,
        size: 30,
        color: toneColor,
      ),
    );

    return RepaintBoundary(
      child: SizedBox(
        width: 86,
        height: 86,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final t = controller.value * math.pi * 2;
            final bob = math.sin(t) * 2.5;
            final ringPulse = 0.5 + 0.5 * math.sin(t);

            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: 1.0 + ringPulse * 0.08,
                  child: Opacity(
                    opacity: 0.42 + (1.0 - ringPulse) * 0.55,
                    child: staticRing,
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, bob),
                  child: child,
                ),
              ],
            );
          },
          child: staticMedallion,
        ),
      ),
    );
  }
}

class _GameActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final Color? shadowColor;
  final bool isPrimary;
  final VoidCallback onTap;

  const _GameActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    this.shadowColor,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  State<_GameActionButton> createState() => _GameActionButtonState();
}

class _GameActionButtonState extends State<_GameActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pressOffset = _pressed ? 3.0 : 0.0;
    final bottomEdgeColor = Color.lerp(
      widget.backgroundColor,
      Colors.black,
      widget.isPrimary ? 0.28 : 0.18,
    )!;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, pressOffset, 0),
        width: double.infinity,
        height: widget.isPrimary ? 54 : 48,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(18),
          border: widget.borderColor != null
              ? Border.all(color: widget.borderColor!, width: 1.3)
              : null,
          boxShadow: [
            if (!_pressed)
              BoxShadow(
                color: bottomEdgeColor,
                offset: const Offset(0, 3.5),
                blurRadius: 0,
              ),
            if (widget.shadowColor != null)
              BoxShadow(
                color: widget.shadowColor!.withValues(alpha: _pressed ? 0.16 : 0.26),
                blurRadius: _pressed ? 8 : 14,
                offset: const Offset(0, 5),
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.icon,
              size: widget.isPrimary ? 21 : 19,
              color: widget.foregroundColor,
            ),
            const SizedBox(width: 8),
            Text(
              widget.label,
              style: TextStyle(
                color: widget.foregroundColor,
                fontSize: widget.isPrimary ? 16 : 14.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogGridAccentPainter extends CustomPainter {
  final Color color;

  const _DialogGridAccentPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const spacing = 22.0;
    const radius = 1.6;
    for (double y = 14; y < 96; y += spacing) {
      for (double x = 14; x < size.width - 10; x += spacing) {
        final fade = (1.0 - y / 96.0).clamp(0.0, 1.0);
        paint.color = color.withValues(alpha: color.a * fade);
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DialogGridAccentPainter oldDelegate) =>
      oldDelegate.color != color;
}
