import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/game/screens/game_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/how_to_play/screens/how_to_play_screen.dart';
import '../../features/new_game/screens/new_game_screen.dart';
import '../../features/result/game_result.dart';
import '../../features/result/screens/result_screen.dart';
import '../../features/review/screens/review_screen.dart';
import '../../features/rewards/screens/rewards_screen.dart';
import '../../features/settings/screens/privacy_policy_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../shared/widgets/not_found_screen.dart';
import '../constants/game_options.dart';
import 'routes.dart';

/// Fade + small upward slide used for every screen change.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

GoRoute _route(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(path: path, pageBuilder: (context, state) => _page(state, build(state)));

/// One router per app instance (tests get a fresh one each time).
final routerProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

GoRouter createAppRouter() => GoRouter(
  initialLocation: Routes.splash,
  errorPageBuilder: (context, state) => _page(state, const NotFoundScreen()),
  routes: [
    _route(Routes.splash, (_) => const SplashScreen()),
    _route(Routes.home, (_) => const HomeScreen()),
    _route(Routes.newGame, (state) {
      final mode = GameMode.values.asNameMap()[state.uri.queryParameters['mode']];
      return NewGameScreen(mode: mode ?? GameMode.computer);
    }),
    GoRoute(
      path: Routes.game,
      // A game needs its configuration; without one (e.g. browser refresh
      // during development) go back Home instead of showing a broken board.
      redirect: (context, state) => state.extra is GameConfig ? null : Routes.home,
      pageBuilder: (context, state) => _page(state, GameScreen(config: state.extra! as GameConfig)),
    ),
    _route(Routes.howToPlay, (_) => const HowToPlayScreen()),
    _route(Routes.tutorial, (_) => const HowToPlayScreen(firstLaunch: true)),
    _route(Routes.settings, (_) => const SettingsScreen()),
    _route(Routes.rewards, (_) => const RewardsScreen()),
    _route(Routes.privacyPolicy, (_) => const PrivacyPolicyScreen()),
    GoRoute(
      path: Routes.result,
      redirect: (context, state) => state.extra is GameResult ? null : Routes.home,
      pageBuilder: (context, state) => _page(state, ResultScreen(result: state.extra! as GameResult)),
    ),
    GoRoute(
      path: Routes.review,
      redirect: (context, state) => state.extra is GameResult ? null : Routes.home,
      pageBuilder: (context, state) => _page(state, ReviewScreen(result: state.extra! as GameResult)),
    ),
  ],
);
