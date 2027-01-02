import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/services/cloud_sync_service.dart';
import '../../theme/palette.dart';
import '../widgets/auth_gate_sheet.dart';

/// Opens the theme-aware Global Leaderboard modal showing Top 50 players
/// ordered by `highestLevel` or `bestScore`.
Future<void> showLeaderboardOverlay({
  required BuildContext context,
  required ArrowFlowGame game,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Leaderboard',
    barrierColor: Colors.black.withValues(alpha: 0.52),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) =>
        _LeaderboardModal(game: game),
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

class _LeaderboardModal extends StatefulWidget {
  final ArrowFlowGame game;

  const _LeaderboardModal({required this.game});

  @override
  State<_LeaderboardModal> createState() => _LeaderboardModalState();
}

class _LeaderboardModalState extends State<_LeaderboardModal> {
  LeaderboardSort _sort = LeaderboardSort.topLevels;
  LeaderboardResult? _result;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await widget.game.cloudSync.fetchLeaderboard(
      sort: _sort,
      storage: widget.game.storage,
    );
    if (!mounted) return;
    setState(() {
      _result = res;
      _loading = false;
    });
  }

  void _changeSort(LeaderboardSort next) {
    if (_sort == next) return;
    HapticFeedback.selectionClick();
    setState(() => _sort = next);
    _load();
  }

  Future<void> _promptSignIn() async {
    HapticFeedback.selectionClick();
    final signedIn = await showAuthGateSheet(
      context: context,
      game: widget.game,
    );
    if (signedIn && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: widget.game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.isOnHome ? ArrowPalette.obsidianFlow : hud.palette;
        final isSignedIn = hud.isCloudSignedIn;
        final res = _result;
        final ownEntry = res?.currentUserEntry;

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 400,
                  maxHeight: 620,
                ),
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
                            color: palette.accent.withValues(
                              alpha: palette.isDark ? 0.18 : 0.13,
                            ),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: palette.accent.withValues(alpha: 0.42),
                            ),
                          ),
                          child: Icon(
                            Icons.leaderboard_rounded,
                            size: 22,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Leaderboard',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                res?.fromCache == true
                                    ? 'Top 50 · Offline cached'
                                    : 'Global Top 50',
                                style: TextStyle(
                                  color: res?.fromCache == true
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
                          onPressed: _loading ? null : _load,
                          tooltip: 'Refresh',
                          style: IconButton.styleFrom(
                            backgroundColor: palette.surfaceElevated,
                            foregroundColor: palette.inkMuted,
                            minimumSize: const Size(36, 36),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                        ),
                        const SizedBox(width: 6),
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

                    // Segmented Toggle: Top Levels | Best Score
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: palette.surfaceElevated.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.boardBorder),
                      ),
                      child: Row(
                        children: LeaderboardSort.values.map((mode) {
                          final active = _sort == mode;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _changeSort(mode),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: active
                                      ? palette.surface
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: active
                                      ? Border.all(
                                          color: palette.accent.withValues(
                                            alpha: 0.45,
                                          ),
                                        )
                                      : null,
                                ),
                                child: Text(
                                  mode.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color:
                                        active ? palette.ink : palette.inkMuted,
                                    fontSize: 13,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    // Compact own-rank header when signed in
                    if (isSignedIn && ownEntry != null) ...[
                      const SizedBox(height: 12),
                      _OwnRankBanner(
                        palette: palette,
                        entry: ownEntry,
                        sort: _sort,
                      ),
                    ] else if (!isSignedIn) ...[
                      const SizedBox(height: 12),
                      _GuestSignInBanner(
                        palette: palette,
                        onSignIn: _promptSignIn,
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Body list / loading / empty state
                    Flexible(
                      child: _loading
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: palette.accent,
                                ),
                              ),
                            )
                          : (res == null || res.entries.isEmpty)
                              ? _EmptyState(
                                  palette: palette,
                                  isOffline: res?.isOfflineError ?? false,
                                  isSignedIn: isSignedIn,
                                  onSignIn: _promptSignIn,
                                  onRetry: _load,
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.only(bottom: 4),
                                  itemCount: res.entries.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    return _LeaderboardRow(
                                      palette: palette,
                                      entry: res.entries[index],
                                      sort: _sort,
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

class _OwnRankBanner extends StatelessWidget {
  final ArrowPalette palette;
  final LeaderboardEntry entry;
  final LeaderboardSort sort;

  const _OwnRankBanner({
    required this.palette,
    required this.entry,
    required this.sort,
  });

  @override
  Widget build(BuildContext context) {
    final metricLabel = sort == LeaderboardSort.topLevels
        ? 'Lvl ${entry.highestLevel}'
        : '${entry.bestScore} pts';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: palette.isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Text(
            '#${entry.rank}',
            style: TextStyle(
              color: palette.accent,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'You · ${entry.displayName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            metricLabel,
            style: TextStyle(
              color: palette.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestSignInBanner extends StatelessWidget {
  final ArrowPalette palette;
  final VoidCallback onSignIn;

  const _GuestSignInBanner({
    required this.palette,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.boardBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: palette.inkMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sign in with Google to appear on the Leaderboard',
              style: TextStyle(
                color: palette.inkMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onSignIn,
            style: FilledButton.styleFrom(
              backgroundColor: palette.accent,
              foregroundColor:
                  palette.isDark ? const Color(0xFF0A0D10) : Colors.white,
              minimumSize: const Size(64, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Sign In'),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final ArrowPalette palette;
  final LeaderboardEntry entry;
  final LeaderboardSort sort;

  const _LeaderboardRow({
    required this.palette,
    required this.entry,
    required this.sort,
  });

  @override
  Widget build(BuildContext context) {
    final rankColor = switch (entry.rank) {
      1 => const Color(0xFFFFC845),
      2 => const Color(0xFFC4CEDB),
      3 => const Color(0xFFD9935B),
      _ => palette.inkMuted,
    };
    final isTop3 = entry.rank <= 3;
    final metricText = sort == LeaderboardSort.topLevels
        ? 'Lvl ${entry.highestLevel}'
        : '${entry.bestScore}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isCurrentUser
            ? palette.accent.withValues(alpha: palette.isDark ? 0.14 : 0.10)
            : palette.surfaceElevated.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: entry.isCurrentUser
              ? palette.accent.withValues(alpha: 0.55)
              : (isTop3
                  ? rankColor.withValues(alpha: 0.42)
                  : palette.boardBorder.withValues(alpha: 0.85)),
          width: entry.isCurrentUser ? 1.4 : 1.0,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: isTop3
                ? Icon(
                    Icons.emoji_events_rounded,
                    size: 19,
                    color: rankColor,
                  )
                : Text(
                    '${entry.rank}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: rankColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          _PlayerAvatar(
            palette: palette,
            photoUrl: entry.photoUrl,
            name: entry.displayName,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.isCurrentUser
                  ? '${entry.displayName} (You)'
                  : entry.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.ink,
                fontSize: 13.5,
                fontWeight:
                    entry.isCurrentUser ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: palette.boardBorder.withValues(alpha: 0.9),
              ),
            ),
            child: Text(
              metricText,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerAvatar extends StatelessWidget {
  final ArrowPalette palette;
  final String? photoUrl;
  final String name;

  const _PlayerAvatar({
    required this.palette,
    this.photoUrl,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          photoUrl!,
          width: 30,
          height: 30,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(initial),
        ),
      );
    }
    return _fallback(initial);
  }

  Widget _fallback(String initial) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: palette.isDark ? 0.22 : 0.16),
        shape: BoxShape.circle,
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.35),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: palette.accent,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ArrowPalette palette;
  final bool isOffline;
  final bool isSignedIn;
  final VoidCallback onSignIn;
  final VoidCallback onRetry;

  const _EmptyState({
    required this.palette,
    required this.isOffline,
    required this.isSignedIn,
    required this.onSignIn,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOffline ? Icons.wifi_off_rounded : Icons.leaderboard_outlined,
            size: 38,
            color: palette.inkSubtle,
          ),
          const SizedBox(height: 12),
          Text(
            isOffline
                ? 'Leaderboard unavailable offline'
                : 'No rankings yet',
            style: TextStyle(
              color: palette.ink,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isOffline
                ? 'Reconnect to the internet to view global Top 50 rankings. Your offline progress is safe!'
                : (isSignedIn
                    ? 'Be the first on the board by clearing a level!'
                    : 'Sign in with Google to appear on the Leaderboard.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.inkMuted,
              fontSize: 12.5,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 16),
          if (!isSignedIn && !isOffline)
            FilledButton.icon(
              onPressed: onSignIn,
              icon: const Icon(Icons.login_rounded, size: 17),
              label: const Text('Sign in with Google'),
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor:
                    palette.isDark ? const Color(0xFF0A0D10) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Try Again'),
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.inkMuted,
                side: BorderSide(color: palette.boardBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
