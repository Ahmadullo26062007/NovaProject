import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_banner.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import '../../core/sync/sync_engine.dart';
import '../home/dashboard_controller.dart';
import 'data/habit_models.dart';
import 'data/habits_repository.dart';
import 'presentation/habit_form.dart';
import 'presentation/habit_widgets.dart';

/// Habits with today's check-in (Plus/Pro). Taps update at once and roll back on failure.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  bool _archived = false;

  /// Optimistic copies while a check-in is on its way.
  final Map<String, Habit> _pending = {};

  Future<void> _check(Habit habit) async {
    final day = habit.today?.date;
    if (day == null) return;
    final next = nextHabitCount(habit);
    setState(() => _pending[habit.id] = habit.withTodayCount(next));
    try {
      final saved = await ref.read(habitsRepositoryProvider).setCount(habit.id, day, next);
      if (!mounted) return;
      setState(() => _pending[habit.id] = saved);
      ref
        ..invalidate(habitsProvider)
        ..invalidate(dashboardProvider);
    } on SavedOffline {
      // Queued: the optimistic copy is what the user will see after sync too.
      if (mounted) showSnack(context, context.l10n.savedOffline);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pending.remove(habit.id));
      showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(habitsProvider(_archived));
    final allows = async.value?.planAllows ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Text(_archived ? l10n.habitsArchived : l10n.habitsTitle),
        actions: [
          IconButton(
            tooltip: l10n.habitsArchived,
            isSelected: _archived,
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(Icons.inventory_2_rounded),
            onPressed: () => setState(() {
              _archived = !_archived;
              _pending.clear();
            }),
          ),
        ],
      ),
      floatingActionButton: !_archived && allows
          ? FloatingActionButton.extended(
              heroTag: 'habits-add',
              onPressed: () => showHabitForm(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.habitNew),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          _pending.clear();
          ref.invalidate(habitsProvider(_archived));
          await ref.read(habitsProvider(_archived).future);
        },
        child: switch (async) {
          AsyncData(:final value) => _list(value),
          AsyncError(:final error) => ListView(
            children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(habitsProvider(_archived)))],
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _list(HabitList data) {
    final l10n = context.l10n;
    final items = [for (final h in data.items) _pending[h.id] ?? h];
    return ListView(
      padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, 96),
      children: [
        if (data.offline) ...[NovaBanner(text: l10n.habitsOfflineCopy, tone: NovaBannerTone.info), const SizedBox(height: NovaSpace.l)],
        if (!data.planAllows) ...[
          NovaBanner(
            text: l10n.habitsUpgrade,
            tone: NovaBannerTone.info,
            actionLabel: l10n.planSeePlans,
            onAction: () => context.push(Routes.plans),
          ),
          const SizedBox(height: NovaSpace.l),
        ],
        if (items.isEmpty)
          NovaEmptyState(icon: Icons.local_fire_department_outlined, title: l10n.habitsEmptyTitle, message: l10n.habitsEmptyBody)
        else
          for (final h in items) ...[
            HabitTile(habit: h, onCheck: data.planAllows && !_archived && h.today != null ? () => _check(h) : null),
            const SizedBox(height: NovaSpace.m),
          ],
      ],
    );
  }
}

class HabitTile extends StatelessWidget {
  const HabitTile({super.key, required this.habit, this.onCheck});

  final Habit habit;
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final planned = habit.today?.scheduled ?? true;
    return NovaCard(
      onTap: () => context.push(Routes.habit(habit.id)),
      padding: const EdgeInsets.all(NovaSpace.m),
      child: Row(
        children: [
          HabitAvatar(habit: habit),
          const SizedBox(width: NovaSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded, size: 16, color: habit.currentStreak > 0 ? c.warning : c.textSecondary),
                    const SizedBox(width: 2),
                    Text(l10n.habitStreakDays(habit.currentStreak), style: text.bodySmall),
                    if (habit.targetPerDay > 1) ...[
                      Text(' · ', style: text.bodySmall),
                      Text(l10n.habitProgress(habit.todayCount, habit.targetPerDay), style: text.bodySmall),
                    ],
                    if (!planned && !habit.doneToday) ...[
                      Text(' · ', style: text.bodySmall),
                      Flexible(
                        child: Text(
                          l10n.habitNotToday,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall!.copyWith(color: c.textSecondary),
                        ),
                      ),
                    ],
                  ],
                ),
                if (habit.days.isNotEmpty) ...[const SizedBox(height: NovaSpace.s), HabitWeekDots(habit: habit)],
              ],
            ),
          ),
          const SizedBox(width: NovaSpace.s),
          HabitCheckButton(habit: habit, onTap: onCheck),
        ],
      ),
    );
  }
}
