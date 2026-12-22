import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/database/app_database.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/network/api_exception.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/sync/sync_engine.dart';
import 'package:nova/core/sync/sync_providers.dart';
import 'package:nova/features/money/data/money_models.dart';
import 'package:nova/features/money/data/money_repository.dart';
import 'package:nova/features/planner/data/planner_models.dart';
import 'package:nova/features/planner/data/planner_repository.dart';
import 'package:nova/features/sync/sync_screen.dart';

import '../helpers/fake_backend.dart';
import '../helpers/money_fixture.dart';
import '../helpers/planner_fixture.dart';
import '../helpers/test_app.dart';

/// Server double for /sync/*: applies creates/updates by echoing the record, remembers
/// mutation ids like the real endpoint and serves a change feed.
class SyncServer {
  final applied = <String, Map<String, Object?>>{};
  final seenMutations = <String>{};
  final feed = <String, List<Map<String, Object?>>>{};
  String Function(Map<String, Object?> m)? statusFor;

  Map<String, Handler> get handlers => {
    'POST /sync/push': (o) {
      final mutations = ((o.data as Map)['mutations'] as List).cast<Map<Object?, Object?>>();
      return (
        200,
        ok({
          'results': [
            for (final raw in mutations)
              () {
                final m = raw.cast<String, Object?>();
                final status = statusFor?.call(m) ?? 'applied';
                final replayed = !seenMutations.add(m['id']! as String);
                final record = {'id': m['record_id'], ...(m['data']! as Map).cast<String, Object?>(), 'currency': 'UZS', 'revision': 10};
                if (status == 'applied') applied[m['record_id']! as String] = record;
                return {
                  'id': m['id'],
                  'record_id': m['record_id'],
                  'status': status,
                  if (status == 'applied') 'record': record,
                  if (status == 'conflict') ...{
                    'reason': 'changed',
                    'fields': ['amount'],
                    'server_record': {...record, 'amount': '9000.00', 'revision': 42},
                  },
                  'replayed': ?(replayed ? true : null),
                };
              }(),
          ],
        }),
      );
    },
    'GET /sync/changes': (o) =>
        (200, ok({'changes': feed, 'deleted': <String, Object?>{}, 'next_since': '${feed.length}.1', 'has_more': false})),
  };
}

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late SyncServer server;
  late SyncEngine engine;
  late MoneyRepository money;
  late PlannerRepository planner;

  final input = TxInput(type: TxType.expense, walletId: 'w1', amount: '25000', occurredAt: DateTime(2026, 12, 22, 12));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = SyncServer();
    backend = FakeBackend(server.handlers);
    final api = ApiClient(baseUrl: 'http://api.test', token: () async => 't', locale: () => 'uz', adapter: backend, retryDelays: const []);
    engine = SyncEngine(db, api);
    money = MoneyRepository(api, db, engine);
    planner = PlannerRepository(api, db, engine);
  });
  tearDown(() => db.close());

  test('offline → online: a queued create reaches the server once and lands in the cache', () async {
    backend.offline = true;
    await expectLater(money.createTransaction(input, id: 'tx-1'), throwsA(isA<SavedOffline>()));
    expect(await db.watchOutboxCount().first, 1);

    // Still offline: the run keeps everything.
    expect((await engine.run()).offline, isTrue);
    expect(await db.watchOutboxCount().first, 1);

    backend.offline = false;
    server.feed['tasks'] = [taskJson('t-9', 'Serverdan')];
    final report = await engine.run();
    expect(report.applied, 1);
    expect(report.pulled, 1);
    expect(await db.watchOutboxCount().first, 0);
    expect(server.applied.keys, ['tx-1']);
    final sent = (backend.body('POST /sync/push')['mutations']! as List).single as Map;
    expect(sent['record_id'], 'tx-1');
    expect(sent['op'], 'create');
    expect((sent['data']! as Map)['amount'], '25000');
    expect((await db.records('transactions')).single.id, 'tx-1');
    expect((await db.records('tasks')).single.id, 't-9');
    expect(await db.syncValue(SyncEngine.cursorKey), '1.1');
  });

  test('a lost response is pushed again with the same mutation id', () async {
    backend.offline = true;
    await expectLater(money.createTransaction(input, id: 'tx-2'), throwsA(isA<SavedOffline>()));
    final mutationId = (await db.pendingOutbox()).single.mutationId;

    // The server took it but the answer never arrived.
    backend.offline = false;
    server.seenMutations.add(mutationId);
    backend.offline = true;
    await engine.run();
    backend.offline = false;
    await engine.run();

    final ids = [for (final r in backend.called('POST /sync/push')) (((r.data as Map)['mutations'] as List).single as Map)['id']];
    expect(ids.toSet(), {mutationId}, reason: 'every retry reuses the id, so the server applies it once');
    expect(await db.watchOutboxCount().first, 0);
  });

  test('order is kept: a temporary error stops the batch, later mutations wait', () async {
    backend.offline = true;
    for (final id in ['a', 'b', 'c']) {
      await expectLater(money.createTransaction(input, id: id), throwsA(isA<SavedOffline>()));
    }
    backend.offline = false;
    server.statusFor = (m) => m['record_id'] == 'b' ? 'error' : 'applied';
    final report = await engine.run();
    expect(report.applied, 1);
    expect((await db.pendingOutbox()).map((e) => e.recordId), ['b', 'c']);
    expect(backend.called('GET /sync/changes'), isEmpty, reason: 'no pull while the outbox is stuck');

    server.statusFor = null;
    await engine.run();
    expect(await db.watchOutboxCount().first, 0);
  });

  test('a conflict is kept for the user; keep mine re-sends on top of the server version', () async {
    final before = Transaction.fromJson(txJson('tx-3', amount: '1000.00', revision: 5));
    backend.offline = true;
    await expectLater(money.updateTransaction('tx-3', input, baseRevision: 5, before: before), throwsA(isA<SavedOffline>()));
    final queued = (await db.pendingOutbox()).single;
    expect(queued.baseRevision, 5);
    expect(jsonDecode(queued.base!), containsPair('amount', '1000.00'));

    backend.offline = false;
    server.statusFor = (m) => 'conflict';
    final report = await engine.run();
    expect(report.conflicts, 1);
    final conflict = (await db.watchConflicts().first).single;
    expect(conflict.reason, 'changed');
    expect(jsonDecode(conflict.serverRecord!), containsPair('amount', '9000.00'));
    expect(await db.watchOutboxCount().first, 0);

    server.statusFor = null;
    await engine.keepMine(conflict);
    final retry = (await db.pendingOutbox()).single;
    expect(retry.baseRevision, 42, reason: 'based on the server version the user has seen');
    expect(retry.mutationId, isNot(conflict.mutationId));
    expect(await db.watchConflicts().first, isEmpty);
    await engine.run();
    expect(server.applied['tx-3']?['amount'], '25000');
  });

  test('rejected changes and discard', () async {
    backend.offline = true;
    await expectLater(money.createTransaction(input, id: 'tx-4'), throwsA(isA<SavedOffline>()));
    backend.offline = false;
    server.statusFor = (m) => 'rejected';
    await engine.run();
    final conflict = (await db.watchConflicts().first).single;
    expect(conflict.status, 'rejected');
    await engine.discard(conflict);
    expect(await db.watchConflicts().first, isEmpty);
  });

  test('offline reads come from the synced copy; non-network errors are not hidden', () async {
    server.feed['tasks'] = [
      taskJson('t-1', 'Bugungi', day: DateTime(2026, 12, 22)),
      taskJson('t-2', 'Kechagi', day: DateTime(2026, 12, 21)),
      taskJson('t-3', 'Bajarilgan', day: DateTime(2026, 12, 21), status: 'completed'),
    ];
    server.feed['transactions'] = [txJson('tx-a', occurredAt: '2026-12-20T10:00:00Z'), txJson('tx-b', type: 'income')];
    await engine.run();

    backend.offline = true;
    final day = await planner.day(DateTime(2026, 12, 22));
    expect(day.tasks.map((t) => t.id), ['t-1']);
    expect(day.overdue.map((t) => t.id), ['t-2']);
    final page = await money.transactions(const TxFilter(type: TxType.expense));
    expect(page.items.map((t) => t.id), ['tx-a']);

    backend.offline = false;
    await expectLater(planner.day(DateTime(2026, 12, 22)), throwsA(isA<ApiException>()));
  });

  test('toggling a task offline queues only the status change', () async {
    final task = Task.fromJson(taskJson('t-5', 'Yugurish', revision: 7));
    backend.offline = true;
    await expectLater(planner.setDone(task, done: true), throwsA(isA<SavedOffline>()));
    final queued = (await db.pendingOutbox()).single;
    expect(jsonDecode(queued.data), {'status': 'completed'});
    expect(jsonDecode(queued.base!), {'status': 'pending'});
    expect(queued.baseRevision, 7);
  });

  testWidgets('sync screen shows both versions and resolves a conflict', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final overrides = await testOverrides(token: 't');
    final container = ProviderContainer(
      overrides: [
        ...overrides,
        apiClientProvider.overrideWith(
          (ref) =>
              ApiClient(baseUrl: 'http://api.test', token: () async => 't', locale: () => 'uz', adapter: backend, retryDelays: const []),
        ),
      ],
    );
    addTearDown(container.dispose);
    final testDb = container.read(appDatabaseProvider);
    await testDb.addConflict(
      SyncConflictsCompanion.insert(
        mutationId: 'm-1',
        entity: 'transactions',
        op: 'update',
        recordId: 'tx-9',
        status: 'conflict',
        reason: const Value('changed'),
        fields: const Value('["amount"]'),
        localData: const Value('{"amount":"1500"}'),
        serverRecord: const Value('{"id":"tx-9","amount":"2000.00","revision":12}'),
        createdAt: DateTime.utc(2026, 12, 22),
      ),
    );

    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: themed(const SyncScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Hal qilinishi kerak'), findsOneWidget);
    expect(find.text('Bu yozuv boshqa qurilmada ham o‘zgartirilgan'), findsOneWidget);
    expect(find.textContaining('1500'), findsOneWidget);
    expect(find.textContaining('2000.00'), findsOneWidget);

    await tester.tap(find.text('Meniki qolsin'));
    await tester.pumpAndSettle();
    expect(find.text('Hal qilinishi kerak'), findsNothing);
    final sent = ((backend.body('POST /sync/push')['mutations']! as List).single as Map).cast<String, Object?>();
    expect(sent['base_revision'], 12);
    expect(sent['data'], {'amount': '1500'});
    expect(server.applied['tx-9'], isNotNull);
    expect(find.text('Hammasi sinxronlangan'), findsOneWidget);
  });
}
