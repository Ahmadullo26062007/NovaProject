import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import 'habit_models.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>((ref) => HabitsRepository(ref.watch(apiClientProvider)));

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
  HabitsRepository(this._api);

  final ApiClient _api;

  Future<HabitList> list({bool archived = false}) async {
    final r = await _api.get('/habits', query: {'filter[archived]': archived ? 1 : 0});
    return HabitList(r.list.map((e) => Habit.fromJson(e)).toList(), planAllows: r.meta['plan_allows'] != false);
  }

  Future<Habit> get(String id) async => Habit.fromJson((await _api.get('/habits/$id')).map);

  Future<Habit> create(HabitInput input, {required String id}) async =>
      Habit.fromJson((await _api.post('/habits', body: {'id': id, ...input.toJson()})).map);

  Future<Habit> update(String id, HabitInput input, {required int baseRevision}) async =>
      Habit.fromJson((await _api.patch('/habits/$id', body: {...input.toJson(), 'base_revision': baseRevision})).map);

  Future<Habit> setArchived(String id, {required bool archived}) async =>
      Habit.fromJson((await _api.patch('/habits/$id', body: {'is_archived': archived})).map);

  Future<void> delete(String id) => _api.delete('/habits/$id');

  /// Sets a day's count (absolute: repeating it is harmless). 0 = not done.
  Future<Habit> setCount(String id, DateTime day, int count) async =>
      Habit.fromJson((await _api.put('/habits/$id/logs/${habitDay(day)}', body: {'count': count})).map);
}
