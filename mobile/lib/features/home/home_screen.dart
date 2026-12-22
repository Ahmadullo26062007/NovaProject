import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sync/sync_engine.dart';
import '../account/profile_screen.dart';
import '../auth/presentation/auth_controller.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_states.dart';
import '../sync/sync_indicator.dart';
import '../habits/data/habits_repository.dart';
import '../habits/presentation/habit_widgets.dart';
import '../notifications/presentation/notification_bell.dart';
import '../settings/settings_sheet.dart';
import 'dashboard_controller.dart';
import 'data/dashboard.dart';
import 'widgets/customize_sheet.dart';
import 'widgets/dashboard_cards.dart';

/// Dashboard: blocks in the user's order, only the visible ones (GET /dashboard).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting(AppLocalizations l10n, Dashboard d) => switch (d.partOfDay) {
    'morning' => l10n.greetingMorning(d.name),
    'afternoon' => l10n.greetingAfternoon(d.name),
    _ => l10n.greetingEvening(d.name),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(dashboardProvider);
    final text = Theme.of(context).textTheme;
    final data = state.value;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(dashboardProvider.notifier).refresh().catchError((Object e) {
            if (context.mounted) _snack(context, NovaErrorState.messageFor(context, e));
          }),
          child: ListView(
            padding: const EdgeInsets.all(NovaSpace.screen),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(data == null ? '' : _greeting(l10n, data), style: text.headlineMedium, maxLines: 2),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.aiAssistant,
                    icon: ShaderMask(
                      shaderCallback: NovaBrand.aurora.createShader,
                      child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
                    ),
                    onPressed: () => context.push(Routes.assistant),
                  ),
                  const SyncIndicator(),
                  const NotificationBell(),
                  if (data != null)
                    IconButton(
                      tooltip: l10n.customizeDashboard,
                      icon: const Icon(Icons.dashboard_customize_outlined),
                      onPressed: () => showCustomizeSheet(context, data.widgets),
                    ),
                  IconButton(
                    tooltip: l10n.settingsTitle,
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => showSettingsSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: NovaSpace.xl),
              if (switch (ref.watch(authControllerProvider).value) {
                    Authenticated(:final user) => user.pendingDeletion ? user : null,
                    _ => null,
                  }
                  case final user?) ...[
                DeletionBanner(user: user),
                const SizedBox(height: NovaSpace.l),
              ],
              ...switch (state) {
                AsyncValue(value: final Dashboard d) => _blocks(context, ref, d),
                AsyncError(:final error) => [NovaErrorState(error: error, onRetry: () => ref.invalidate(dashboardProvider))],
                _ => const [_DashboardSkeleton()],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _blocks(BuildContext context, WidgetRef ref, Dashboard d) {
    final ordered = [...d.widgets.where((w) => w.visible)]..sort((a, b) => a.order.compareTo(b.order));
    final blocks = <Widget>[];

    for (final w in ordered) {
      final Widget? block = switch (w.key) {
        'balance' => d.balance == null ? null : BalanceCard(d.balance!),
        'month_summary' => d.month == null ? null : MonthSummaryCard(d.month!),
        'today_tasks' =>
          d.tasks == null
              ? null
              : TodayTasksCard(
                  d.tasks!,
                  onToggle: (task) => ref.read(dashboardProvider.notifier).toggleTask(task).catchError((Object _) {
                    if (context.mounted) _snack(context, context.l10n.taskUpdateFailed);
                  }),
                ),
        'upcoming_payments' => d.payments == null ? null : PaymentsCard(d.payments!, today: d.date),
        'goals' => d.goals == null ? null : GoalsCard(d.goals!),
        'habits' =>
          d.habits == null
              ? null
              : HabitsCard(
                  d.habits!,
                  onCheck: (h) async {
                    final day = h.today?.date;
                    if (day == null) return;
                    try {
                      await ref.read(habitsRepositoryProvider).setCount(h.id, day, nextHabitCount(h));
                      ref.invalidate(dashboardProvider);
                    } on SavedOffline {
                      if (context.mounted) _snack(context, context.l10n.savedOffline);
                    } catch (e) {
                      if (context.mounted) _snack(context, NovaErrorState.messageFor(context, e));
                    }
                  },
                ),
        // Insights take no space when there is nothing to say.
        'insights' => (d.insights?.isEmpty ?? true) ? null : InsightsCard(d.insights!),
        _ => null,
      };
      if (block != null) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: NovaSpace.l),
            child: block,
          ),
        );
      }
    }

    if (blocks.isEmpty) {
      return [
        NovaEmptyState(
          icon: Icons.dashboard_customize_outlined,
          title: context.l10n.customizeDashboard,
          message: context.l10n.nothingToShow,
          actionLabel: context.l10n.customizeDashboard,
          onAction: () => showCustomizeSheet(context, d.widgets),
        ),
      ];
    }
    return blocks;
  }

  static void _snack(BuildContext context, String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        NovaSkeleton(height: 140, radius: NovaRadius.lg),
        SizedBox(height: NovaSpace.l),
        NovaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NovaSkeleton(width: 120),
              SizedBox(height: NovaSpace.m),
              NovaSkeleton(height: 28),
              SizedBox(height: NovaSpace.m),
              NovaSkeleton(width: 200),
            ],
          ),
        ),
        SizedBox(height: NovaSpace.l),
        NovaCard(
          child: Column(
            children: [
              NovaSkeleton(height: 20),
              SizedBox(height: NovaSpace.s),
              NovaSkeleton(height: 20),
              SizedBox(height: NovaSpace.s),
              NovaSkeleton(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}
