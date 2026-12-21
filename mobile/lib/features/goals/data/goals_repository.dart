import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import '../../planner/data/planner_models.dart';
import 'goal_models.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) => GoalsRepository(ref.watch(apiClientProvider)));

/// Body for POST/PATCH /goals.
class GoalInput {
  const GoalInput({
    required this.title,
    required this.type,
    required this.mode,
    this.description,
    this.targetAmount,
    this.currency,
    this.walletId,
    this.manualProgress,
    this.targetDate,
    this.color,
  });

  final String title;
  final GoalType type;
  final ProgressMode mode;
  final String? description;

  /// Decimal string (AmountInputFormatter.toApi) — amount mode only.
  final String? targetAmount;
  final String? currency;
  final String? walletId;
  final int? manualProgress;
  final DateTime? targetDate;
  final String? color;

  Map<String, Object?> toJson() {
    final note = description?.trim();
    final amount = mode == ProgressMode.amount;
    return {
      'title': title.trim(),
      'description': (note == null || note.isEmpty) ? null : note,
      'type': type.name,
      'progress_mode': mode.name,
      if (amount) ...{'target_amount': targetAmount, 'currency': ?currency, 'wallet_id': walletId},
      if (mode == ProgressMode.manual) 'manual_progress': manualProgress ?? 0,
      'target_date': targetDate == null ? null : formatDay(targetDate!),
      'color': color,
    };
  }
}

class GoalsRepository {
  GoalsRepository(this._api);

  final ApiClient _api;
  static const _uuid = Uuid();

  Future<List<Goal>> goals(GoalStatus status) async =>
      (await _api.get('/goals', query: {'filter[status]': status.name, 'per_page': 100})).list.map(Goal.fromJson).toList();

  Future<Goal> goal(String id) async => Goal.fromJson((await _api.get('/goals/$id')).map);

  Future<Goal> create(GoalInput input, {required String id}) async =>
      Goal.fromJson((await _api.post('/goals', body: {'id': id, ...input.toJson()})).map);

  Future<Goal> update(String id, GoalInput input) async => Goal.fromJson((await _api.patch('/goals/$id', body: input.toJson())).map);

  Future<Goal> setStatus(String id, GoalStatus status) async =>
      Goal.fromJson((await _api.patch('/goals/$id', body: {'status': status.name})).map);

  Future<void> delete(String id) => _api.delete('/goals/$id');

  Future<Goal> contribute(String goalId, {required String fromWalletId, required String amount, required String id}) async {
    final data = (await _api.post('/goals/$goalId/contribute', body: {'id': id, 'from_wallet_id': fromWalletId, 'amount': amount})).map;
    return Goal.fromJson((data['goal']! as Map).cast<String, Object?>());
  }

  // ---- milestones
  Future<void> addMilestone(String goalId, String title) =>
      _api.post('/goals/$goalId/milestones', body: {'id': _uuid.v7(), 'title': title.trim()});

  Future<void> setMilestoneDone(String goalId, String id, {required bool done}) =>
      _api.patch('/goals/$goalId/milestones/$id', body: {'is_completed': done});

  Future<void> deleteMilestone(String goalId, String id) => _api.delete('/goals/$goalId/milestones/$id');

  Future<void> reorderMilestones(String goalId, List<String> ids) => _api.put('/goals/$goalId/milestones/reorder', body: {'ids': ids});

  // ---- tasks linked to the goal
  Future<List<Task>> tasks(String goalId) async => (await _api.get(
    '/tasks',
    query: {'filter[goal_id]': goalId, 'per_page': 50},
  )).list.map(Task.fromJson).where((t) => t.status != TaskStatus.cancelled).toList();
}
