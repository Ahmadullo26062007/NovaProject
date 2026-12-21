import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/theme/nova_typography.dart';
import '../../../core/widgets/nova_card.dart';
import '../data/goal_models.dart';
import 'goal_visuals.dart';

/// "On track / Behind / Overdue" — only for active goals with a deadline.
class PaceChip extends StatelessWidget {
  const PaceChip(this.pace, {super.key});

  final GoalPace pace;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final (label, color) = pace.overdue
        ? (l10n.paceOverdue, c.error)
        : pace.onTrack
        ? (l10n.paceOnTrack, c.success)
        : (l10n.paceBehind, c.warning);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(NovaRadius.full)),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color)),
    );
  }
}

/// Second line under a goal's bar: amount, milestones or tasks — whichever the mode measures.
String goalProgressDetail(BuildContext context, Goal g, Locale locale) {
  final l10n = context.l10n;
  final p = g.progress;
  return switch (g.mode) {
    ProgressMode.amount when p.current != null && p.target != null => l10n.amountOfTarget(
      MoneyFormat.format(p.current!, locale),
      MoneyFormat.format(p.target!, locale),
    ),
    ProgressMode.milestones => '${l10n.milestonesTitle}: ${p.milestonesDone}/${p.milestonesTotal}',
    _ => '${p.percent}%',
  };
}

class GoalBar extends StatelessWidget {
  const GoalBar({super.key, required this.percent, required this.color, this.height = 8});

  final int percent;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    value: '$percent%',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(NovaRadius.full),
      child: LinearProgressIndicator(
        value: percent.clamp(0, 100) / 100,
        minHeight: height,
        color: color,
        backgroundColor: context.nova.border,
      ),
    ),
  );
}

class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.goal, this.onTap});

  final Goal goal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final text = Theme.of(context).textTheme;
    final color = goalColor(goal);
    final pace = goal.progress.pace;
    return NovaCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.14),
                child: Icon(goalTypeIcon(goal.type), color: color, size: 20),
              ),
              const SizedBox(width: NovaSpace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
                    Text(goalTypeLabel(l10n, goal.type), style: text.bodySmall),
                  ],
                ),
              ),
              Text('${goal.progress.percent}%', style: NovaTypography.amount(text.titleMedium!).copyWith(color: color)),
            ],
          ),
          const SizedBox(height: NovaSpace.m),
          GoalBar(percent: goal.progress.percent, color: color),
          const SizedBox(height: NovaSpace.s),
          Text(goalProgressDetail(context, goal, locale), style: text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (goal.targetDate != null || pace != null) ...[
            const SizedBox(height: NovaSpace.xs),
            Row(
              children: [
                if (goal.targetDate != null)
                  Expanded(
                    child: Text(
                      context.l10n.goalDue(DateFormat.yMMMd(locale.toLanguageTag()).format(goal.targetDate!)),
                      style: text.bodySmall,
                    ),
                  )
                else
                  const Spacer(),
                if (pace != null) PaceChip(pace),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
