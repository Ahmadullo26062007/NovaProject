import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/gallery/gallery_screen.dart';
import '../../features/goals/goals_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/money/money_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/shell/nova_shell.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const home = '/home';
  static const money = '/money';
  static const planner = '/planner';
  static const goals = '/goals';
  static const gallery = '/gallery';

  /// Reachable without signing in.
  static const public = {splash, login, gallery};
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) => authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      if (kDebugMode) GoRoute(path: Routes.gallery, builder: (_, _) => const GalleryScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => NovaShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.money, builder: (_, _) => const MoneyScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.planner, builder: (_, _) => const PlannerScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.goals, builder: (_, _) => const GoalsScreen())],
          ),
        ],
      ),
    ],
  );
});

/// Pure redirect rule (unit-tested):
///  - auth unknown (first load or failed) → splash
///  - signed out → login (public pages allowed)
///  - signed in on splash/login → home
@visibleForTesting
String? authRedirect(AsyncValue<AuthState> auth, String location) {
  if (!auth.hasValue) return location == Routes.splash ? null : Routes.splash;

  final signedIn = auth.requireValue is Authenticated;
  if (!signedIn) return Routes.public.contains(location) && location != Routes.splash ? null : Routes.login;
  if (location == Routes.splash || location == Routes.login) return Routes.home;
  return null;
}
