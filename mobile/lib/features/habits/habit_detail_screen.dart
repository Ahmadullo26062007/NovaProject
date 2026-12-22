import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sync/sync_engine.dart';

import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/theme/nova_typography.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import '../home/dashboard_controller.dart';
import 'data/habit_models.dart';
import 'data/habits_repository.dart';
import 'presentation/habit_form.dart';
import 'presentation/habit_widgets.dart';

class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({super.key, required this.id});

  final String id;

  void _refreshAll(WidgetRef ref) => ref
    ..invalidate(habitsProvider)
    ..invalidate(habitProvider(id))
    ..invalidate(dashboardProvider);

  Future<void> _archive(BuildContext context, WidgetRef ref, Habit habit) async {
    try {
      await ref.read(habitsRepositoryProvider).setArchived(habit.id, archived: !habit.isArchived);
      _refreshAll(ref);
    } catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Habit habit) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(context, title: l10n.confirmDeleteTitle, message: l10n.habitDeleteConfirm);
    if (!ok || !context.mounted) return;
    try {
      await ref.read(habitsRepositoryProvider).delete(habit.id);
      ref
        ..invalidate(habitsProvider)
        ..invalidate(dashboardProvider);
      if (context.mounted) {
        Navigator.of(context).pop();
        showSnack(context, l10n.deleted);
      }
    } catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _check(BuildContext context, WidgetRef ref, Habit habit) async {
    final day = habit.today?.date;
    if (day == null) return;
    try {
      await ref.read(habitsRepositoryProvider).setCount(habit.id, day, nextHabitCount(habit));
      _refreshAll(ref);
    } on SavedOffline {
      _refreshAll(ref);
      if (context.mounted) showSnack(context, context.l10n.savedOffline);
    } catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(habitProvider(id));
    final habit = async.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(habit?.name ?? l10n.habitsTitle),
        actions: [
          if (habit != null) ...[
            IconButton(
              tooltip: l10n.habitEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showHabitForm(context, existing: habit),
            ),
            PopupMenuButton<String>(
              onSelected: (v) => v == 'archive' ? _archive(context, ref, habit) : _delete(context, ref, habit),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'archive', child: Text(habit.isArchived ? l10n.habitUnarchive : l10n.habitArchive)),
                PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
              ],
            ),
          ],
        ],
      ),
      body: switch (async) {
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.all(NovaSpace.screen),
          children: [
            NovaCard(
              child: Row(
                children: [
                  HabitAvatar(habit: value, size: 48),
                  const SizedBox(width: NovaSpace.m),
                  Expanded(
                    child: Text(
                      value.targetPerDay > 1 ? l10n.habitProgress(value.todayCount, value.targetPerDay) : value.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  HabitCheckButton(habit: value, size: 52, onTap: value.isArchived ? null : () => _check(context, ref, value)),
                ],
              ),
            ),
            const SizedBox(height: NovaSpace.m),
            Row(
              children: [
                Expanded(
                  child: _Stat(label: l10n.habitCurrentStreak, value: l10n.habitStreakDays(value.currentStreak)),
                ),
                const SizedBox(width: NovaSpace.s),
                Expanded(
                  child: _Stat(label: l10n.habitLongestStreak, value: l10n.habitStreakDays(value.longestStreak)),
                ),
                const SizedBox(width: NovaSpace.s),
                Expanded(
                  child: _Stat(label: l10n.habitCompletion, value: value.completionRate == null ? '—' : '${value.completionRate}%'),
                ),
              ],
            ),
            const SizedBox(height: NovaSpace.l),
            Text(l10n.habitHistory, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: NovaSpace.s),
            HabitHistoryGrid(habit: value),
          ],
        ),
        AsyncError(:final error) => NovaErrorState(error: error, onRetry: () => ref.invalidate(habitProvider(id))),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return NovaCard(
      padding: const EdgeInsets.all(NovaSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall!.copyWith(color: context.nova.textSecondary),
          ),
          const SizedBox(height: NovaSpace.xs),
          Text(value, style: NovaTypography.amount(text.titleMedium!)),
        ],
      ),
    );
  }
}

/// The last weeks as rows of seven, oldest first.
class HabitHistoryGrid extends ConsumerWidget {
  const HabitHistoryGrid({super.key, required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final color = habitColor(habit.color);
    final c = context.nova;
    final days = habit.days;
    return Column(
      children: [
        for (var row = 0; row * 7 < days.length; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: NovaSpace.xs),
            child: Row(
              children: [
                for (final d in days.skip(row * 7).take(7))
                  Expanded(
                    child: Tooltip(
                      message: '${DateFormat.MMMd(locale).format(d.date)} · ${d.count}',
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(NovaRadius.sm),
                            color: d.done
                                ? color
                                : d.count > 0
                                ? color.withValues(alpha: 0.35)
                                : (d.scheduled ? c.border : c.border.withValues(alpha: 0.35)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
