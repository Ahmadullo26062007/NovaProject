import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/assistant_screen.dart';
import '../../features/assistant/conversations_screen.dart';
import '../../features/auth/data/otp_ticket.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/verify_screen.dart';
import '../../features/gallery/gallery_screen.dart';
import '../../features/goals/goal_detail_screen.dart';
import '../../features/goals/goals_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/money/money_screen.dart';
import '../../features/habits/habit_detail_screen.dart';
import '../../features/account/plans_screen.dart';
import '../../features/account/profile_screen.dart';
import '../../features/account/sessions_screen.dart';
import '../../features/habits/habits_screen.dart';
import '../../features/money/recurring_screen.dart';
import '../../features/memory/memory_screen.dart';
import '../../features/memory/note_editor_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/sync/sync_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/shell/nova_shell.dart';
import '../providers.dart';
import 'routes.dart';

export 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  // Code screens need their arguments; after a web refresh they are gone → back to login.
  String? needsArgs(BuildContext _, GoRouterState state) => state.extra is VerifyArgs ? null : Routes.login;

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.matchedLocation, onboarded: ref.read(preferencesProvider).onboarded),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: Routes.login,
        builder: (_, s) => LoginScreen(notice: s.extra is String ? s.extra! as String : null),
      ),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: Routes.verify,
        redirect: needsArgs,
        builder: (_, s) => VerifyScreen(args: s.extra! as VerifyArgs),
      ),
      GoRoute(path: Routes.forgot, builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(
        path: Routes.reset,
        redirect: needsArgs,
        builder: (_, s) => ResetPasswordScreen(args: s.extra! as VerifyArgs),
      ),
      // AI chat sits above the shell (full screen, reachable from every tab).
      GoRoute(
        path: Routes.assistant,
        builder: (_, _) => const AssistantScreen(),
        routes: [
          GoRoute(path: 'history', builder: (_, _) => const ConversationsScreen()),
          GoRoute(
            path: 'c/:id',
            builder: (_, s) => AssistantScreen(key: ValueKey(s.pathParameters['id']), conversationId: s.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: Routes.sync, builder: (_, _) => const SyncScreen()),
      GoRoute(
        path: Routes.habits,
        builder: (_, _) => const HabitsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => HabitDetailScreen(id: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: Routes.memory,
        builder: (_, _) => const MemoryScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const NoteEditorScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) => NoteEditorScreen(id: s.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => const ProfileScreen(),
        routes: [GoRoute(path: 'sessions', builder: (_, _) => const SessionsScreen())],
      ),
      GoRoute(path: Routes.plans, builder: (_, _) => const PlansScreen()),
      GoRoute(path: Routes.recurring, builder: (_, _) => const RecurringScreen()),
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
            routes: [
              GoRoute(
                path: Routes.goals,
                builder: (_, _) => const GoalsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, s) => GoalDetailScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Pure redirect rule (unit-tested):
///  - session unknown (first load or failed) → splash
///  - signed out → public pages allowed; otherwise onboarding (first run) or login
///  - signed in on splash/auth pages → home
@visibleForTesting
String? authRedirect(AsyncValue<AuthState> auth, String location, {bool onboarded = true}) {
  if (!auth.hasValue) return location == Routes.splash ? null : Routes.splash;

  final signedIn = auth.requireValue is Authenticated;
  if (signedIn) return Routes.authOnly.contains(location) ? Routes.home : null;

  if (Routes.public.contains(location)) return null;
  return onboarded ? Routes.login : Routes.onboarding;
}
