import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/dashboard.dart';
import 'data/dashboard_repository.dart';

final dashboardProvider = AsyncNotifierProvider.autoDispose<DashboardController, Dashboard>(DashboardController.new);

class DashboardController extends AsyncNotifier<Dashboard> {
  DashboardRepository get _repo => ref.read(dashboardRepositoryProvider);

  @override
  Future<Dashboard> build() => ref.watch(dashboardRepositoryProvider).fetch();

  Future<void> refresh() async {
    final next = await AsyncValue.guard(_repo.fetch);
    // Keep showing the old data if a pull-to-refresh fails.
    if (next.hasValue || !state.hasValue) state = next;
    if (next.hasError) Error.throwWithStackTrace(next.error!, next.stackTrace!);
  }

  /// Optimistic: the checkbox flips at once and is rolled back if the server says no.
  Future<void> toggleTask(TaskItem task) async {
    final current = state.value;
    final tasks = current?.tasks;
    if (current == null || tasks == null) return;

    state = AsyncData(current.copyWith(tasks: tasks.toggle(task.id)));
    try {
      await _repo.setTaskDone(task.id, done: !task.done);
    } catch (_) {
      final now = state.value;
      if (now?.tasks != null) state = AsyncData(now!.copyWith(tasks: now.tasks!.toggle(task.id)));
      rethrow;
    }
  }

  Future<void> saveWidgets(List<WidgetSetting> widgets) async {
    await _repo.saveWidgets(widgets);
    state = AsyncData(await _repo.fetch());
  }
}
