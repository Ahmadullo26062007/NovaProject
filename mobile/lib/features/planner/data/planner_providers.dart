import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../goals/data/goals_providers.dart';
import '../../home/dashboard_controller.dart';
import 'planner_models.dart';
import 'planner_repository.dart';
import '../../../core/sync/sync_engine.dart';

enum PlannerView { day, week, month }

class PlannerSelection {
  const PlannerSelection(this.view, this.date);

  final PlannerView view;

  /// The focused day; week and month views are the ones containing it.
  final DateTime date;
}

final plannerSelectionProvider = NotifierProvider<PlannerSelectionController, PlannerSelection>(PlannerSelectionController.new);

class PlannerSelectionController extends Notifier<PlannerSelection> {
  @override
  PlannerSelection build() => PlannerSelection(PlannerView.day, dayOnly(DateTime.now()));

  void setView(PlannerView view) => state = PlannerSelection(view, state.date);

  void select(DateTime date, {PlannerView? view}) => state = PlannerSelection(view ?? state.view, dayOnly(date));

  void today() => select(DateTime.now());

  /// One step back/forward in the current view's unit.
  void shift(int step) {
    final d = state.date;
    final next = switch (state.view) {
      PlannerView.day => DateTime(d.year, d.month, d.day + step),
      PlannerView.week => DateTime(d.year, d.month, d.day + 7 * step),
      PlannerView.month => DateTime(d.year, d.month + step),
    };
    select(next);
  }
}

/// Day page, with optimistic task toggling.
final plannerDayProvider = AsyncNotifierProvider.autoDispose.family<PlannerDayController, PlannerDay, DateTime>(PlannerDayController.new);

class PlannerDayController extends AsyncNotifier<PlannerDay> {
  PlannerDayController(this.date);

  final DateTime date;

  @override
  Future<PlannerDay> build() => ref.watch(plannerRepositoryProvider).day(date);

  /// Flips done/undone at once; restores the old state if the server refuses. Returns false on failure.
  Future<bool> toggle(Task task) async {
    final before = state.value;
    if (before == null) return false;
    final target = task.done ? TaskStatus.pending : TaskStatus.completed;
    state = AsyncData(before.replace(task.withStatus(target)));
    try {
      final saved = await ref.read(plannerRepositoryProvider).setDone(task, done: !task.done);
      if (ref.mounted) state = AsyncData(state.requireValue.replace(saved));
      ref.invalidate(dashboardProvider);
      return true;
    } on SavedOffline {
      return true; // keeps the optimistic state; synced later
    } on Object {
      if (ref.mounted) state = AsyncData(before);
      return false;
    }
  }
}

final plannerWeekProvider = FutureProvider.autoDispose.family<PlannerWeek, DateTime>(
  (ref, anyDay) => ref.watch(plannerRepositoryProvider).week(anyDay),
);

/// Keyed by the first day of the month.
final plannerMonthProvider = FutureProvider.autoDispose.family<List<CalendarDay>, DateTime>(
  (ref, month) => ref.watch(plannerRepositoryProvider).calendar(month),
);

final activeGoalsProvider = FutureProvider.autoDispose<List<GoalOption>>((ref) => ref.watch(plannerRepositoryProvider).activeGoals());

/// After any task write: every planner view and the dashboard reload.
void invalidatePlanner(WidgetRef ref) {
  ref
    ..invalidate(plannerDayProvider)
    ..invalidate(plannerWeekProvider)
    ..invalidate(plannerMonthProvider)
    // Task counts and linked-task lists on goals change too.
    ..invalidate(goalsProvider)
    ..invalidate(goalProvider)
    ..invalidate(goalTasksProvider)
    ..invalidate(dashboardProvider);
}
