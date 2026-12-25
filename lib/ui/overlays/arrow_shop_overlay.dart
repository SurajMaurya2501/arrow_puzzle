import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../theme/arrow_skins.dart';
import '../../theme/palette.dart';

/// Opens the theme-aware Arrow Shop modal bottom sheet displaying all 6
/// vector arrow skins with live `CustomPainter` previews.
Future<void> showArrowShopOverlay({
  required BuildContext context,
  required ArrowFlowGame game,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _ArrowShopSheet(game: game),
  );
}

class _ArrowShopSheet extends StatefulWidget {
  final ArrowFlowGame game;

  const _ArrowShopSheet({required this.game});

  @override
  State<_ArrowShopSheet> createState() => _ArrowShopSheetState();
}

class _ArrowShopSheetState extends State<_ArrowShopSheet> {
  String? _toastMessage;
  Timer? _toastTimer;

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _showShortfallToast(int shortfall) {
    _toastTimer?.cancel();
    setState(() {
      _toastMessage = 'Need $shortfall more coin${shortfall == 1 ? '' : 's'}';
    });
    _toastTimer = Timer(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      setState(() => _toastMessage = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: widget.game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.palette;
        final maxSheetHeight = MediaQuery.of(context).size.height * 0.84;

        return Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          constraints: BoxConstraints(maxHeight: maxSheetHeight, maxWidth: 460),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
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
                // Handle bar
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.boardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),

                // Header: Title + Coins Balance
                Row(
                  children: [
                    Icon(
                      Icons.storefront_rounded,
                      size: 21,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Arrow Shop',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.35,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: palette.starGold.withValues(
                          alpha: palette.isDark ? 0.16 : 0.13,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: palette.starGold.withValues(alpha: 0.48),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🪙', style: TextStyle(fontSize: 13)),
                          const SizedBox(width: 5),
                          Text(
                            '${hud.totalCoins}',
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Optional brief toast when trying to buy without enough coins.
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: _toastMessage != null
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: palette.errorSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: palette.error.withValues(alpha: 0.38),
                              ),
                            ),
                            child: Text(
                              _toastMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: palette.error,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                const SizedBox(height: 14),

                // Responsive 2-column grid of all 6 ArrowSkin cards.
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: ArrowSkin.all.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.80,
                    ),
                    itemBuilder: (context, index) {
                      final skin = ArrowSkin.all[index];
                      final isUnlocked = skin.isFree ||
                          hud.unlockedArrowSkins.contains(skin.id);
                      final isEquipped = hud.equippedArrowSkinId == skin.id;

                      return _ArrowSkinCard(
                        skin: skin,
                        palette: palette,
                        totalCoins: hud.totalCoins,
                        isUnlocked: isUnlocked,
                        isEquipped: isEquipped,
                        onEquip: () {
                          HapticFeedback.selectionClick();
                          widget.game.equipArrowSkin(skin.id);
                        },
                        onPurchase: () async {
                          final ok =
                              await widget.game.purchaseArrowSkin(skin.id);
                          return ok;
                        },
                        onInsufficientFunds: () {
                          HapticFeedback.lightImpact();
                          final needed = math.max(
                            1,
                            skin.price - hud.totalCoins,
                          );
                          _showShortfallToast(needed);
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 8),
                Text(
                  'Applies to standard arrows · Key, Pivot & Twin badges stay distinct.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.inkSubtle,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArrowSkinCard extends StatefulWidget {
  final ArrowSkin skin;
  final ArrowPalette palette;
  final int totalCoins;
  final bool isUnlocked;
  final bool isEquipped;
  final VoidCallback onEquip;
  final Future<bool> Function() onPurchase;
  final VoidCallback onInsufficientFunds;

  const _ArrowSkinCard({
    required this.skin,
    required this.palette,
    required this.totalCoins,
    required this.isUnlocked,
    required this.isEquipped,
    required this.onEquip,
    required this.onPurchase,
    required this.onInsufficientFunds,
  });

  @override
  State<_ArrowSkinCard> createState() => _ArrowSkinCardState();
}

class _ArrowSkinCardState extends State<_ArrowSkinCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_isPurchasing || widget.isEquipped) return;
    if (widget.isUnlocked) {
      widget.onEquip();
      return;
    }
    if (widget.totalCoins < widget.skin.price) {
      _shakeController.forward(from: 0.0);
      widget.onInsufficientFunds();
      return;
    }
    setState(() => _isPurchasing = true);
    final ok = await widget.onPurchase();
    if (!mounted) return;
    setState(() => _isPurchasing = false);
    if (!ok) {
      _shakeController.forward(from: 0.0);
      widget.onInsufficientFunds();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final skin = widget.skin;
    final canAfford = widget.totalCoins >= skin.price;

    final borderColor = widget.isEquipped
        ? palette.accent
        : palette.boardBorder;
    final cardBg = widget.isEquipped
        ? palette.accentSoft.withValues(alpha: palette.isDark ? 0.18 : 0.14)
        : palette.surfaceElevated;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: widget.isEquipped ? 1.8 : 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live mini CustomPainter preview swatch matching active ArrowTheme.
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: palette.boardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.boardBorder.withValues(alpha: 0.75),
                ),
              ),
              child: CustomPaint(
                painter: _ArrowSkinPreviewPainter(
                  skin: skin,
                  palette: palette,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Skin name
          Text(
            skin.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            skin.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.inkSubtle,
              fontSize: 10.5,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),

          // Action badge / button
          AnimatedBuilder(
            animation: _shakeController,
            builder: (context, child) {
              final dx = math.sin(_shakeController.value * math.pi * 4) *
                  (1.0 - _shakeController.value) *
                  6.0;
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: _buildActionButton(palette, canAfford),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(ArrowPalette palette, bool canAfford) {
    if (widget.isEquipped) {
      return Container(
        height: 32,
        decoration: BoxDecoration(
          color: palette.accent.withValues(alpha: palette.isDark ? 0.22 : 0.16),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: palette.accent.withValues(alpha: 0.55),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_rounded, size: 15, color: palette.accent),
            const SizedBox(width: 4),
            Text(
              'Equipped',
              style: TextStyle(
                color: palette.accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (widget.isUnlocked) {
      return SizedBox(
        height: 32,
        child: OutlinedButton(
          onPressed: _handleTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.ink,
            side: BorderSide(color: palette.boardBorder),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Equip',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    return SizedBox(
      height: 32,
      child: Material(
        color: canAfford
            ? palette.starGold.withValues(alpha: palette.isDark ? 0.20 : 0.16)
            : palette.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: _handleTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: canAfford
                    ? palette.starGold.withValues(alpha: 0.62)
                    : palette.boardBorder,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🪙', style: TextStyle(fontSize: 11.5)),
                const SizedBox(width: 4),
                Text(
                  '${widget.skin.price}',
                  style: TextStyle(
                    color: canAfford ? palette.ink : palette.inkSubtle,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowSkinPreviewPainter extends CustomPainter {
  final ArrowSkin skin;
  final ArrowPalette palette;

  const _ArrowSkinPreviewPainter({
    required this.skin,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);

    // Subtle 3x3 grid dots to match the real board feel.
    final dotPaint = Paint()
      ..color = palette.gridDot.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final dx = size.width * 0.26;
    final dy = size.height * 0.28;
    for (var r = -1; r <= 1; r++) {
      for (var c = -1; c <= 1; c++) {
        canvas.drawCircle(
          Offset(center.dx + c * dx, center.dy + r * dy),
          1.4,
          dotPaint,
        );
      }
    }

    // Subtle exit trail preview line behind the arrow.
    final trailColor = skin.resolveTrailColor(palette);
    final isNeon = skin.shapeStyle == ArrowShapeStyle.neonBar;
    final trailPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = isNeon ? 7.0 : 4.2
      ..color = trailColor.withValues(alpha: isNeon ? 0.28 : 0.16);
    canvas.drawLine(
      Offset(center.dx - size.width * 0.34, center.dy),
      Offset(center.dx - size.width * 0.04, center.dy),
      trailPaint,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    final previewCell = math.min(size.width, size.height) * 0.92;
    drawStandardArrowVector(
      canvas: canvas,
      cellSize: previewCell,
      skin: skin,
      palette: palette,
      color: skin.resolvePrimaryColor(palette),
      isPreview: true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArrowSkinPreviewPainter oldDelegate) =>
      oldDelegate.skin != skin || oldDelegate.palette != palette;
}
