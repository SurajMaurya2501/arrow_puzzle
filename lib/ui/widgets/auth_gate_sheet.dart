import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/arrow_flow_game.dart';
import '../../game/services/cloud_sync_service.dart';
import '../../theme/palette.dart';

/// Opens the theme-aware Welcome / Cloud Save sign-in sheet.
///
/// Offers two clear choices:
/// 1. `Continue with Google` — signs in via Firebase Auth + Google Sign-In and
///    merges progress with Firestore.
/// 2. `Play Without Login (Guest)` — displays a concise warning confirmation
///    before saving `hasChosenGuestMode = true`.
///
/// Returns `true` if the user signed in or explicitly confirmed Guest Mode.
Future<bool> showAuthGateSheet({
  required BuildContext context,
  required ArrowFlowGame game,
  bool isFirstLaunchPrompt = false,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    isDismissible: !isFirstLaunchPrompt,
    enableDrag: !isFirstLaunchPrompt,
    builder: (ctx) => _AuthGateSheet(
      game: game,
      isFirstLaunchPrompt: isFirstLaunchPrompt,
    ),
  );
  return result ?? false;
}

class _AuthGateSheet extends StatefulWidget {
  final ArrowFlowGame game;
  final bool isFirstLaunchPrompt;

  const _AuthGateSheet({
    required this.game,
    required this.isFirstLaunchPrompt,
  });

  @override
  State<_AuthGateSheet> createState() => _AuthGateSheetState();
}

class _AuthGateSheetState extends State<_AuthGateSheet> {
  String? _inlineError;
  bool _signingIn = false;

  Future<void> _handleGoogleSignIn() async {
    if (_signingIn) return;
    HapticFeedback.lightImpact();
    setState(() {
      _signingIn = true;
      _inlineError = null;
    });

    final outcome = await widget.game.signInWithGoogle();
    if (!mounted) return;

    setState(() => _signingIn = false);

    switch (outcome) {
      case SignInOutcome.success:
        Navigator.of(context).pop(true);
      case SignInOutcome.canceled:
        break;
      case SignInOutcome.unavailable:
      case SignInOutcome.failed:
        setState(() {
          _inlineError =
              widget.game.cloudSync.state.lastError ??
              'Could not sign in right now. You can play as Guest anytime.';
        });
    }
  }

  Future<void> _handleGuestPressed() async {
    if (_signingIn) return;
    HapticFeedback.selectionClick();
    final hud = widget.game.hudNotifier.value;
    final palette = hud.isOnHome ? ArrowPalette.obsidianFlow : hud.palette;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.56),
      builder: (ctx) => _GuestWarningDialog(palette: palette),
    );

    if (confirmed == true && mounted) {
      await widget.game.chooseGuestMode();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: widget.game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.isOnHome ? ArrowPalette.obsidianFlow : hud.palette;

        return PopScope(
          canPop: !widget.isFirstLaunchPrompt,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: palette.boardBorder, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 30,
                  offset: const Offset(0, -6),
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
                  const SizedBox(height: 18),

                  // Cloud badge icon
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(
                        alpha: palette.isDark ? 0.16 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.42),
                        width: 1.4,
                      ),
                    ),
                    child: Icon(
                      Icons.cloud_done_rounded,
                      size: 28,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Save Your Flow',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Back up your levels, coins, streaks, and unlocked arrow skins across devices — and join the Global Leaderboard.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.inkMuted,
                      fontSize: 13.5,
                      height: 1.38,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Perks row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _PerkChip(
                        palette: palette,
                        icon: Icons.sync_rounded,
                        label: 'Cloud Save',
                      ),
                      const SizedBox(width: 8),
                      _PerkChip(
                        palette: palette,
                        icon: Icons.leaderboard_rounded,
                        label: 'Leaderboard',
                      ),
                      const SizedBox(width: 8),
                      _PerkChip(
                        palette: palette,
                        icon: Icons.wifi_off_rounded,
                        label: 'Offline Ready',
                      ),
                    ],
                  ),

                  if (_inlineError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: palette.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: palette.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: palette.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _inlineError!,
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Primary: Continue with Google
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: _signingIn ? null : _handleGoogleSignIn,
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.ink,
                        foregroundColor: palette.background,
                        disabledBackgroundColor:
                            palette.ink.withValues(alpha: 0.6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: palette.accent.withValues(alpha: 0.55),
                            width: 1.2,
                          ),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                      child: _signingIn
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: palette.background,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.login_rounded, size: 19),
                                SizedBox(width: 10),
                                Text('Continue with Google'),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Secondary: Play Without Login (Guest)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _signingIn ? null : _handleGuestPressed,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.inkMuted,
                        side: BorderSide(
                          color: palette.boardBorder,
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Play Without Login (Guest)'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PerkChip extends StatelessWidget {
  final ArrowPalette palette;
  final IconData icon;
  final String label;

  const _PerkChip({
    required this.palette,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: palette.boardBorder.withValues(alpha: 0.85),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: palette.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: palette.inkMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestWarningDialog extends StatelessWidget {
  final ArrowPalette palette;

  const _GuestWarningDialog({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.boardBorder, width: 1.4),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: palette.starGold.withValues(
                  alpha: palette.isDark ? 0.16 : 0.12,
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: palette.starGold.withValues(alpha: 0.45),
                ),
              ),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 26,
                color: palette.starGold,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Continue as Guest?',
              style: TextStyle(
                color: palette.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Guest progress is stored only on this device. Uninstalling or switching phones will erase your levels and coins.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.inkMuted,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop(false);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.inkMuted,
                      side: BorderSide(color: palette.boardBorder),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).pop(true);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.isDark
                          ? const Color(0xFF0A0D10)
                          : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Continue as Guest',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
