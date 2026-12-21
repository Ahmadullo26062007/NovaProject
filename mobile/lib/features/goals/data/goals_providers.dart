import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/dashboard_controller.dart';
import '../../planner/data/planner_models.dart';
import '../../planner/data/planner_providers.dart';
import 'goal_models.dart';
import 'goals_repository.dart';

final goalsProvider = FutureProvider.autoDispose.family<List<Goal>, GoalStatus>(
  (ref, status) => ref.watch(goalsRepositoryProvider).goals(status),
);

final goalProvider = FutureProvider.autoDispose.family<Goal, String>((ref, id) => ref.watch(goalsRepositoryProvider).goal(id));

final goalTasksProvider = FutureProvider.autoDispose.family<List<Task>, String>((ref, id) => ref.watch(goalsRepositoryProvider).tasks(id));

/// After any goal write: lists, the open goal, the planner's goal picker and the dashboard reload.
void invalidateGoals(WidgetRef ref) {
  ref
    ..invalidate(goalsProvider)
    ..invalidate(goalProvider)
    ..invalidate(goalTasksProvider)
    ..invalidate(activeGoalsProvider)
    ..invalidate(dashboardProvider);
}
