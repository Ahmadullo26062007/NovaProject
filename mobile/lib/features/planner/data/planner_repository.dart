import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/utils/date_time.dart';
import 'planner_models.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>((ref) => PlannerRepository(ref.watch(apiClientProvider)));

enum EditScope { single, series }

/// Body for POST/PATCH /tasks.
class TaskInput {
  const TaskInput({
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.date,
    this.time,
    this.goalId,
    this.recurrenceRule,
    this.sendRule = true,
  });

  final String title;
  final String? description;
  final TaskPriority priority;

  /// Calendar day (scheduled_for); null = undated.
  final DateTime? date;

  /// Hour/minute on [date]; null = all day.
  final ({int hour, int minute})? time;
  final String? goalId;
  final String? recurrenceRule;

  /// Occurrences of a series may not carry recurrence_rule at all (server answers 422).
  final bool sendRule;

  DateTime? get dueAt => date == null || time == null ? null : DateTime(date!.year, date!.month, date!.day, time!.hour, time!.minute);

  Map<String, Object?> toJson() {
    final note = description?.trim();
    return {
      'title': title.trim(),
      'description': (note == null || note.isEmpty) ? null : note,
      'priority': priority.name,
      'scheduled_for': date == null ? null : formatDay(date!),
      'due_at': dueAt == null ? null : isoWithOffset(dueAt!),
      'all_day': time == null,
      'goal_id': goalId,
      if (sendRule) 'recurrence_rule': recurrenceRule,
    };
  }
}

class PlannerRepository {
  PlannerRepository(this._api);

  final ApiClient _api;
  static const _uuid = Uuid();

  Future<PlannerDay> day(DateTime date) async =>
      PlannerDay.fromJson((await _api.get('/planner/day', query: {'date': formatDay(date)})).map);

  /// [anyDay] may be any day of the week: the server moves it to the user's week start.
  Future<PlannerWeek> week(DateTime anyDay) async =>
      PlannerWeek.fromJson((await _api.get('/planner/week', query: {'start': formatDay(anyDay)})).map);

  Future<List<CalendarDay>> calendar(DateTime month) async {
    final key = '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
    final data = (await _api.get('/calendar', query: {'month': key})).map;
    return ((data['days'] as List?) ?? const []).map((e) => CalendarDay.fromJson((e as Map).cast<String, Object?>())).toList();
  }

  Future<Task> createTask(TaskInput input, {required String id}) async =>
      Task.fromJson((await _api.post('/tasks', body: {'id': id, ...input.toJson()})).map);

  Future<Task> updateTask(String id, TaskInput input, {required int baseRevision, EditScope scope = EditScope.single}) async =>
      Task.fromJson((await _api.patch('/tasks/$id', body: {...input.toJson(), 'base_revision': baseRevision, 'scope': scope.name})).map);

  Future<void> deleteTask(String id, {required int baseRevision, EditScope scope = EditScope.single}) =>
      _api.delete('/tasks/$id', query: {'base_revision': baseRevision, 'scope': scope.name});

  Future<Task> setDone(String id, {required bool done}) async =>
      Task.fromJson((await _api.post('/tasks/$id/${done ? 'complete' : 'reopen'}')).map);

  // ---- reminders attached to a task
  Future<List<Reminder>> reminders(String taskId) async => (await _api.get(
    '/reminders',
    query: {'filter[task_id]': taskId, 'filter[status]': 'scheduled'},
  )).list.map(Reminder.fromJson).toList();

  Future<void> addReminder({required String taskId, required String title, required DateTime at}) => _api.post(
    '/reminders',
    body: {'id': _uuid.v7(), 'title': title, 'remind_at': isoWithOffset(at), 'remindable_type': 'task', 'remindable_id': taskId},
  );

  Future<void> deleteReminder(String id) => _api.delete('/reminders/$id');

  /// Active goals for the task form's goal picker.
  Future<List<GoalOption>> activeGoals() async => (await _api.get(
    '/goals',
    query: {'filter[status]': 'active', 'per_page': 50},
  )).list.map((g) => GoalOption(g['id']! as String, g['title']! as String)).toList();
}
