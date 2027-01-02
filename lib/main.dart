import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/arrow_flow_game.dart';
import 'theme/palette.dart';
import 'ui/home_overlay.dart';
import 'ui/hud_overlay.dart';
import 'ui/lose_overlay.dart';
import 'ui/overlays/milestones_overlay.dart';
import 'ui/widgets/animated_theme_background.dart';
import 'ui/widgets/game_confirm_dialog.dart';
import 'ui/widgets/game_transition_loader.dart';
import 'ui/widgets/seasonal_flyby_layer.dart';
import 'ui/win_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait for consistent grid geometry.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(const ArrowFlowApp());
}

class ArrowFlowApp extends StatefulWidget {
  const ArrowFlowApp({super.key});

  @override
  State<ArrowFlowApp> createState() => _ArrowFlowAppState();
}

class _ArrowFlowAppState extends State<ArrowFlowApp>
    with WidgetsBindingObserver {
  late final ArrowFlowGame _game;
  bool _isBackDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = ArrowFlowGame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _game.saveActiveGameIfNeeded();
    } else if (state == AppLifecycleState.resumed) {
      _game.refreshNotificationPermissionStatus();
    }
  }

  Future<void> _handleBackPressed(BuildContext context, HudSnapshot hud) async {
    if (_isBackDialogOpen || _game.isUiTransitioning) return;

    if (hud.isOnHome) {
      _isBackDialogOpen = true;
      final shouldExit = await showExitGameDialog(
        context: context,
        palette: ArrowPalette.obsidianFlow,
        hud: hud,
      );
      _isBackDialogOpen = false;
      if (shouldExit) {
        _game.saveActiveGameIfNeeded();
        await SystemNavigator.pop();
      }
      return;
    }

    // If the level is already finished (Win/Lose overlay), head home directly.
    if (!hud.isPlaying) {
      _game.returnToHome();
      return;
    }

    _isBackDialogOpen = true;
    _game.setGuidePaused(true);
    final shouldLeave = await showLeaveLevelDialog(
      context: context,
      palette: hud.palette,
      hud: hud,
    );
    _isBackDialogOpen = false;
    if (!mounted) return;
    if (shouldLeave) {
      _game.saveActiveGameIfNeeded();
      _game.returnToHome();
    } else if (_game.pendingMechanicTipNotifier.value == null) {
      _game.setGuidePaused(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: _game.hudNotifier,
      builder: (context, hud, _) {
        final palette = hud.isOnHome ? ArrowPalette.obsidianFlow : hud.palette;
        final iconBrightness = palette.isDark
            ? Brightness.light
            : Brightness.dark;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: iconBrightness,
            statusBarBrightness: palette.isDark
                ? Brightness.dark
                : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: iconBrightness,
          ),
          child: MaterialApp(
            title: 'ArrowFlow',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              scaffoldBackgroundColor: palette.background,
              colorScheme: ColorScheme.fromSeed(
                seedColor: palette.accent,
                brightness: palette.isDark ? Brightness.dark : Brightness.light,
                surface: palette.surface,
              ),
            ),
            home: Builder(
              builder: (navContext) => PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (didPop) return;
                  _handleBackPressed(navContext, hud);
                },
                child: Scaffold(
                  backgroundColor: palette.background,
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: AnimatedThemeBackground(
                          theme: hud.palette.theme,
                        ),
                      ),
                      GameWidget<ArrowFlowGame>(
                        game: _game,
                        overlayBuilderMap: {
                          ArrowFlowGame.overlayHome: (context, game) =>
                              HomeOverlay(game: game),
                          ArrowFlowGame.overlayHud: (context, game) =>
                              HudOverlay(game: game),
                          ArrowFlowGame.overlayWin: (context, game) =>
                              WinOverlay(game: game),
                          ArrowFlowGame.overlayLose: (context, game) =>
                              LoseOverlay(game: game),
                        },
                      ),
                      SeasonalFlybyLayer(
                        palette: palette,
                        enabled: hud.showSeasonalEffects,
                        triggerListenable: _game.seasonalFlybyTriggerNotifier,
                        onBonusTap: _game.awardSeasonalBonusCoins,
                      ),
                      MilestoneToastBanner(
                        toastNotifier: _game.milestoneToastNotifier,
                        palette: palette,
                        onDismiss: _game.dismissMilestoneToast,
                      ),
                      GameTransitionLoader(
                        stateListenable: _game.transitionLoaderNotifier,
                        palette: palette,
                      ),
                    ],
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
