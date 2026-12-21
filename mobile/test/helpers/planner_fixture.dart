import 'package:nova/features/planner/data/planner_models.dart';

import 'fake_backend.dart';

DateTime get today => dayOnly(DateTime.now());

Map<String, Object?> taskJson(
  String id,
  String title, {
  DateTime? day,
  DateTime? dueAt,
  String status = 'pending',
  String priority = 'medium',
  String? rule,
  String? parent,
  int revision = 2,
  String? goalId,
}) => {
  'id': id,
  'title': title,
  'description': null,
  'status': status,
  'priority': priority,
  'scheduled_for': formatDay(day ?? today),
  'due_at': dueAt?.toUtc().toIso8601String(),
  'all_day': dueAt == null,
  'completed_at': null,
  'goal_id': goalId,
  'recurrence_rule': rule,
  'recurrence_parent_id': parent,
  'is_recurring': rule != null || parent != null,
  'sort_order': 0,
  'source': parent == null ? 'manual' : 'recurring',
  'revision': revision,
};

Map<String, Object?> dayJson(
  DateTime day,
  List<Map<String, Object?>> tasks, {
  List<Map<String, Object?>> overdue = const [],
  List<Map<String, Object?>> payments = const [],
}) => ok({
  'date': formatDay(day),
  'tasks': tasks,
  'overdue': overdue,
  'payments': payments,
  'summary': {'total': tasks.length, 'completed': tasks.where((t) => t['status'] == 'completed').length},
});

Map<String, Object?> plannerFallback(String path) => switch (path) {
  '/planner/week' => ok({
    'start': formatDay(today),
    'end': formatDay(today.add(const Duration(days: 6))),
    'days': [
      for (var i = 0; i < 7; i++) {'date': formatDay(today.add(Duration(days: i))), 'tasks': <Object>[], 'payments': <Object>[]},
    ],
  }),
  '/calendar' => ok({'month': '', 'days': <Object>[]}),
  '/planner/day' => dayJson(today, const []),
  _ => ok(<Object>[], {
    'pagination': {'next_cursor': null},
  }),
};
