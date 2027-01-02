import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/arrow_flow_game.dart';
import '../game/logic/arrow_model.dart';
import '../game/logic/daily_puzzle_service.dart';
import '../game/logic/star_rating.dart';
import '../theme/palette.dart';

/// Minimalist celebration sheet shown when the player clears a level.
class WinOverlay extends StatefulWidget {
  final ArrowFlowGame game;

  const WinOverlay({super.key, required this.game});

  @override
  State<WinOverlay> createState() => _WinOverlayState();
}

class _WinOverlayState extends State<WinOverlay> with TickerProviderStateMixin {
  static const int _starCount = StarRating.maxStars;
  static const Duration _staggerDelay = Duration(milliseconds: 180);
  static const Duration _popDuration = Duration(milliseconds: 420);

  late final List<AnimationController> _starControllers;
  late final List<Animation<double>> _starScales;
  late final AnimationController _coinController;
  late final Animation<double> _coinScale;
  final List<Timer> _starTimers = [];
  Timer? _coinTimer;
  Timer? _toastTimer;
  bool _showCopiedToast = false;
  late final int _earnedStars;
  late final int _coinsEarned;

  @override
  void initState() {
    super.initState();
    _earnedStars = widget.game.hudNotifier.value.earnedStars
        .clamp(StarRating.minStars, StarRating.maxStars);
    _coinsEarned = widget.game.hudNotifier.value.lastCoinsEarned;

    _starControllers = List.generate(
      _starCount,
      (_) => AnimationController(vsync: this, duration: _popDuration),
    );

    _starScales = _starControllers.map((controller) {
      return TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.0, end: 1.15)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 68,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.15, end: 1.0)
              .chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 32,
        ),
      ]).animate(controller);
    }).toList();

    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _coinScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 68,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.12, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 32,
      ),
    ]).animate(_coinController);

    for (var i = 0; i < _starCount; i++) {
      final index = i;
      final timer = Timer(_staggerDelay * index, () {
        if (!mounted) return;
        _starControllers[index].forward();
        if (index < _earnedStars) {
          unawaited(widget.game.feedback.playStarPop(index));
        }
      });
      _starTimers.add(timer);
    }

    if (_coinsEarned > 0) {
      _coinTimer = Timer(_staggerDelay * _starCount + const Duration(milliseconds: 60), () {
        if (!mounted) return;
        _coinController.forward();
        unawaited(widget.game.feedback.playCoinTick());
      });
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _coinTimer?.cancel();
    for (final timer in _starTimers) {
      timer.cancel();
    }
    _starTimers.clear();
    for (final controller in _starControllers) {
      controller.dispose();
    }
    _coinController.dispose();
    super.dispose();
  }

  Future<void> _copyShareSummary(HudSnapshot hud) async {
    final earnedStars =
        hud.earnedStars.clamp(StarRating.minStars, StarRating.maxStars);
    final summary = DailyPuzzleService.formatShareSummary(
      dailyNumber: hud.dailyNumber,
      stars: earnedStars,
      mistakes: hud.mistakesMade,
      maxFlowCombo: hud.maxCombo,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    await HapticFeedback.selectionClick();
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() => _showCopiedToast = true);
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _showCopiedToast = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: widget.game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final earnedStars =
            hud.earnedStars.clamp(StarRating.minStars, StarRating.maxStars);
        final unlockedSageNow = !hud.isDailyPuzzle && hud.levelNumber == 4;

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
                    // 3 crisp animated vector stars
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_starCount, (index) {
                        final isEarned = index < earnedStars;
                        final isCenter = index == 1;
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isCenter ? 10 : 4,
                          ),
                          child: Transform.translate(
                            offset: Offset(0, isCenter ? -6 : 0),
                            child: ScaleTransition(
                              scale: _starScales[index],
                              child: _StarGlyph(
                                palette: palette,
                                filled: isEarned,
                                size: isCenter ? 52 : 42,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),

                    if (hud.isBossLevel && !hud.isDailyPuzzle) ...[
                      const SizedBox(height: 10),
                      ScaleTransition(
                        scale: _coinScale,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.starGold.withValues(
                              alpha: palette.isDark ? 0.24 : 0.18,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.starGold.withValues(alpha: 0.72),
                              width: 1.1,
                            ),
                          ),
                          child: Text(
                            '2× MASTER BONUS',
                            style: TextStyle(
                              color: palette.starGold,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ],

                    if (_coinsEarned > 0) ...[
                      const SizedBox(height: 10),
                      ScaleTransition(
                        scale: _coinScale,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 5.5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.starGold.withValues(
                              alpha: palette.isDark ? 0.18 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: palette.starGold.withValues(alpha: 0.52),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🪙', style: TextStyle(fontSize: 13)),
                              const SizedBox(width: 5),
                              Text(
                                '+$_coinsEarned Coins',
                                style: TextStyle(
                                  color: palette.starGold,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    if (hud.isNewBestStars) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.starGold.withValues(
                            alpha: palette.isDark ? 0.20 : 0.16,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: palette.starGold.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          'New Best!',
                          style: TextStyle(
                            color: palette.starGold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    Text(
                      hud.isDailyPuzzle
                          ? 'Daily #${hud.dailyNumber} Cleared'
                          : 'Level ${hud.levelNumber} Cleared',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      StarRating.breakdownMessage(earnedStars),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: earnedStars == 3
                            ? palette.starGold
                            : palette.inkMuted,
                        fontSize: 14,
                        fontWeight: earnedStars == 3
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: _WinStat(
                            palette: palette,
                            label: 'LEVEL SCORE',
                            value: '${hud.levelScore}',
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
                            label: hud.mode == GameMode.blitz
                                ? 'BEST'
                                : 'MISTAKES',
                            value: hud.mode == GameMode.blitz
                                ? '${hud.bestBlitzScore}'
                                : '${hud.mistakesMade}',
                          ),
                        ),
                      ],
                    ),

                    if (hud.parMoves > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: hud.currentMoves <= hud.parMoves
                              ? palette.starGold.withValues(
                                  alpha: palette.isDark ? 0.14 : 0.10,
                                )
                              : palette.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: hud.currentMoves <= hud.parMoves
                                ? palette.starGold.withValues(alpha: 0.38)
                                : palette.boardBorder,
                          ),
                        ),
                        child: Text(
                          'Moves: ${hud.currentMoves} / Par ${hud.parMoves}',
                          style: TextStyle(
                            color: hud.currentMoves <= hud.parMoves
                                ? palette.starGold
                                : palette.inkMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],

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
                    if (hud.isDailyPuzzle) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: () => _copyShareSummary(hud),
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.ink,
                            foregroundColor: palette.background,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.share_rounded, size: 19),
                          label: const Text(
                            'Share',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: _showCopiedToast
                            ? Padding(
                                key: const ValueKey('copied_toast'),
                                padding: const EdgeInsets.only(top: 8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.accentSoft,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: palette.accent.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Text(
                                    'Copied to clipboard!',
                                    style: TextStyle(
                                      color: palette.accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('empty_toast')),
                      ),
                      if (earnedStars < 3) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: widget.game.isUiTransitioning
                                ? null
                                : widget.game.restartLevel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.starGold,
                              side: BorderSide(
                                color: palette.starGold.withValues(alpha: 0.55),
                                width: 1.3,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.star_rounded, size: 18),
                            label: const Text(
                              'Replay for 3★',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: widget.game.isUiTransitioning
                              ? null
                              : widget.game.returnToHome,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.inkMuted,
                          ),
                          child: const Text('Home'),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(
                              onPressed: widget.game.isUiTransitioning
                                  ? null
                                  : widget.game.restartLevel,
                              style: TextButton.styleFrom(
                                foregroundColor: palette.inkMuted,
                              ),
                              child: const Text('Replay'),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: widget.game.isUiTransitioning
                                  ? null
                                  : widget.game.returnToHome,
                              style: TextButton.styleFrom(
                                foregroundColor: palette.inkMuted,
                              ),
                              child: const Text('Home'),
                            ),
                          ],
                        ),
                      ],
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: widget.game.isUiTransitioning
                              ? null
                              : widget.game.nextLevel,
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
                      if (earnedStars < 3) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: widget.game.isUiTransitioning
                                ? null
                                : widget.game.restartLevel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.starGold,
                              side: BorderSide(
                                color: palette.starGold.withValues(alpha: 0.55),
                                width: 1.3,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.star_rounded, size: 18),
                            label: const Text(
                              'Replay for 3★',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: widget.game.isUiTransitioning
                              ? null
                              : widget.game.returnToHome,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.inkMuted,
                          ),
                          child: const Text('Home'),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(
                              onPressed: widget.game.isUiTransitioning
                                  ? null
                                  : widget.game.restartLevel,
                              style: TextButton.styleFrom(
                                foregroundColor: palette.inkMuted,
                              ),
                              child: const Text('Replay'),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: widget.game.isUiTransitioning
                                  ? null
                                  : widget.game.returnToHome,
                              style: TextButton.styleFrom(
                                foregroundColor: palette.inkMuted,
                              ),
                              child: const Text('Home'),
                            ),
                          ],
                        ),
                      ],
                    ],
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

class _StarGlyph extends StatelessWidget {
  final ArrowPalette palette;
  final bool filled;
  final double size;

  const _StarGlyph({
    required this.palette,
    required this.filled,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (filled)
          Container(
            width: size * 0.62,
            height: size * 0.62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: palette.starGold.withValues(
                    alpha: palette.isDark ? 0.34 : 0.24,
                  ),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        Icon(
          filled ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: filled ? palette.starGold : palette.starEmpty,
        ),
      ],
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
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
