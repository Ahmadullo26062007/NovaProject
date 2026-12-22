import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/database/app_database.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/network/api_exception.dart';
import 'package:nova/core/sync/sync_engine.dart';
import 'package:nova/features/habits/data/habits_repository.dart';

import '../helpers/fake_backend.dart';
import 'habits_test.dart' show habitJson;
import 'sync_test.dart' show SyncServer;

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late SyncEngine engine;
  late HabitsRepository habits;
  var list = <Map<String, Object?>>[];

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    list = [habitJson('h1', 'Kitob o‘qish', streak: 2), habitJson('h2', 'Suv ichish', target: 3, count: 1)];
    backend = FakeBackend({
      ...SyncServer().handlers,
      'GET /habits': (_) => (200, ok(list, {'plan_allows': true})),
    });
    final api = ApiClient(baseUrl: 'http://api.test', token: () async => 't', locale: () => 'uz', adapter: backend, retryDelays: const []);
    engine = SyncEngine(db, api);
    habits = HabitsRepository(api, db, engine);
  });
  tearDown(() => db.close());

  // habitJson's "today" is 2026-12-23.
  Future<T> on<T>(int day, Future<T> Function() body) => withClock(Clock.fixed(DateTime(2026, 12, day, 9)), body);

  test(
    'offline: last list is served with queued check-ins on top, then pushed in order',
    () => on(23, () async {
      expect((await habits.list()).offline, isFalse); // saves the copy

      backend.offline = true;
      final day = DateTime(2026, 12, 23);
      await expectLater(habits.setCount('h1', day, 1), throwsA(isA<SavedOffline>()));
      await expectLater(habits.setCount('h2', day, 2), throwsA(isA<SavedOffline>()));
      await expectLater(habits.setCount('h2', day, 3), throwsA(isA<SavedOffline>()));

      final offline = await habits.list();
      expect(offline.offline, isTrue);
      expect(offline.planAllows, isTrue);
      final byId = {for (final h in offline.items) h.id: h};
      expect(byId['h1']!.doneToday, isTrue);
      expect(byId['h2']!.todayCount, 3, reason: 'the last queued value wins');
      expect(byId['h2']!.doneToday, isTrue);
      expect(byId['h2']!.days.last.count, 3, reason: 'the week strip follows');
      expect((await habits.get('h1')).doneToday, isTrue);

      backend.offline = false;
      final report = await engine.run();
      expect(report.applied, 3);
      final sent = ((backend.body('POST /sync/push')['mutations']! as List).cast<Map<Object?, Object?>>());
      expect(
        [for (final m in sent) '${m['entity']} ${m['op']} ${m['record_id']} ${jsonEncode(m['data'])}'],
        [
          'habit_logs update h1 {"date":"2026-12-23","count":1}',
          'habit_logs update h2 {"date":"2026-12-23","count":2}',
          'habit_logs update h2 {"date":"2026-12-23","count":3}',
        ],
      );
      expect(await db.watchOutboxCount().first, 0);
    }),
  );

  test(
    'a copy from yesterday moves "today" to the device date',
    () => on(24, () async {
      list = [habitJson('h1', 'Kitob o‘qish', count: 1), habitJson('h3', 'Sport', scheduled: false)];
      await habits.list();
      backend.offline = true;

      final items = {for (final h in (await habits.list()).items) h.id: h};
      expect(items['h1']!.today!.date, DateTime(2026, 12, 24));
      expect(items['h1']!.todayCount, 0, reason: 'yesterday\'s check-in is not today\'s');
      expect(items['h1']!.today!.scheduled, isTrue);
      expect(items['h3']!.today!.scheduled, isFalse, reason: 'weekly on Mon/Fri; the 24th is a Thursday');

      await expectLater(habits.setCount('h1', items['h1']!.today!.date, 1), throwsA(isA<SavedOffline>()));
      final queued = (await db.pendingOutbox()).single;
      expect(jsonDecode(queued.data), {'date': '2026-12-24', 'count': 1});
    }),
  );

  test(
    'no saved copy or a server error: the error is shown, nothing is invented',
    () => on(23, () async {
      backend.offline = true;
      await expectLater(habits.list(), throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.network)));

      backend
        ..offline = false
        ..handlers['GET /habits'] = (_) => (500, apiError('SERVER_ERROR'));
      await expectLater(habits.list(), throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server)));
    }),
  );
}
