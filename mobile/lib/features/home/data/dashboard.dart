import '../../../core/money/money.dart';
import '../../habits/data/habit_models.dart' show Habit;

typedef Json = Map<String, Object?>;

Json _map(Object? v) => (v as Map).cast<String, Object?>();

List<Json> _list(Object? v) => ((v as List?) ?? const []).map(_map).toList();

/// GET /dashboard (docs/API.md §2.4). Hidden widgets arrive as null.
class Dashboard {
  const Dashboard({
    required this.date,
    required this.partOfDay,
    required this.name,
    required this.currency,
    required this.widgets,
    this.balance,
    this.month,
    this.tasks,
    this.payments,
    this.goals,
    this.habits,
    this.insights,
  });

  factory Dashboard.fromJson(Json j) {
    final greeting = _map(j['greeting']);
    return Dashboard(
      date: DateTime.parse(j['date']! as String),
      partOfDay: greeting['part_of_day']! as String,
      name: (greeting['name'] as String?) ?? '',
      currency: j['currency']! as String,
      widgets: _list(j['widgets']).map(WidgetSetting.fromJson).toList(),
      balance: j['balance'] == null ? null : BalanceInfo.fromJson(_map(j['balance'])),
      month: j['month_summary'] == null ? null : MonthSummary.fromJson(_map(j['month_summary'])),
      tasks: j['today_tasks'] == null ? null : TodayTasks.fromJson(_map(j['today_tasks'])),
      payments: j['upcoming_payments'] == null ? null : _list(j['upcoming_payments']).map(Payment.fromJson).toList(),
      goals: j['goals'] == null ? null : _list(j['goals']).map(GoalSummary.fromJson).toList(),
      habits: j['habits'] == null ? null : HabitsSummary.fromJson(_map(j['habits'])),
      insights: j['insights'] == null ? null : _list(j['insights']).map(Insight.fromJson).toList(),
    );
  }

  final DateTime date;
  final String partOfDay;
  final String name;
  final String currency;
  final List<WidgetSetting> widgets;
  final BalanceInfo? balance;
  final MonthSummary? month;
  final TodayTasks? tasks;
  final List<Payment>? payments;
  final List<GoalSummary>? goals;

  /// Null when hidden or when the plan has no habits.
  final HabitsSummary? habits;
  final List<Insight>? insights;

  Dashboard copyWith({TodayTasks? tasks}) => Dashboard(
    date: date,
    partOfDay: partOfDay,
    name: name,
    currency: currency,
    widgets: widgets,
    balance: balance,
    month: month,
    tasks: tasks ?? this.tasks,
    payments: payments,
    goals: goals,
    habits: habits,
    insights: insights,
  );
}

class WidgetSetting {
  const WidgetSetting({required this.key, required this.visible, required this.order});

  factory WidgetSetting.fromJson(Json j) =>
      WidgetSetting(key: j['key']! as String, visible: j['visible']! as bool, order: (j['order']! as num).toInt());

  final String key;
  final bool visible;
  final int order;

  WidgetSetting copyWith({bool? visible, int? order}) =>
      WidgetSetting(key: key, visible: visible ?? this.visible, order: order ?? this.order);

  Json toJson() => {'key': key, 'visible': visible, 'order': order};
}

class BalanceInfo {
  const BalanceInfo({required this.total, required this.others, required this.walletsCount});

  factory BalanceInfo.fromJson(Json j) => BalanceInfo(
    total: Money.parse(j['total']! as String, j['currency']! as String),
    others: _list(j['other_currencies']).map((o) => Money.parse(o['total']! as String, o['currency']! as String)).toList(),
    walletsCount: (j['wallets_count']! as num).toInt(),
  );

  final Money total;
  final List<Money> others;
  final int walletsCount;
}

class MonthSummary {
  const MonthSummary({required this.income, required this.expense, required this.net, this.expenseChangeBp});

  factory MonthSummary.fromJson(Json j) {
    final c = j['currency']! as String;
    return MonthSummary(
      income: Money.parse(j['income']! as String, c),
      expense: Money.parse(j['expense']! as String, c),
      net: Money.parse(j['net']! as String, c),
      expenseChangeBp: (j['expense_change_bp'] as num?)?.toInt(),
    );
  }

  final Money income;
  final Money expense;
  final Money net;

  /// Basis points vs the same span of last month; null = nothing to compare.
  final int? expenseChangeBp;
}

class TaskItem {
  const TaskItem({required this.id, required this.title, required this.status, required this.priority, this.dueAt, this.allDay = true});

  factory TaskItem.fromJson(Json j) => TaskItem(
    id: j['id']! as String,
    title: j['title']! as String,
    status: j['status']! as String,
    priority: (j['priority'] as String?) ?? 'medium',
    dueAt: j['due_at'] == null ? null : DateTime.parse(j['due_at']! as String),
    allDay: (j['all_day'] as bool?) ?? true,
  );

  final String id;
  final String title;
  final String status;
  final String priority;
  final DateTime? dueAt;
  final bool allDay;

  bool get done => status == 'completed';

  TaskItem withStatus(String value) => TaskItem(id: id, title: title, status: value, priority: priority, dueAt: dueAt, allDay: allDay);
}

class TodayTasks {
  const TodayTasks({required this.total, required this.completed, required this.overdueCount, required this.items});

  factory TodayTasks.fromJson(Json j) => TodayTasks(
    total: (j['total']! as num).toInt(),
    completed: (j['completed']! as num).toInt(),
    overdueCount: (j['overdue_count']! as num).toInt(),
    items: _list(j['items']).map(TaskItem.fromJson).toList(),
  );

  final int total;
  final int completed;
  final int overdueCount;
  final List<TaskItem> items;

  /// Local toggle (optimistic UI); counts follow the item.
  TodayTasks toggle(String id) {
    final target = items.where((t) => t.id == id).firstOrNull;
    if (target == null) return this;
    return TodayTasks(
      total: total,
      completed: completed + (target.done ? -1 : 1),
      overdueCount: overdueCount,
      items: [for (final t in items) t.id == id ? t.withStatus(t.done ? 'pending' : 'completed') : t],
    );
  }
}

class Payment {
  const Payment({required this.date, required this.kind, required this.type, required this.title, required this.amount});

  factory Payment.fromJson(Json j) => Payment(
    date: DateTime.parse(j['date']! as String),
    kind: j['kind']! as String,
    type: j['type']! as String,
    title: (j['title'] as String?) ?? '',
    amount: Money.parse(j['amount']! as String, j['currency']! as String),
  );

  final DateTime date;
  final String kind;
  final String type;
  final String title;
  final Money amount;

  bool get isIncome => type == 'income';
}

class GoalSummary {
  const GoalSummary({required this.id, required this.title, required this.percent, this.targetDate, this.current, this.target, this.color});

  factory GoalSummary.fromJson(Json j) {
    final p = _map(j['progress']);
    final currency = p['currency'] as String?;
    return GoalSummary(
      id: j['id']! as String,
      title: j['title']! as String,
      percent: (p['percent']! as num).toInt(),
      targetDate: j['target_date'] == null ? null : DateTime.parse(j['target_date']! as String),
      current: currency == null || p['current'] == null ? null : Money.parse(p['current']! as String, currency),
      target: currency == null || p['target'] == null ? null : Money.parse(p['target']! as String, currency),
      color: j['color'] as String?,
    );
  }

  final String id;
  final String title;
  final int percent;
  final DateTime? targetDate;
  final Money? current;
  final Money? target;
  final String? color;
}

class Insight {
  const Insight({required this.type, required this.severity, required this.text});

  factory Insight.fromJson(Json j) =>
      Insight(type: j['type']! as String, severity: (j['severity'] as String?) ?? 'warning', text: j['text']! as String);

  final String type;
  final String severity;
  final String text;

  bool get critical => severity == 'critical';
}

class HabitsSummary {
  const HabitsSummary({
    required this.total,
    required this.scheduledToday,
    required this.doneToday,
    required this.bestStreak,
    required this.items,
  });

  factory HabitsSummary.fromJson(Json j) => HabitsSummary(
    total: (j['total']! as num).toInt(),
    scheduledToday: (j['scheduled_today']! as num).toInt(),
    doneToday: (j['done_today']! as num).toInt(),
    bestStreak: (j['best_streak']! as num).toInt(),
    items: _list(j['items']).map(Habit.fromJson).toList(),
  );

  final int total;
  final int scheduledToday;
  final int doneToday;
  final int bestStreak;

  /// Today's habits (name, icon, color, today's count, streak).
  final List<Habit> items;
}
