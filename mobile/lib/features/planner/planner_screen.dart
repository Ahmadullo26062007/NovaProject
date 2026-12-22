import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_amount_text.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/planner_models.dart';
import 'data/planner_providers.dart';
import 'data/planner_repository.dart';
import 'presentation/task_form.dart';
import '../../core/sync/sync_engine.dart';

const _pad = EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.m, NovaSpace.screen, 96);

/// Planner: day · week · month, with a date navigator.
class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sel = ref.watch(plannerSelectionProvider);
    final ctrl = ref.read(plannerSelectionProvider.notifier);
    final today = dayOnly(DateTime.now());
    final atToday = switch (sel.view) {
      PlannerView.day => sel.date == today,
      PlannerView.week => switch (ref.watch(plannerWeekProvider(sel.date)).value) {
        final PlannerWeek w => !today.isBefore(w.start) && !today.isAfter(w.end),
        null => true,
      },
      PlannerView.month => sel.date.year == today.year && sel.date.month == today.month,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navPlanner),
        actions: [
          if (!atToday) TextButton(onPressed: ctrl.today, child: Text(l10n.today)),
          const SizedBox(width: NovaSpace.s),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'planner-add',
        onPressed: () => showTaskForm(context, initialDate: sel.view == PlannerView.month ? null : sel.date),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.newTask),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, 0),
            child: SegmentedButton<PlannerView>(
              segments: [
                ButtonSegment(value: PlannerView.day, label: Text(l10n.tabDay)),
                ButtonSegment(value: PlannerView.week, label: Text(l10n.tabWeek)),
                ButtonSegment(value: PlannerView.month, label: Text(l10n.tabMonth)),
              ],
              selected: {sel.view},
              showSelectedIcon: false,
              onSelectionChanged: (s) => ctrl.setView(s.first),
            ),
          ),
          _DateNavigator(selection: sel),
          Expanded(
            child: switch (sel.view) {
              PlannerView.day => _DayView(date: sel.date),
              PlannerView.week => _WeekView(anyDay: sel.date),
              PlannerView.month => _MonthView(month: DateTime(sel.date.year, sel.date.month)),
            },
          ),
        ],
      ),
    );
  }
}

class _DateNavigator extends ConsumerWidget {
  const _DateNavigator({required this.selection});

  final PlannerSelection selection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final ctrl = ref.read(plannerSelectionProvider.notifier);
    final d = selection.date;
    final today = dayOnly(DateTime.now());
    final title = switch (selection.view) {
      PlannerView.day => d == today ? '${l10n.today}, ${DateFormat.MMMMd(locale).format(d)}' : DateFormat.MMMMEEEEd(locale).format(d),
      PlannerView.week => _weekTitle(ref, d, locale),
      PlannerView.month => DateFormat.yMMMM(locale).format(d),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: NovaSpace.xs),
      child: Row(
        children: [
          IconButton(tooltip: l10n.previousPeriod, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => ctrl.shift(-1)),
          Expanded(
            child: Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton(tooltip: l10n.nextPeriod, icon: const Icon(Icons.chevron_right_rounded), onPressed: () => ctrl.shift(1)),
        ],
      ),
    );
  }

  String _weekTitle(WidgetRef ref, DateTime d, String locale) {
    final week = ref.watch(plannerWeekProvider(d)).value;
    if (week == null) return DateFormat.yMMMM(locale).format(d);
    final f = DateFormat.MMMd(locale);
    return '${f.format(week.start)} – ${f.format(week.end)}';
  }
}

// ───────────────────────────── Day

class _DayView extends ConsumerWidget {
  const _DayView({required this.date});

  final DateTime date;

  Future<void> _toggle(BuildContext context, WidgetRef ref, Task task) async {
    final ok = await ref.read(plannerDayProvider(date).notifier).toggle(task);
    ref
      ..invalidate(plannerWeekProvider)
      ..invalidate(plannerMonthProvider);
    if (!ok && context.mounted) showSnack(context, context.l10n.taskUpdateFailed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(plannerDayProvider(date));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(plannerDayProvider(date).future),
      child: switch (async) {
        AsyncValue(value: final PlannerDay day) when day.isEmpty => ListView(
          children: [
            NovaEmptyState(
              icon: Icons.event_available_outlined,
              title: l10n.dayEmptyTitle,
              message: l10n.dayEmptyBody,
              actionLabel: l10n.newTask,
              onAction: () => showTaskForm(context, initialDate: date),
            ),
          ],
        ),
        AsyncValue(value: final PlannerDay day) => ListView(
          padding: _pad,
          children: [
            if (day.total > 0) ...[_DayProgress(day: day), const SizedBox(height: NovaSpace.l)],
            if (day.overdue.isNotEmpty) ...[
              _SectionLabel(l10n.overdueTitle, color: context.nova.error),
              for (final t in day.overdue) TaskTile(task: t, showDate: true, onToggle: () => _toggle(context, ref, t)),
              const SizedBox(height: NovaSpace.l),
            ],
            for (final t in _sorted(day.tasks)) TaskTile(task: t, onToggle: () => _toggle(context, ref, t)),
            if (day.payments.isNotEmpty) ...[
              const SizedBox(height: NovaSpace.l),
              _SectionLabel(l10n.plannedPayments),
              for (final p in day.payments) PaymentTile(p),
            ],
          ],
        ),
        AsyncError(:final error) => ListView(
          children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(plannerDayProvider(date)))],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Unfinished first; then by time (all-day tasks before timed ones), then by priority.
List<Task> _sorted(List<Task> tasks) => [...tasks]
  ..sort((a, b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    final at = a.time, bt = b.time;
    if ((at == null) != (bt == null)) return at == null ? -1 : 1;
    if (at != null && bt != null && at != bt) return at.compareTo(bt);
    return b.priority.index.compareTo(a.priority.index);
  });

class _DayProgress extends StatelessWidget {
  const _DayProgress({required this.day});

  final PlannerDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.tasksCount(day.total), style: text.titleMedium)),
              Text(l10n.tasksProgress(day.completed, day.total), style: text.bodySmall),
            ],
          ),
          const SizedBox(height: NovaSpace.m),
          ClipRRect(
            borderRadius: BorderRadius.circular(NovaRadius.full),
            child: LinearProgressIndicator(
              value: day.total == 0 ? 0 : day.completed / day.total,
              minHeight: 8,
              color: context.nova.success,
              backgroundColor: context.nova.border,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label, {this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: NovaSpace.xs),
    child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: color ?? context.nova.textTertiary)),
  );
}

class TaskTile extends ConsumerWidget {
  const TaskTile({super.key, required this.task, required this.onToggle, this.showDate = false});

  final Task task;
  final VoidCallback onToggle;
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final text = Theme.of(context).textTheme;
    final c = context.nova;
    final meta = [
      if (showDate && task.day != null) DateFormat.MMMd(locale).format(task.day!),
      if (task.time != null) DateFormat.Hm(locale).format(task.time!),
    ].join(' · ');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
        value: task.done,
        shape: const CircleBorder(),
        side: BorderSide(color: priorityColor(context, task.priority), width: 2),
        onChanged: (_) => onToggle(),
      ),
      title: Text(
        task.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: text.bodyLarge!.copyWith(
          decoration: task.done ? TextDecoration.lineThrough : null,
          color: task.done ? c.textTertiary : null,
        ),
      ),
      subtitle: meta.isEmpty && !task.isRecurring
          ? null
          : Row(
              children: [
                if (meta.isNotEmpty) Text(meta, style: text.bodySmall),
                if (meta.isNotEmpty && task.isRecurring) const SizedBox(width: NovaSpace.s),
                if (task.isRecurring)
                  Tooltip(
                    message: l10n.recurringBadge,
                    child: Icon(Icons.repeat_rounded, size: 14, color: c.textTertiary),
                  ),
              ],
            ),
      trailing: task.priority.index >= TaskPriority.high.index
          ? Tooltip(
              message: priorityLabel(l10n, task.priority),
              child: Icon(Icons.flag_rounded, size: 18, color: priorityColor(context, task.priority)),
            )
          : null,
      onTap: () => showTaskForm(context, existing: task),
    );
  }
}

class PaymentTile extends StatelessWidget {
  const PaymentTile(this.payment, {super.key});

  final PlannedPayment payment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(payment.kind == 'debt' ? Icons.handshake_outlined : Icons.autorenew_rounded, color: context.nova.textTertiary),
      title: Text(payment.title.isEmpty ? l10n.debtPayment : payment.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: NovaAmountText(
        payment.amount,
        kind: payment.isIncome ? AmountKind.income : AmountKind.expense,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

// ───────────────────────────── Week

class _WeekView extends ConsumerWidget {
  const _WeekView({required this.anyDay});

  final DateTime anyDay;

  Future<void> _toggle(BuildContext context, WidgetRef ref, Task task) async {
    try {
      await ref.read(plannerRepositoryProvider).setDone(task, done: !task.done);
    } on SavedOffline {
      if (context.mounted) showSnack(context, context.l10n.savedOffline);
    } on Object {
      if (context.mounted) showSnack(context, context.l10n.taskUpdateFailed);
    }
    invalidatePlanner(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final text = Theme.of(context).textTheme;
    final today = dayOnly(DateTime.now());
    final async = ref.watch(plannerWeekProvider(anyDay));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(plannerWeekProvider(anyDay).future),
      child: switch (async) {
        AsyncValue(value: final PlannerWeek week) => ListView(
          padding: _pad,
          children: [
            if (week.days.every((d) => d.tasks.isEmpty && d.payments.isEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: NovaSpace.m),
                child: _QuietNote(text: l10n.weekEmpty),
              ),
            for (final day in week.days) ...[
              InkWell(
                borderRadius: BorderRadius.circular(NovaRadius.sm),
                onTap: () => ref.read(plannerSelectionProvider.notifier).select(day.date, view: PlannerView.day),
                child: Padding(
                  padding: const EdgeInsets.only(top: NovaSpace.m, bottom: NovaSpace.xs),
                  child: Row(
                    children: [
                      Text(
                        DateFormat.MMMEd(locale).format(day.date),
                        style: text.titleSmall!.copyWith(color: day.date == today ? NovaBrand.indigo : null),
                      ),
                      const Spacer(),
                      if (day.total > 0) Text(l10n.tasksProgress(day.completed, day.total), style: text.bodySmall),
                    ],
                  ),
                ),
              ),
              for (final t in _sorted(day.tasks)) TaskTile(task: t, onToggle: () => _toggle(context, ref, t)),
              for (final p in day.payments) PaymentTile(p),
              const Divider(height: NovaSpace.l),
            ],
          ],
        ),
        AsyncError(:final error) => ListView(
          children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(plannerWeekProvider(anyDay)))],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Quiet one-line note (not an alert).
class _QuietNote extends StatelessWidget {
  const _QuietNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.nova.textTertiary),
  );
}

// ───────────────────────────── Month

class _MonthView extends ConsumerWidget {
  const _MonthView({required this.month});

  /// First day of the month.
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final text = Theme.of(context).textTheme;
    final c = context.nova;
    final today = dayOnly(DateTime.now());
    final selected = ref.watch(plannerSelectionProvider).date;
    final async = ref.watch(plannerMonthProvider(month));
    final byDay = {for (final d in async.value ?? const <CalendarDay>[]) d.date: d};

    // MaterialLocalizations: 0 = Sunday … 6 = Saturday. DateTime.weekday: 1 = Monday … 7 = Sunday.
    final firstWeekday = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final startWeekday = firstWeekday == 0 ? 7 : firstWeekday;
    final lead = (month.weekday - startWeekday) % 7;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final cells = ((lead + daysInMonth + 6) ~/ 7) * 7;

    return RefreshIndicator(
      onRefresh: () => ref.refresh(plannerMonthProvider(month).future),
      child: ListView(
        padding: _pad,
        children: [
          if (async.hasError)
            NovaErrorState(error: async.error!, compact: true, onRetry: () => ref.invalidate(plannerMonthProvider(month))),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    // 2024-01-01 was a Monday.
                    child: Text(
                      DateFormat.E(locale).format(DateTime(2024, 1, 1 + (startWeekday - 1 + i) % 7)),
                      style: text.labelSmall!.copyWith(color: c.textTertiary),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: NovaSpace.s),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.8,
            children: [
              for (var i = 0; i < cells; i++)
                if (i < lead || i >= lead + daysInMonth)
                  const SizedBox.shrink()
                else
                  _MonthCell(
                    date: DateTime(month.year, month.month, i - lead + 1),
                    info: byDay[DateTime(month.year, month.month, i - lead + 1)],
                    isToday: DateTime(month.year, month.month, i - lead + 1) == today,
                    isSelected: DateTime(month.year, month.month, i - lead + 1) == selected,
                    onTap: (d) => ref.read(plannerSelectionProvider.notifier).select(d, view: PlannerView.day),
                  ),
            ],
          ),
          if (async.isLoading && !async.hasValue) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({required this.date, required this.info, required this.isToday, required this.isSelected, required this.onTap});

  final DateTime date;
  final CalendarDay? info;
  final bool isToday;
  final bool isSelected;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final info = this.info;
    final allDone = info != null && info.tasks > 0 && info.completed == info.tasks;
    return InkWell(
      borderRadius: BorderRadius.circular(NovaRadius.md),
      onTap: () => onTap(date),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday ? NovaBrand.indigo.withValues(alpha: 0.12) : null,
          border: isSelected ? Border.all(color: NovaBrand.indigo) : null,
          borderRadius: BorderRadius.circular(NovaRadius.md),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: text.bodyMedium!.copyWith(fontWeight: isToday ? FontWeight.w700 : null, color: isToday ? NovaBrand.indigo : null),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (info != null && info.tasks > 0) _Dot(allDone ? c.success : NovaBrand.indigo),
                if (info != null && info.payments > 0) _Dot(c.warning),
              ],
            ),
            if (info != null && info.tasks > 0)
              Text('${info.completed}/${info.tasks}', style: text.labelSmall!.copyWith(color: c.textTertiary, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
