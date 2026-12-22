import 'package:flutter/material.dart';

typedef Json = Map<String, Object?>;

DateTime _day(String s) {
  final d = DateTime.parse(s);
  return DateTime(d.year, d.month, d.day);
}

String habitDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class HabitDay {
  const HabitDay({required this.date, required this.count, required this.done, required this.scheduled});

  factory HabitDay.fromJson(Json j) => HabitDay(
    date: _day(j['date']! as String),
    count: (j['count']! as num).toInt(),
    done: j['done']! as bool,
    scheduled: j['scheduled']! as bool,
  );

  final DateTime date;
  final int count;
  final bool done;
  final bool scheduled;

  HabitDay withCount(int count, int target) => HabitDay(date: date, count: count, done: count >= target, scheduled: scheduled);
}

enum HabitFrequency { daily, weekly }

/// GET /habits (docs/API.md §2.12). Streaks and today's state are live (server, user's timezone).
class Habit {
  const Habit({
    required this.id,
    required this.name,
    this.description,
    this.icon,
    this.color,
    this.frequency = HabitFrequency.daily,
    this.weekdays,
    this.targetPerDay = 1,
    this.reminderTime,
    this.isArchived = false,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.today,
    this.completionRate,
    this.days = const [],
    this.revision = 0,
  });

  factory Habit.fromJson(Json j) => Habit(
    id: j['id']! as String,
    name: j['name']! as String,
    description: j['description'] as String?,
    icon: j['icon'] as String?,
    color: j['color'] as String?,
    frequency: HabitFrequency.values.byName((j['frequency'] as String?) ?? 'daily'),
    weekdays: (j['weekdays'] as List?)?.map((e) => (e as num).toInt()).toList(),
    targetPerDay: (j['target_per_day'] as num?)?.toInt() ?? 1,
    reminderTime: j['reminder_time'] as String?,
    isArchived: (j['is_archived'] as bool?) ?? false,
    currentStreak: (j['current_streak'] as num?)?.toInt() ?? 0,
    longestStreak: (j['longest_streak'] as num?)?.toInt() ?? 0,
    today: j['today'] is Map ? HabitDay.fromJson((j['today']! as Map).cast<String, Object?>()) : null,
    completionRate: (j['completion_rate_30d'] as num?)?.toInt(),
    days: ((j['days'] as List?) ?? const []).map((e) => HabitDay.fromJson((e as Map).cast<String, Object?>())).toList(),
    revision: (j['revision'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String name;
  final String? description;
  final String? icon;
  final String? color;
  final HabitFrequency frequency;

  /// ISO weekdays (1 = Monday) for weekly habits.
  final List<int>? weekdays;
  final int targetPerDay;

  /// "HH:MM", the user's local time.
  final String? reminderTime;
  final bool isArchived;
  final int currentStreak;
  final int longestStreak;
  final HabitDay? today;

  /// Percent of scheduled days done in the last 30 days (null: nothing scheduled yet).
  final int? completionRate;
  final List<HabitDay> days;
  final int revision;

  int get todayCount => today?.count ?? 0;
  bool get doneToday => today?.done ?? false;

  /// Optimistic local change of today's count (the server answer replaces it).
  Habit withTodayCount(int count) {
    final t = today;
    return t == null ? this : withDayCount(t.date, count);
  }

  /// Local change of one day's count (optimistic, or a check-in still waiting in the outbox).
  /// Streaks stay as the server last computed them until the next sync.
  Habit withDayCount(DateTime day, int count) {
    HabitDay apply(HabitDay d) => d.date == day ? d.withCount(count, targetPerDay) : d;
    final t = today;
    return _copy(today: t == null ? null : apply(t), days: [for (final d in days) apply(d)]);
  }

  /// A copy saved on an earlier day: "today" moves to [day] (nothing logged yet unless the
  /// week strip already has it), so an offline check-in lands on the right date.
  Habit rolledTo(DateTime day) {
    final t = today;
    if (t == null || t.date == day) return this;
    final known = days.where((d) => d.date == day).firstOrNull;
    final scheduled = frequency == HabitFrequency.daily || (weekdays ?? const []).contains(day.weekday);
    return _copy(
      today: known ?? HabitDay(date: day, count: 0, done: false, scheduled: scheduled),
      days: days,
    );
  }

  Habit _copy({required HabitDay? today, required List<HabitDay> days}) => Habit(
    id: id,
    name: name,
    description: description,
    icon: icon,
    color: color,
    frequency: frequency,
    weekdays: weekdays,
    targetPerDay: targetPerDay,
    reminderTime: reminderTime,
    isArchived: isArchived,
    currentStreak: currentStreak,
    longestStreak: longestStreak,
    today: today,
    completionRate: completionRate,
    days: days,
    revision: revision,
  );
}

class HabitList {
  const HabitList(this.items, {required this.planAllows, this.offline = false});

  final List<Habit> items;

  /// Served from the last copy saved on this device (no connection).
  final bool offline;

  /// false: the plan has no habits (read and delete only).
  final bool planAllows;
}

/// Icon keys stored in `habits.icon`.
const habitIcons = <String, IconData>{
  'check': Icons.check_circle_outline_rounded,
  'water': Icons.water_drop_outlined,
  'book': Icons.menu_book_rounded,
  'run': Icons.directions_run_rounded,
  'walk': Icons.directions_walk_rounded,
  'gym': Icons.fitness_center_rounded,
  'meditate': Icons.self_improvement_rounded,
  'sleep': Icons.bedtime_outlined,
  'food': Icons.restaurant_rounded,
  'language': Icons.translate_rounded,
  'pill': Icons.medication_outlined,
  'pray': Icons.mosque_outlined,
  'money': Icons.savings_outlined,
  'code': Icons.code_rounded,
};

const habitColors = ['#6366F1', '#8B5CF6', '#06B6D4', '#10B981', '#F59E0B', '#F97316', '#EF4444', '#EC4899'];

IconData habitIcon(String? key) => habitIcons[key] ?? Icons.check_circle_outline_rounded;

Color habitColor(String? hex) {
  final h = (hex ?? habitColors.first).replaceFirst('#', '');
  return Color(int.parse(h.length == 6 ? 'FF$h' : h.substring(6) + h.substring(0, 6), radix: 16));
}
