import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/sync/sync_providers.dart';
import 'habit_models.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => HabitsRepository(ref.watch(apiClientProvider), ref.watch(appDatabaseProvider), ref.watch(syncEngineProvider)),
);

final habitsProvider = FutureProvider.autoDispose.family<HabitList, bool>(
  (ref, archived) => ref.watch(habitsRepositoryProvider).list(archived: archived),
);

final habitProvider = FutureProvider.autoDispose.family<Habit, String>((ref, id) => ref.watch(habitsRepositoryProvider).get(id));

class HabitInput {
  const HabitInput({
    required this.name,
    this.description,
    this.icon,
    this.color,
    this.frequency = HabitFrequency.daily,
    this.weekdays = const [],
    this.targetPerDay = 1,
    this.reminderTime,
  });

  final String name;
  final String? description;
  final String? icon;
  final String? color;
  final HabitFrequency frequency;
  final List<int> weekdays;
  final int targetPerDay;
  final String? reminderTime;

  Map<String, Object?> toJson() {
    final note = description?.trim();
    return {
      'name': name.trim(),
      'description': (note == null || note.isEmpty) ? null : note,
      'icon': icon,
      'color': color,
      'frequency': frequency.name,
      'weekdays': frequency == HabitFrequency.weekly ? ([...weekdays]..sort()) : null,
      'target_per_day': targetPerDay,
      'reminder_time': reminderTime,
    };
  }
}

class HabitsRepository {
  HabitsRepository(this._api, [this._db, this._sync]);

  final ApiClient _api;
  final AppDatabase? _db;
  final SyncEngine? _sync;

  /// The habits screen needs today's state and the week strip, which the server computes; the
  /// last answer is kept on the device so check-ins keep working without a connection.
  static String snapshotKey(bool archived) => 'habits_snapshot_${archived ? 'archived' : 'active'}';

  Future<HabitList> list({bool archived = false}) async {
    try {
      final r = await _api.get('/habits', query: {'filter[archived]': archived ? 1 : 0});
      final allows = r.meta['plan_allows'] != false;
      await _db?.setSyncValue(snapshotKey(archived), jsonEncode({'items': r.list, 'plan_allows': allows}));
      return HabitList(r.list.map((e) => Habit.fromJson(e)).toList(), planAllows: allows);
    } on ApiException catch (e) {
      final cached = e.kind == ApiErrorKind.network ? await _snapshot(archived) : null;
      if (cached == null) rethrow;
      return cached;
    }
  }

  Future<Habit> get(String id) async {
    try {
      return Habit.fromJson((await _api.get('/habits/$id')).map);
    } on ApiException catch (e) {
      if (e.kind != ApiErrorKind.network) rethrow;
      for (final archived in [false, true]) {
        final hit = (await _snapshot(archived))?.items.where((h) => h.id == id).firstOrNull;
        if (hit != null) return hit;
      }
      rethrow;
    }
  }

  /// Saved list with check-ins still waiting in the outbox applied on top (in push order).
  Future<HabitList?> _snapshot(bool archived) async {
    final raw = await _db?.syncValue(snapshotKey(archived));
    if (raw == null) return null;
    final json = (jsonDecode(raw) as Map).cast<String, Object?>();
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final byId = {
      for (final e in (json['items']! as List).cast<Map<Object?, Object?>>())
        e['id']! as String: Habit.fromJson(e.cast<String, Object?>()).rolledTo(today),
    };
    for (final m in await _db!.pendingOutbox(limit: 1000)) {
      final habit = byId[m.recordId];
      if (m.entity != 'habit_logs' || habit == null) continue;
      final data = (jsonDecode(m.data) as Map).cast<String, Object?>();
      byId[m.recordId] = habit.withDayCount(DateTime.parse(data['date']! as String), (data['count']! as num).toInt());
    }
    return HabitList(byId.values.toList(), planAllows: json['plan_allows'] != false, offline: true);
  }

  Future<Habit> create(HabitInput input, {required String id}) async =>
      Habit.fromJson((await _api.post('/habits', body: {'id': id, ...input.toJson()})).map);

  Future<Habit> update(String id, HabitInput input, {required int baseRevision}) async =>
      Habit.fromJson((await _api.patch('/habits/$id', body: {...input.toJson(), 'base_revision': baseRevision})).map);

  Future<Habit> setArchived(String id, {required bool archived}) async =>
      Habit.fromJson((await _api.patch('/habits/$id', body: {'is_archived': archived})).map);

  Future<void> delete(String id) => _api.delete('/habits/$id');

  /// Sets a day's count (absolute: repeating it is harmless). 0 = not done. Without a
  /// connection it is queued and pushed later ([SavedOffline]); the last value pushed wins.
  Future<Habit> setCount(String id, DateTime day, int count) => onlineOrQueue(
    _sync,
    () async => Habit.fromJson((await _api.put('/habits/$id/logs/${habitDay(day)}', body: {'count': count})).map),
    (sync) => sync.enqueue(entity: 'habit_logs', op: 'update', recordId: id, data: {'date': habitDay(day), 'count': count}),
  );
}
