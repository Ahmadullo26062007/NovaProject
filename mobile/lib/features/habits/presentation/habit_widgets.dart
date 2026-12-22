import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../data/habit_models.dart';

/// Ring showing today's progress; a tap adds one (or toggles when the target is 1).
class HabitCheckButton extends StatelessWidget {
  const HabitCheckButton({super.key, required this.habit, required this.onTap, this.size = 44});

  final Habit habit;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = habitColor(habit.color);
    final c = context.nova;
    final count = habit.todayCount;
    final target = habit.targetPerDay;
    final done = habit.doneToday;
    final l10n = context.l10n;
    return Semantics(
      button: true,
      checked: done,
      label: '${l10n.habitMarkDone}: ${habit.name}, ${l10n.habitProgress(count, target)}',
      child: InkResponse(
        onTap: onTap,
        radius: size * 0.7,
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.square(
                dimension: size,
                child: CircularProgressIndicator(
                  value: target == 0 ? 0 : (count / target).clamp(0.0, 1.0),
                  strokeWidth: 3,
                  backgroundColor: c.border,
                  color: color,
                ),
              ),
              AnimatedContainer(
                duration: NovaMotion.fast,
                width: size - 10,
                height: size - 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: done ? color : Colors.transparent),
                alignment: Alignment.center,
                child: done
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
                    : target > 1
                    ? Text('$count', style: Theme.of(context).textTheme.labelLarge!.copyWith(color: color))
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Seven dots, oldest first: filled = done, ring = planned but missed, faint = not planned.
class HabitWeekDots extends ConsumerWidget {
  const HabitWeekDots({super.key, required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final color = habitColor(habit.color);
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        for (final d in habit.days.length > 7 ? habit.days.sublist(habit.days.length - 7) : habit.days)
          Padding(
            padding: const EdgeInsets.only(right: NovaSpace.s),
            child: Column(
              children: [
                Text(DateFormat.E(locale).format(d.date).substring(0, 2), style: text.labelSmall!.copyWith(color: c.textSecondary)),
                const SizedBox(height: 2),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: d.done ? color : null,
                    border: d.done ? null : Border.all(color: d.scheduled ? color.withValues(alpha: 0.6) : c.border, width: 1.5),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class HabitAvatar extends StatelessWidget {
  const HabitAvatar({super.key, required this.habit, this.size = 40});

  final Habit habit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = habitColor(habit.color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(NovaRadius.md)),
      child: Icon(habitIcon(habit.icon), color: color, size: size * 0.55),
    );
  }
}

/// Next count after a tap: +1 up to the target, then back to 0.
int nextHabitCount(Habit habit) =>
    habit.targetPerDay <= 1 ? (habit.doneToday ? 0 : 1) : (habit.todayCount >= habit.targetPerDay ? 0 : habit.todayCount + 1);
