import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/services/milestone_service.dart';
import '../../theme/palette.dart';

/// Opens the offline Milestones & Badges modal matching the active [ArrowPalette].
Future<void> showMilestonesOverlay({
  required BuildContext context,
  required ArrowFlowGame game,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Milestones',
    barrierColor: Colors.black.withValues(alpha: 0.50),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return _MilestonesModal(game: game);
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _MilestonesModal extends StatefulWidget {
  final ArrowFlowGame game;

  const _MilestonesModal({required this.game});

  @override
  State<_MilestonesModal> createState() => _MilestonesModalState();
}

class _MilestonesModalState extends State<_MilestonesModal> {
  final Set<String> _claimingIds = {};

  Future<void> _handleClaim(String id) async {
    if (_claimingIds.contains(id)) return;
    setState(() => _claimingIds.add(id));
    try {
      await widget.game.claimMilestone(id);
    } finally {
      if (mounted) {
        setState(() => _claimingIds.remove(id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: widget.game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.isOnHome ? ArrowPalette.obsidianFlow : hud.palette;
        final milestones = hud.milestones;
        final unlockedCount = milestones.where((m) => m.isUnlocked).length;
        final claimableCount = milestones.where((m) => m.isClaimable).length;

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380, maxHeight: 590),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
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
                    // Header
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.starGold.withValues(
                              alpha: palette.isDark ? 0.18 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: palette.starGold.withValues(alpha: 0.42),
                            ),
                          ),
                          child: Icon(
                            Icons.workspace_premium_rounded,
                            size: 22,
                            color: palette.starGold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Milestones',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                claimableCount > 0
                                    ? '$unlockedCount / ${milestones.length} unlocked · $claimableCount to claim'
                                    : '$unlockedCount / ${milestones.length} unlocked',
                                style: TextStyle(
                                  color: claimableCount > 0
                                      ? palette.starGold
                                      : palette.inkMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).pop();
                          },
                          tooltip: 'Close',
                          style: IconButton.styleFrom(
                            backgroundColor: palette.surfaceElevated,
                            foregroundColor: palette.inkMuted,
                            minimumSize: const Size(36, 36),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: 4),
                        itemCount: milestones.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final m = milestones[index];
                          return _MilestoneCard(
                            milestone: m,
                            palette: palette,
                            claiming: _claimingIds.contains(m.id),
                            onClaim: () => _handleClaim(m.id),
                          );
                        },
                      ),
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

class _MilestoneCard extends StatelessWidget {
  final Milestone milestone;
  final ArrowPalette palette;
  final bool claiming;
  final VoidCallback onClaim;

  const _MilestoneCard({
    required this.milestone,
    required this.palette,
    required this.claiming,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final isClaimable = milestone.isClaimable;
    final isClaimed = milestone.isClaimed;
    final borderColor = isClaimable
        ? palette.starGold.withValues(alpha: 0.72)
        : palette.boardBorder;
    final bgColor = isClaimable
        ? palette.starGold.withValues(alpha: palette.isDark ? 0.10 : 0.08)
        : palette.surfaceElevated.withValues(alpha: isClaimed ? 0.55 : 0.90);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: isClaimable ? 1.4 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Progress badge icon
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isClaimed
                  ? palette.success.withValues(alpha: 0.14)
                  : (isClaimable
                      ? palette.starGold.withValues(alpha: 0.20)
                      : palette.surface),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isClaimed
                    ? palette.success.withValues(alpha: 0.35)
                    : (isClaimable
                        ? palette.starGold.withValues(alpha: 0.50)
                        : palette.boardBorder),
              ),
            ),
            child: Icon(
              isClaimed
                  ? Icons.check_rounded
                  : (isClaimable
                      ? Icons.emoji_events_rounded
                      : Icons.military_tech_outlined),
              size: 20,
              color: isClaimed
                  ? palette.success
                  : (isClaimable ? palette.starGold : palette.inkSubtle),
            ),
          ),
          const SizedBox(width: 12),
          // Title, description, thin progress bar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        milestone.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isClaimed ? palette.inkMuted : palette.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.starGold.withValues(
                          alpha: palette.isDark ? 0.14 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: palette.starGold.withValues(alpha: 0.32),
                        ),
                      ),
                      child: Text(
                        '🪙 ${milestone.coinReward}',
                        style: TextStyle(
                          color: isClaimed ? palette.inkMuted : palette.ink,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  milestone.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.inkMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: milestone.normalizedProgress,
                          minHeight: 5,
                          backgroundColor: palette.boardBorder.withValues(
                            alpha: 0.65,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isClaimed
                                ? palette.success
                                : (isClaimable
                                    ? palette.starGold
                                    : palette.accent),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${milestone.displayProgress} / ${milestone.target}',
                      style: TextStyle(
                        color: palette.inkSubtle,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isClaimable) ...[
            const SizedBox(width: 10),
            FilledButton(
              onPressed: claiming ? null : onClaim,
              style: FilledButton.styleFrom(
                backgroundColor: palette.starGold,
                foregroundColor: const Color(0xFF1A1407),
                minimumSize: const Size(64, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Claim'),
            ),
          ] else if (isClaimed) ...[
            const SizedBox(width: 10),
            Text(
              'Claimed',
              style: TextStyle(
                color: palette.success,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Non-blocking top-edge toast banner displayed when a player unlocks a new
/// milestone badge mid-session.
class MilestoneToastBanner extends StatelessWidget {
  final ValueNotifier<Milestone?> toastNotifier;
  final ArrowPalette palette;
  final VoidCallback onDismiss;

  const MilestoneToastBanner({
    super.key,
    required this.toastNotifier,
    required this.palette,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Milestone?>(
      valueListenable: toastNotifier,
      builder: (context, milestone, _) {
        final visible = milestone != null;
        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: IgnorePointer(
              ignoring: !visible,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                offset: visible ? Offset.zero : const Offset(0, -1.4),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 240),
                  opacity: visible ? 1.0 : 0.0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: Center(
                      child: GestureDetector(
                        onTap: onDismiss,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 380),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surface.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: palette.starGold.withValues(alpha: 0.65),
                              width: 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: palette.shadow,
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.workspace_premium_rounded,
                                size: 18,
                                color: palette.starGold,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  milestone != null
                                      ? 'Badge unlocked: ${milestone.title} — tap Trophy to claim'
                                      : '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.ink,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
