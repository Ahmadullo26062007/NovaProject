import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_states.dart';
import 'data/goal_models.dart';
import 'data/goals_providers.dart';
import 'presentation/goal_form.dart';
import 'presentation/goal_widgets.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  GoalStatus _status = GoalStatus.active;

  Future<void> _create() async {
    final goal = await showGoalForm(context);
    if (goal != null && mounted) context.go(Routes.goal(goal.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(goalsProvider(_status));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navGoals)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'goals-add',
        onPressed: _create,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.newGoal),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, NovaSpace.s),
            child: SegmentedButton<GoalStatus>(
              segments: [
                ButtonSegment(value: GoalStatus.active, label: _SegmentLabel(l10n.goalsTabActive)),
                ButtonSegment(value: GoalStatus.completed, label: _SegmentLabel(l10n.goalsTabCompleted)),
                ButtonSegment(value: GoalStatus.archived, label: _SegmentLabel(l10n.goalsTabArchived)),
              ],
              selected: {_status},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _status = s.first),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(goalsProvider(_status).future),
              child: switch (async) {
                AsyncData(:final value) when value.isEmpty => ListView(
                  children: [
                    if (_status == GoalStatus.active)
                      NovaEmptyState(
                        icon: Icons.flag_outlined,
                        title: l10n.noGoalsTitle,
                        message: l10n.noGoalsBody,
                        actionLabel: l10n.newGoal,
                        onAction: _create,
                      )
                    else
                      NovaEmptyState(icon: Icons.inventory_2_outlined, title: l10n.noGoalsInTab),
                  ],
                ),
                AsyncData(:final value) => ListView.separated(
                  padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, 96),
                  itemCount: value.length,
                  separatorBuilder: (_, _) => const SizedBox(height: NovaSpace.m),
                  itemBuilder: (_, i) => GoalCard(goal: value[i], onTap: () => context.go(Routes.goal(value[i].id))),
                ),
                AsyncError(:final error) => ListView(
                  children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(goalsProvider(_status)))],
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// One line that shrinks instead of wrapping (long words like "Yakunlangan" / "Завершённые").
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
}
