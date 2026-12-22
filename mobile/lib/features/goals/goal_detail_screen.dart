import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/money/money.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/theme/nova_typography.dart';
import '../../core/widgets/nova_banner.dart';
import '../../core/widgets/nova_button.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import '../planner/data/planner_models.dart';
import '../planner/data/planner_providers.dart';
import '../planner/data/planner_repository.dart';
import '../planner/planner_screen.dart' show TaskTile;
import '../planner/presentation/task_form.dart';
import 'data/goal_models.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';
import 'presentation/contribute_form.dart';
import 'presentation/goal_form.dart';
import 'presentation/goal_visuals.dart';
import 'presentation/goal_widgets.dart';
import '../../core/sync/sync_engine.dart';

enum _Action { complete, reactivate, archive, delete }

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.id});

  final String id;

  Future<void> _act(BuildContext context, WidgetRef ref, Goal goal, _Action action) async {
    final l10n = context.l10n;
    final repo = ref.read(goalsRepositoryProvider);
    try {
      switch (action) {
        case _Action.complete:
          await repo.setStatus(goal.id, GoalStatus.completed);
        case _Action.reactivate:
          await repo.setStatus(goal.id, GoalStatus.active);
        case _Action.archive:
          await repo.setStatus(goal.id, GoalStatus.archived);
        case _Action.delete:
          if (!await confirmDialog(context, title: l10n.confirmDeleteTitle, message: l10n.confirmDeleteGoal)) return;
          await repo.delete(goal.id);
          invalidateGoals(ref);
          ref.invalidate(plannerDayProvider); // tasks lose their goal link
          if (context.mounted) {
            context.go(Routes.goals);
            showSnack(context, l10n.deleted);
          }
          return;
      }
      invalidateGoals(ref);
    } on ApiException catch (e) {
      // e.g. PLAN_LIMIT_REACHED when reactivating over the free plan's limit.
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(goalProvider(id));
    final goal = async.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(goal?.title ?? l10n.goalsTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (goal != null) ...[
            IconButton(
              tooltip: l10n.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showGoalForm(context, existing: goal),
            ),
            PopupMenuButton<_Action>(
              tooltip: l10n.moreActions,
              onSelected: (a) => _act(context, ref, goal, a),
              itemBuilder: (_) => [
                if (goal.isActive) PopupMenuItem(value: _Action.complete, child: Text(l10n.markCompleted)),
                if (!goal.isActive) PopupMenuItem(value: _Action.reactivate, child: Text(l10n.reactivate)),
                if (goal.status != GoalStatus.archived) PopupMenuItem(value: _Action.archive, child: Text(l10n.archive)),
                PopupMenuItem(
                  value: _Action.delete,
                  child: Text(l10n.delete, style: TextStyle(color: context.nova.error)),
                ),
              ],
            ),
          ],
        ],
      ),
      body: switch (async) {
        AsyncValue(value: final Goal g) => RefreshIndicator(
          onRefresh: () {
            ref.invalidate(goalTasksProvider(id));
            return ref.refresh(goalProvider(id).future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.m, NovaSpace.screen, NovaSpace.x3),
            children: [
              if (g.status == GoalStatus.completed) ...[
                NovaBanner(text: l10n.goalCompletedNote, tone: NovaBannerTone.success),
                const SizedBox(height: NovaSpace.l),
              ],
              _ProgressHeader(goal: g),
              if (g.mode == ProgressMode.amount && g.isActive) ...[
                const SizedBox(height: NovaSpace.m),
                if (g.canContribute)
                  NovaButton(label: l10n.contribute, icon: Icons.add_rounded, expand: true, onPressed: () => showContributeForm(context, g))
                else
                  NovaBanner(text: l10n.contributeNeedsWallet, tone: NovaBannerTone.info),
              ],
              const SizedBox(height: NovaSpace.xl),
              _Milestones(goal: g),
              const SizedBox(height: NovaSpace.xl),
              _LinkedTasks(goal: g),
              if (g.description != null && g.description!.isNotEmpty) ...[
                const SizedBox(height: NovaSpace.xl),
                Text(l10n.descriptionLabel, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: NovaSpace.s),
                Text(g.description!),
              ],
            ],
          ),
        ),
        AsyncError(:final error) => NovaErrorState(error: error, onRetry: () => ref.invalidate(goalProvider(id))),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ProgressHeader extends ConsumerWidget {
  const _ProgressHeader({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final text = Theme.of(context).textTheme;
    final color = goalColor(goal);
    final p = goal.progress;
    final pace = p.pace;
    return NovaCard(
      child: Row(
        children: [
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: p.percent.clamp(0, 100) / 100,
                  strokeWidth: 8,
                  color: color,
                  backgroundColor: context.nova.border,
                  strokeCap: StrokeCap.round,
                ),
                Center(child: Text('${p.percent}%', style: NovaTypography.amount(text.titleLarge!))),
              ],
            ),
          ),
          const SizedBox(width: NovaSpace.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(goalTypeIcon(goal.type), size: 16, color: color),
                    const SizedBox(width: NovaSpace.xs),
                    Flexible(
                      child: Text(
                        '${goalTypeLabel(l10n, goal.type)} · ${modeLabel(l10n, goal.mode)}',
                        style: text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: NovaSpace.xs),
                Text(goalProgressDetail(context, goal, locale), style: text.titleSmall),
                if (p.targetReached && goal.isActive)
                  Text(l10n.targetReached, style: text.bodySmall!.copyWith(color: context.nova.success)),
                if (goal.targetDate != null) ...[
                  const SizedBox(height: NovaSpace.xs),
                  Text(
                    [
                      l10n.goalDue(DateFormat.yMMMd(locale.toLanguageTag()).format(goal.targetDate!)),
                      if (pace != null && pace.daysLeft >= 0) l10n.daysLeft(pace.daysLeft),
                    ].join(' · '),
                    style: text.bodySmall,
                  ),
                ],
                if (pace != null) ...[
                  const SizedBox(height: NovaSpace.s),
                  Wrap(
                    spacing: NovaSpace.s,
                    runSpacing: NovaSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PaceChip(pace),
                      if (pace.requiredPerMonth != null && !p.targetReached)
                        Text(l10n.requiredPerMonth(MoneyFormat.format(pace.requiredPerMonth!, locale)), style: text.bodySmall),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Milestones extends ConsumerStatefulWidget {
  const _Milestones({required this.goal});

  final Goal goal;

  @override
  ConsumerState<_Milestones> createState() => _MilestonesState();
}

class _MilestonesState extends ConsumerState<_Milestones> {
  final _new = TextEditingController();

  /// Local copy for instant ticks and reordering; replaced whenever the goal reloads.
  late List<Milestone> _items = widget.goal.milestones;
  bool _adding = false;

  @override
  void didUpdateWidget(_Milestones old) {
    super.didUpdateWidget(old);
    if (old.goal != widget.goal) _items = widget.goal.milestones;
  }

  @override
  void dispose() {
    _new.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() call) async {
    try {
      await call();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
    invalidateGoals(ref);
  }

  Future<void> _add() async {
    final title = _new.text.trim();
    if (title.isEmpty || _adding) return;
    setState(() => _adding = true);
    await _run(() => ref.read(goalsRepositoryProvider).addMilestone(widget.goal.id, title));
    if (mounted) {
      _new.clear();
      setState(() => _adding = false);
    }
  }

  void _toggle(Milestone m) {
    setState(() => _items = [for (final x in _items) x.id == m.id ? x.toggled() : x]);
    _run(() => ref.read(goalsRepositoryProvider).setMilestoneDone(widget.goal.id, m.id, done: !m.done));
  }

  void _delete(Milestone m) {
    setState(() => _items = [..._items]..removeWhere((x) => x.id == m.id));
    _run(() => ref.read(goalsRepositoryProvider).deleteMilestone(widget.goal.id, m.id));
  }

  void _reorder(int from, int to) {
    final list = [..._items];
    final item = list.removeAt(from);
    list.insert(to, item);
    setState(() => _items = list);
    _run(() => ref.read(goalsRepositoryProvider).reorderMilestones(widget.goal.id, [for (final m in list) m.id]));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final done = _items.where((m) => m.done).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.milestonesTitle, style: text.titleMedium)),
            if (_items.isNotEmpty) Text(l10n.tasksProgress(done, _items.length), style: text.bodySmall),
          ],
        ),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: NovaSpace.s),
            child: Text(l10n.noMilestones, style: text.bodyMedium!.copyWith(color: context.nova.textTertiary)),
          )
        else
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: _reorder,
            children: [
              for (final (i, m) in _items.indexed)
                ListTile(
                  key: ValueKey(m.id),
                  contentPadding: EdgeInsets.zero,
                  leading: Checkbox(value: m.done, onChanged: (_) => _toggle(m)),
                  title: Text(
                    m.title,
                    style: m.done ? TextStyle(decoration: TextDecoration.lineThrough, color: context.nova.textTertiary) : null,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l10n.delete,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => _delete(m),
                      ),
                      ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_indicator_rounded)),
                    ],
                  ),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _new,
                maxLength: 150,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(hintText: l10n.milestoneHint, counterText: ''),
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: NovaSpace.s),
            IconButton.filledTonal(tooltip: l10n.addMilestone, icon: const Icon(Icons.add_rounded), onPressed: _adding ? null : _add),
          ],
        ),
      ],
    );
  }
}

class _LinkedTasks extends ConsumerWidget {
  const _LinkedTasks({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final async = ref.watch(goalTasksProvider(goal.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.linkedTasksTitle, style: text.titleMedium)),
            TextButton.icon(
              onPressed: () => showTaskForm(context, goalId: goal.id),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.newTask),
            ),
          ],
        ),
        switch (async) {
          AsyncData(:final value) when value.isEmpty => Padding(
            padding: const EdgeInsets.symmetric(vertical: NovaSpace.s),
            child: Text(l10n.noTasksForGoal, style: text.bodyMedium!.copyWith(color: context.nova.textTertiary)),
          ),
          AsyncData(:final value) => Column(
            children: [
              for (final t in value)
                TaskTile(
                  task: t,
                  showDate: true,
                  onToggle: () async {
                    try {
                      await ref.read(plannerRepositoryProvider).setDone(t, done: t.status != TaskStatus.completed);
                    } on SavedOffline {
                      if (context.mounted) showSnack(context, l10n.savedOffline);
                    } on Object {
                      if (context.mounted) showSnack(context, l10n.taskUpdateFailed);
                    }
                    invalidatePlanner(ref);
                  },
                ),
            ],
          ),
          AsyncError(:final error) => NovaErrorState(
            error: error,
            compact: true,
            onRetry: () => ref.invalidate(goalTasksProvider(goal.id)),
          ),
          _ => const LinearProgressIndicator(),
        },
      ],
    );
  }
}
