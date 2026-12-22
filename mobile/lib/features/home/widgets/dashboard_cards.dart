import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/theme/nova_typography.dart';
import '../../../core/widgets/nova_amount_text.dart';
import '../../../core/widgets/nova_card.dart';
import '../../habits/data/habit_models.dart' show Habit;
import '../../habits/presentation/habit_widgets.dart';
import '../data/dashboard.dart';

/// Card title row used by every dashboard block.
class _Header extends StatelessWidget {
  const _Header(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NovaSpace.m),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.nova.textSecondary));
}

String relativeDay(BuildContext context, DateTime day, DateTime today, Locale locale) {
  final d = DateTime(day.year, day.month, day.day);
  final t = DateTime(today.year, today.month, today.day);
  final diff = d.difference(t).inDays;
  if (diff == 0) return context.l10n.today;
  if (diff == 1) return context.l10n.tomorrow;
  return DateFormat.MMMd(locale.toLanguageTag()).format(d);
}

class BalanceCard extends ConsumerWidget {
  const BalanceCard(this.balance, {super.key});

  final BalanceInfo balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider);
    final soft = Theme.of(context).textTheme.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.85));
    return NovaCard(
      variant: NovaCardVariant.aurora,
      padding: const EdgeInsets.all(NovaSpace.xl),
      onTap: () => context.go(Routes.money),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.totalBalance, style: soft),
          const SizedBox(height: NovaSpace.s),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(MoneyFormat.format(balance.total, locale), style: NovaTypography.balance.copyWith(color: Colors.white)),
          ),
          for (final other in balance.others) Text(MoneyFormat.format(other, locale), style: soft),
          const SizedBox(height: NovaSpace.s),
          Text(context.l10n.walletsCount(balance.walletsCount), style: soft),
        ],
      ),
    );
  }
}

class MonthSummaryCard extends ConsumerWidget {
  const MonthSummaryCard(this.month, {super.key});

  final MonthSummary month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final bp = month.expenseChangeBp;

    Widget column(String label, Widget value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          const SizedBox(height: NovaSpace.xs),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: value),
        ],
      ),
    );

    // Spending less is good (green), more is a warning — with an arrow so colour is not the only signal.
    final (String? change, Color? color, IconData? icon) = switch (bp) {
      null => (null, null, null),
      0 => (l10n.expenseSameAsLastMonth, c.textSecondary, Icons.trending_flat_rounded),
      < 0 => (l10n.expenseLessThanLastMonth(PercentFormat.fromBp(bp, locale)), c.income, Icons.trending_down_rounded),
      _ => (l10n.expenseMoreThanLastMonth(PercentFormat.fromBp(bp, locale)), c.expense, Icons.trending_up_rounded),
    };

    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(l10n.monthSummaryTitle),
          Row(
            children: [
              column(l10n.incomeLabel, NovaAmountText(month.income, kind: AmountKind.income)),
              const SizedBox(width: NovaSpace.m),
              column(l10n.expenseLabel, NovaAmountText(month.expense, kind: AmountKind.expense)),
              const SizedBox(width: NovaSpace.m),
              column(l10n.netLabel, NovaAmountText(month.net)),
            ],
          ),
          if (change != null) ...[
            const SizedBox(height: NovaSpace.m),
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: NovaSpace.xs),
                Expanded(
                  child: Text(change, style: text.bodySmall!.copyWith(color: color)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class TodayTasksCard extends StatelessWidget {
  const TodayTasksCard(this.tasks, {super.key, required this.onToggle});

  final TodayTasks tasks;
  final ValueChanged<TaskItem> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;

    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(
            l10n.todayTasksTitle,
            trailing: tasks.total == 0 ? null : Text(l10n.tasksProgress(tasks.completed, tasks.total), style: text.bodySmall),
          ),
          if (tasks.total > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(NovaRadius.full),
              child: LinearProgressIndicator(
                value: tasks.completed / tasks.total,
                minHeight: 6,
                backgroundColor: c.border,
                color: NovaBrand.indigo,
              ),
            ),
            const SizedBox(height: NovaSpace.s),
          ],
          if (tasks.overdueCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: NovaSpace.xs),
              child: Text(l10n.overdueTasks(tasks.overdueCount), style: text.bodySmall!.copyWith(color: c.warning)),
            ),
          if (tasks.items.isEmpty)
            _Muted(l10n.noTasksToday)
          else
            for (final task in tasks.items)
              CheckboxListTile(
                key: ValueKey(task.id),
                value: task.done,
                onChanged: (_) => onToggle(task),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                title: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge!.copyWith(
                    decoration: task.done ? TextDecoration.lineThrough : null,
                    color: task.done ? c.textTertiary : null,
                  ),
                ),
                secondary: _PriorityDot(task.priority),
              ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () => context.go(Routes.planner), child: Text(l10n.openPlanner)),
          ),
        ],
      ),
    );
  }
}

class _PriorityDot extends StatelessWidget {
  const _PriorityDot(this.priority);

  final String priority;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final color = switch (priority) {
      'urgent' => c.error,
      'high' => c.warning,
      'medium' => NovaBrand.indigo,
      _ => c.textTertiary,
    };
    return Tooltip(
      message: priority,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class PaymentsCard extends ConsumerWidget {
  const PaymentsCard(this.payments, {super.key, required this.today});

  final List<Payment> payments;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final text = Theme.of(context).textTheme;
    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(l10n.upcomingPaymentsTitle),
          if (payments.isEmpty)
            _Muted(l10n.noUpcomingPayments)
          else
            for (final p in payments)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: NovaSpace.xs),
                child: Row(
                  children: [
                    SizedBox(width: 72, child: Text(relativeDay(context, p.date, today, locale), style: text.bodySmall)),
                    Expanded(
                      child: Text(
                        p.title.isEmpty ? l10n.debtPayment : p.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: NovaSpace.s),
                    NovaAmountText(p.amount, kind: p.isIncome ? AmountKind.income : AmountKind.expense, style: text.bodyMedium),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class GoalsCard extends ConsumerWidget {
  const GoalsCard(this.goals, {super.key});

  final List<GoalSummary> goals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    return NovaCard(
      onTap: () => context.go(Routes.goals),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(l10n.goalsTitle),
          if (goals.isEmpty)
            _Muted(l10n.noActiveGoals)
          else
            for (final g in goals)
              InkWell(
                onTap: () => context.go(Routes.goal(g.id)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: NovaSpace.s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyLarge),
                          ),
                          Text('${g.percent}%', style: NovaTypography.amount(text.labelLarge!)),
                        ],
                      ),
                      const SizedBox(height: NovaSpace.xs),
                      Semantics(
                        value: '${g.percent}%',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(NovaRadius.full),
                          child: LinearProgressIndicator(
                            value: g.percent / 100,
                            minHeight: 6,
                            backgroundColor: c.border,
                            color: NovaBrand.violet,
                          ),
                        ),
                      ),
                      if (g.current != null && g.target != null || g.targetDate != null) ...[
                        const SizedBox(height: NovaSpace.xs),
                        Text(
                          [
                            if (g.current != null && g.target != null)
                              '${MoneyFormat.format(g.current!, locale)} / ${MoneyFormat.format(g.target!, locale)}',
                            if (g.targetDate != null) l10n.goalDue(DateFormat.yMMMd(locale.toLanguageTag()).format(g.targetDate!)),
                          ].join(' · '),
                          style: text.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class HabitsCard extends StatelessWidget {
  const HabitsCard(this.summary, {super.key, required this.onCheck});

  final HabitsSummary summary;
  final void Function(Habit habit) onCheck;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    return NovaCard(
      onTap: () => context.push(Routes.habits),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(
            l10n.habitsTitle,
            trailing: summary.scheduledToday == 0
                ? null
                : Text(l10n.habitsToday(summary.doneToday, summary.scheduledToday), style: text.labelLarge),
          ),
          if (summary.items.isEmpty)
            _Muted(summary.total == 0 ? l10n.habitsEmptyTitle : l10n.habitNotToday)
          else
            for (final h in summary.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: NovaSpace.xs),
                child: Row(
                  children: [
                    HabitAvatar(habit: h, size: 32),
                    const SizedBox(width: NovaSpace.m),
                    Expanded(
                      child: Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyLarge),
                    ),
                    if (h.currentStreak > 0) ...[
                      Icon(Icons.local_fire_department_rounded, size: 16, color: c.warning),
                      Text('${h.currentStreak}', style: text.labelLarge),
                      const SizedBox(width: NovaSpace.s),
                    ],
                    HabitCheckButton(habit: h, size: 36, onTap: () => onCheck(h)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class InsightsCard extends StatelessWidget {
  const InsightsCard(this.insights, {super.key});

  final List<Insight> insights;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    return NovaCard(
      variant: NovaCardVariant.outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(context.l10n.insightsTitle, trailing: const Icon(Icons.auto_awesome_rounded, size: 18, color: NovaBrand.violet)),
          for (final i in insights)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: NovaSpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    i.critical ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
                    size: 20,
                    color: i.critical ? c.error : c.warning,
                  ),
                  const SizedBox(width: NovaSpace.s),
                  Expanded(child: Text(i.text, style: Theme.of(context).textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
