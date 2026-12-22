import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/utils/date_time.dart';
import 'planner_models.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>(
  (ref) => PlannerRepository(ref.watch(apiClientProvider), ref.watch(appDatabaseProvider), ref.watch(syncEngineProvider)),
);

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
  PlannerRepository(this._api, [this._db, this._sync]);

  final ApiClient _api;
  final AppDatabase? _db;
  final SyncEngine? _sync;
  static const _uuid = Uuid();

  Future<PlannerDay> day(DateTime date) async {
    try {
      return PlannerDay.fromJson((await _api.get('/planner/day', query: {'date': formatDay(date)})).map);
    } on ApiException catch (e) {
      if (e.kind != ApiErrorKind.network || _db == null) rethrow;
      return _cachedDay(date);
    }
  }

  /// Offline view of a day from the synced copy (planned payments need the server).
  Future<PlannerDay> _cachedDay(DateTime date) async {
    final day = DateTime(date.year, date.month, date.day);
    final tasks = (await _db!.records('tasks')).map((r) => Task.fromJson((jsonDecode(r.json) as Map).cast<String, Object?>())).toList();
    bool open(Task t) => t.status == TaskStatus.pending || t.status == TaskStatus.inProgress;
    return PlannerDay(
      date: day,
      tasks: tasks.where((t) => t.scheduledFor == day && t.status != TaskStatus.cancelled).toList(),
      overdue: tasks.where((t) => open(t) && t.scheduledFor != null && t.scheduledFor!.isBefore(day)).toList(),
      payments: const [],
    );
  }

  /// [anyDay] may be any day of the week: the server moves it to the user's week start.
  Future<PlannerWeek> week(DateTime anyDay) async =>
      PlannerWeek.fromJson((await _api.get('/planner/week', query: {'start': formatDay(anyDay)})).map);

  Future<List<CalendarDay>> calendar(DateTime month) async {
    final key = '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
    final data = (await _api.get('/calendar', query: {'month': key})).map;
    return ((data['days'] as List?) ?? const []).map((e) => CalendarDay.fromJson((e as Map).cast<String, Object?>())).toList();
  }

  Future<Task> createTask(TaskInput input, {required String id}) => onlineOrQueue(
    _sync,
    () async => Task.fromJson((await _api.post('/tasks', body: {'id': id, ...input.toJson()})).map),
    (sync) => sync.enqueue(entity: 'tasks', op: 'create', recordId: id, data: input.toJson()),
  );

  /// Offline only a single occurrence can be edited (series edits need the server).
  Future<Task> updateTask(String id, TaskInput input, {required int baseRevision, EditScope scope = EditScope.single, Task? before}) =>
      onlineOrQueue(
        scope == EditScope.single ? _sync : null,
        () async => Task.fromJson(
          (await _api.patch('/tasks/$id', body: {...input.toJson(), 'base_revision': baseRevision, 'scope': scope.name})).map,
        ),
        (sync) => sync.enqueue(
          entity: 'tasks',
          op: 'update',
          recordId: id,
          data: input.toJson(),
          baseRevision: baseRevision,
          base: before?.syncBase(),
        ),
      );

  Future<void> deleteTask(String id, {required int baseRevision, EditScope scope = EditScope.single}) => onlineOrQueue(
    scope == EditScope.single ? _sync : null,
    () => _api.delete('/tasks/$id', query: {'base_revision': baseRevision, 'scope': scope.name}),
    (sync) => sync.enqueue(entity: 'tasks', op: 'delete', recordId: id, baseRevision: baseRevision),
  );

  Future<Task> setDone(Task task, {required bool done}) => onlineOrQueue(
    _sync,
    () async => Task.fromJson((await _api.post('/tasks/${task.id}/${done ? 'complete' : 'reopen'}')).map),
    (sync) => sync.enqueue(
      entity: 'tasks',
      op: 'update',
      recordId: task.id,
      data: {'status': done ? 'completed' : 'pending'},
      baseRevision: task.revision,
      base: {'status': task.status.wire},
    ),
  );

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
