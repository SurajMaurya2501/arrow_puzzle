import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/arrow_flow_game.dart';
import 'theme/palette.dart';
import 'ui/home_overlay.dart';
import 'ui/hud_overlay.dart';
import 'ui/lose_overlay.dart';
import 'ui/widgets/animated_theme_background.dart';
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
            home: Scaffold(
              backgroundColor: palette.background,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: AnimatedThemeBackground(theme: hud.palette.theme),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
