import '../../../core/money/money.dart';

typedef Json = Map<String, Object?>;

Json _json(Object? v) => (v as Map).cast<String, Object?>();
List<Json> _list(Object? v) => v is List ? v.map(_json).toList() : const [];

/// "2026-12-21" ↔ DateTime (local midnight). Planner days are calendar dates, never instants.
DateTime parseDay(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String formatDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

String _two(int v) => v.toString().padLeft(2, '0');

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

enum TaskPriority { low, medium, high, urgent }

enum TaskStatus {
  pending('pending'),
  inProgress('in_progress'),
  completed('completed'),
  cancelled('cancelled');

  const TaskStatus(this.wire);

  /// Name in the API.
  final String wire;
}

TaskStatus _status(String s) => switch (s) {
  'in_progress' => TaskStatus.inProgress,
  'completed' => TaskStatus.completed,
  'cancelled' => TaskStatus.cancelled,
  _ => TaskStatus.pending,
};

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
    required this.revision,
    this.description,
    this.scheduledFor,
    this.dueAt,
    this.allDay = true,
    this.goalId,
    this.recurrenceRule,
    this.recurrenceParentId,
    this.source = 'manual',
  });

  factory Task.fromJson(Json j) => Task(
    id: j['id']! as String,
    title: j['title']! as String,
    description: j['description'] as String?,
    status: _status(j['status']! as String),
    priority: TaskPriority.values.byName((j['priority'] as String?) ?? 'medium'),
    scheduledFor: j['scheduled_for'] == null ? null : parseDay(j['scheduled_for']! as String),
    dueAt: j['due_at'] == null ? null : DateTime.parse(j['due_at']! as String).toLocal(),
    allDay: (j['all_day'] as bool?) ?? true,
    goalId: j['goal_id'] as String?,
    recurrenceRule: j['recurrence_rule'] as String?,
    recurrenceParentId: j['recurrence_parent_id'] as String?,
    source: (j['source'] as String?) ?? 'manual',
    revision: (j['revision'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? scheduledFor;

  /// Local time (converted from the API's UTC).
  final DateTime? dueAt;
  final bool allDay;
  final String? goalId;
  final String? recurrenceRule;
  final String? recurrenceParentId;
  final String source;
  final int revision;

  bool get done => status == TaskStatus.completed;

  /// The editable fields as the API returned them: the starting point of an offline edit,
  /// so the server can merge it field by field (docs/DEVELOPMENT.md §8.3).
  Map<String, Object?> syncBase() => {
    'title': title,
    'description': description,
    'priority': priority.name,
    'scheduled_for': scheduledFor == null ? null : formatDay(scheduledFor!),
    'due_at': dueAt?.toUtc().toIso8601String(),
    'all_day': allDay,
    'goal_id': goalId,
    'recurrence_rule': recurrenceRule,
    'status': status.wire,
  };
  bool get isSeriesMaster => recurrenceRule != null && recurrenceParentId == null;
  bool get isOccurrence => recurrenceParentId != null;
  bool get isRecurring => recurrenceRule != null || recurrenceParentId != null;

  /// The calendar day the task belongs to (server rule: scheduled_for, else the local date of due_at).
  DateTime? get day => scheduledFor ?? (dueAt == null ? null : dayOnly(dueAt!));

  /// Time of day, only when the task is not all-day.
  DateTime? get time => !allDay ? dueAt : null;

  Task withStatus(TaskStatus value) => Task(
    id: id,
    title: title,
    description: description,
    status: value,
    priority: priority,
    scheduledFor: scheduledFor,
    dueAt: dueAt,
    allDay: allDay,
    goalId: goalId,
    recurrenceRule: recurrenceRule,
    recurrenceParentId: recurrenceParentId,
    source: source,
    revision: revision,
  );
}

class PlannedPayment {
  const PlannedPayment({required this.kind, required this.id, required this.isIncome, required this.title, required this.amount});

  factory PlannedPayment.fromJson(Json j) => PlannedPayment(
    kind: j['kind']! as String,
    id: j['id']! as String,
    isIncome: j['type'] == 'income',
    title: (j['title'] as String?) ?? '',
    amount: Money.parse(j['amount']! as String, j['currency']! as String),
  );

  final String kind;
  final String id;
  final bool isIncome;
  final String title;
  final Money amount;
}

class PlannerDay {
  const PlannerDay({required this.date, required this.tasks, this.overdue = const [], this.payments = const []});

  factory PlannerDay.fromJson(Json j) => PlannerDay(
    date: parseDay(j['date']! as String),
    tasks: _list(j['tasks']).map(Task.fromJson).toList(),
    overdue: _list(j['overdue']).map(Task.fromJson).toList(),
    payments: _list(j['payments']).map(PlannedPayment.fromJson).toList(),
  );

  final DateTime date;
  final List<Task> tasks;
  final List<Task> overdue;
  final List<PlannedPayment> payments;

  int get total => tasks.length;
  int get completed => tasks.where((t) => t.done).length;
  bool get isEmpty => tasks.isEmpty && overdue.isEmpty && payments.isEmpty;

  /// Optimistic status change; the task may sit in either list.
  PlannerDay replace(Task task) => PlannerDay(
    date: date,
    tasks: [for (final t in tasks) t.id == task.id ? task : t],
    overdue: [for (final t in overdue) t.id == task.id ? task : t],
    payments: payments,
  );
}

class PlannerWeek {
  const PlannerWeek({required this.start, required this.end, required this.days});

  factory PlannerWeek.fromJson(Json j) => PlannerWeek(
    start: parseDay(j['start']! as String),
    end: parseDay(j['end']! as String),
    days: _list(j['days']).map(PlannerDay.fromJson).toList(),
  );

  final DateTime start;
  final DateTime end;
  final List<PlannerDay> days;

  PlannerWeek replace(Task task) => PlannerWeek(start: start, end: end, days: [for (final d in days) d.replace(task)]);
}

class CalendarDay {
  const CalendarDay({required this.date, required this.tasks, required this.completed, required this.payments});

  factory CalendarDay.fromJson(Json j) => CalendarDay(
    date: parseDay(j['date']! as String),
    tasks: (j['tasks']! as num).toInt(),
    completed: (j['completed']! as num).toInt(),
    payments: (j['payments']! as num).toInt(),
  );

  final DateTime date;
  final int tasks;
  final int completed;
  final int payments;
}

class Reminder {
  const Reminder({required this.id, required this.remindAt, required this.status});

  factory Reminder.fromJson(Json j) =>
      Reminder(id: j['id']! as String, remindAt: DateTime.parse(j['remind_at']! as String).toLocal(), status: j['status']! as String);

  final String id;
  final DateTime remindAt;
  final String status;
}

class GoalOption {
  const GoalOption(this.id, this.title);

  final String id;
  final String title;
}

// ───────────── Recurrence (RRULE subset the server accepts)

enum RepeatFreq { none, daily, weekly, monthly }

const weekdayCodes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

class Repeat {
  const Repeat(this.freq, {this.weekdays = const {}, this.extra = const []});

  /// Reads the canonical form the server stores (e.g. FREQ=WEEKLY;BYDAY=MO,WE).
  /// Parts the form does not edit (INTERVAL, UNTIL, COUNT) are kept in [extra].
  factory Repeat.parse(String? rule) {
    if (rule == null || rule.isEmpty) return const Repeat(RepeatFreq.none);
    final parts = {
      for (final p in rule.split(';'))
        if (p.contains('=')) p.split('=')[0].toUpperCase(): p.split('=')[1].toUpperCase(),
    };
    final freq = switch (parts['FREQ']) {
      'DAILY' => RepeatFreq.daily,
      'WEEKLY' => RepeatFreq.weekly,
      'MONTHLY' => RepeatFreq.monthly,
      _ => RepeatFreq.none,
    };
    final days = (parts['BYDAY'] ?? '').split(',').map(weekdayCodes.indexOf).where((i) => i >= 0).map((i) => i + 1).toSet();
    final extra = [
      for (final k in ['INTERVAL', 'UNTIL', 'COUNT'])
        if (parts[k] != null) '$k=${parts[k]}',
    ];
    return Repeat(freq, weekdays: days, extra: extra);
  }

  final RepeatFreq freq;

  /// DateTime.weekday values (1 = Monday).
  final Set<int> weekdays;
  final List<String> extra;

  /// RRULE for [start]; weekly without chosen days repeats on the start's weekday.
  String? toRule(DateTime start) {
    final base = switch (freq) {
      RepeatFreq.none => null,
      RepeatFreq.daily => 'FREQ=DAILY',
      RepeatFreq.weekly =>
        'FREQ=WEEKLY;BYDAY=${((weekdays.isEmpty ? {start.weekday} : weekdays).toList()..sort()).map((d) => weekdayCodes[d - 1]).join(',')}',
      RepeatFreq.monthly => 'FREQ=MONTHLY;BYMONTHDAY=${start.day}',
    };
    if (base == null) return null;
    return [base, ...extra].join(';');
  }
}
