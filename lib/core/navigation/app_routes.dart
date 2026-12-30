import 'package:material_ui/material_ui.dart';

import '../../data/app_settings.dart';
import '../../features/game/game_screen.dart';
import '../../features/landing/landing_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/ready/ready_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../theme/app_theme.dart';

/// Named routes for the full-screen states.
abstract final class AppRoutes {
  static const String landing = '/';
  static const String settings = '/settings';
  static const String profile = '/profile';
  static const String ready = '/ready';
  static const String game = '/game';

  static Route<dynamic> onGenerateRoute(RouteSettings routeSettings) {
    final Widget page;
    switch (routeSettings.name) {
      case AppRoutes.settings:
        page = const SettingsScreen();
      case AppRoutes.profile:
        page = const ProfileScreen();
      case AppRoutes.ready:
        page = const ReadyScreen();
      case AppRoutes.game:
        final args = routeSettings.arguments;
        if (args is GameRouteArgs) {
          page = GameScreen(
            difficulty: args.difficulty,
            mode: args.mode,
            initialBestScore: args.bestScore,
            onBestScore: args.onBestScore,
            onRoundFinished: args.onRoundFinished,
            showTutorial: args.showTutorial,
          );
        } else {
          page = const LandingScreen();
        }
      case AppRoutes.landing:
      default:
        page = const LandingScreen();
    }

    return PageRouteBuilder<void>(
      settings: routeSettings,
      transitionDuration: AppMotion.surfaceEnter,
      reverseTransitionDuration: AppMotion.surfaceExit,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.enterCurve,
          reverseCurve: AppMotion.exitCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

/// Arguments handed to the playing-zone route.
class GameRouteArgs {
  const GameRouteArgs({
    required this.difficulty,
    required this.bestScore,
    required this.onBestScore,
    this.mode = GameMode.classic,
    this.onRoundFinished,
    this.showTutorial = false,
  });

  final Difficulty difficulty;
  final int bestScore;
  final ValueChanged<int> onBestScore;
  final GameMode mode;
  final ValueChanged<GameRoundSummary>? onRoundFinished;
  final bool showTutorial;
}
