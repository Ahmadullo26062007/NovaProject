import '../../../core/money/money.dart';
import '../../planner/data/planner_models.dart' show parseDay;

typedef Json = Map<String, Object?>;

Json _json(Object? v) => (v as Map).cast<String, Object?>();

enum GoalType { financial, habit, learning, general }

enum GoalStatus { active, completed, archived, cancelled }

enum ProgressMode { amount, milestones, manual }

class GoalPace {
  const GoalPace({required this.daysLeft, required this.overdue, required this.onTrack, this.requiredPerMonth});

  final int daysLeft;
  final bool overdue;
  final bool onTrack;
  final Money? requiredPerMonth;
}

class GoalProgress {
  const GoalProgress({
    required this.percent,
    required this.targetReached,
    this.current,
    this.target,
    this.milestonesTotal = 0,
    this.milestonesDone = 0,
    this.tasksTotal = 0,
    this.tasksDone = 0,
    this.pace,
  });

  factory GoalProgress.fromJson(Json j) {
    final currency = j['currency'] as String?;
    Money? money(Object? v) => v == null || currency == null ? null : Money.parse(v as String, currency);
    final m = j['milestones'] is Map ? _json(j['milestones']) : const <String, Object?>{};
    final t = j['tasks'] is Map ? _json(j['tasks']) : const <String, Object?>{};
    final p = j['pace'] is Map ? _json(j['pace']) : null;
    return GoalProgress(
      percent: (j['percent']! as num).toInt(),
      targetReached: (j['target_reached'] as bool?) ?? false,
      current: money(j['current']),
      target: money(j['target']),
      milestonesTotal: (m['total'] as num?)?.toInt() ?? 0,
      milestonesDone: (m['completed'] as num?)?.toInt() ?? 0,
      tasksTotal: (t['total'] as num?)?.toInt() ?? 0,
      tasksDone: (t['completed'] as num?)?.toInt() ?? 0,
      pace: p == null
          ? null
          : GoalPace(
              daysLeft: (p['days_left']! as num).toInt(),
              overdue: p['overdue'] == true,
              onTrack: p['on_track'] == true,
              requiredPerMonth: money(p['required_per_month']),
            ),
    );
  }

  final int percent;
  final bool targetReached;
  final Money? current;
  final Money? target;
  final int milestonesTotal;
  final int milestonesDone;
  final int tasksTotal;
  final int tasksDone;
  final GoalPace? pace;
}

class Milestone {
  const Milestone({required this.id, required this.title, required this.done, this.targetDate});

  factory Milestone.fromJson(Json j) => Milestone(
    id: j['id']! as String,
    title: j['title']! as String,
    done: j['is_completed'] == true,
    targetDate: j['target_date'] == null ? null : parseDay(j['target_date']! as String),
  );

  final String id;
  final String title;
  final bool done;
  final DateTime? targetDate;

  Milestone toggled() => Milestone(id: id, title: title, done: !done, targetDate: targetDate);
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.mode,
    required this.progress,
    required this.revision,
    this.description,
    this.targetAmount,
    this.currency,
    this.walletId,
    this.manualProgress = 0,
    this.startsOn,
    this.targetDate,
    this.color,
    this.milestones = const [],
  });

  factory Goal.fromJson(Json j) {
    final currency = j['currency'] as String?;
    return Goal(
      id: j['id']! as String,
      title: j['title']! as String,
      description: j['description'] as String?,
      type: GoalType.values.byName((j['type'] as String?) ?? 'general'),
      status: GoalStatus.values.byName((j['status'] as String?) ?? 'active'),
      mode: ProgressMode.values.byName((j['progress_mode'] as String?) ?? 'manual'),
      targetAmount: j['target_amount'] == null || currency == null ? null : Money.parse(j['target_amount']! as String, currency),
      currency: currency,
      walletId: j['wallet_id'] as String?,
      manualProgress: (j['manual_progress'] as num?)?.toInt() ?? 0,
      startsOn: j['starts_on'] == null ? null : parseDay(j['starts_on']! as String),
      targetDate: j['target_date'] == null ? null : parseDay(j['target_date']! as String),
      color: j['color'] as String?,
      progress: GoalProgress.fromJson(_json(j['progress'])),
      milestones: j['milestones'] is List ? (j['milestones']! as List).map((e) => Milestone.fromJson(_json(e))).toList() : const [],
      revision: (j['revision'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String title;
  final String? description;
  final GoalType type;
  final GoalStatus status;
  final ProgressMode mode;
  final Money? targetAmount;
  final String? currency;
  final String? walletId;
  final int manualProgress;
  final DateTime? startsOn;
  final DateTime? targetDate;
  final String? color;
  final GoalProgress progress;
  final List<Milestone> milestones;
  final int revision;

  bool get isActive => status == GoalStatus.active;

  /// The server accepts contributions only for active amount goals with a savings wallet.
  bool get canContribute => isActive && mode == ProgressMode.amount && walletId != null;
}
