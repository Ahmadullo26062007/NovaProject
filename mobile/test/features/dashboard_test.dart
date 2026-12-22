import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/home/home_screen.dart';
import 'package:nova/features/home/widgets/dashboard_cards.dart';

import '../helpers/dashboard_fixture.dart';
import '../helpers/test_app.dart';

class Backend implements HttpClientAdapter {
  Backend(this.dashboard);

  Map<String, Object?> dashboard;
  final calls = <String>[];
  final bodies = <String, Object?>{};
  bool failTasks = false;
  bool failDashboard = false;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final key = '${o.method} ${o.path}';
    calls.add(key);
    bodies[key] = o.data;
    final (int status, Object body) = switch (key) {
      'GET /dashboard' when failDashboard => (
        503,
        {
          'success': false,
          'error': {'code': 'SERVICE_UNAVAILABLE', 'message': 'x'},
        },
      ),
      'GET /dashboard' => (200, {'success': true, 'data': dashboard}),
      'PATCH /settings' => (200, {'success': true, 'data': {}}),
      _ when o.path.startsWith('/tasks/') && failTasks => (
        404,
        {
          'success': false,
          'error': {'code': 'NOT_FOUND', 'message': 'x'},
        },
      ),
      _ when o.path.startsWith('/tasks/') => (200, {'success': true, 'data': {}}),
      _ => (
        404,
        {
          'success': false,
          'error': {'code': 'NOT_FOUND', 'message': 'x'},
        },
      ),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<Backend> pumpHome(WidgetTester tester, Map<String, Object?> dashboard) async {
  tester.view.physicalSize = const Size(420, 2200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = Backend(dashboard);
  final tokens = InMemoryTokenStorage('1|t');
  await tester.pumpWidget(
    themed(
      const HomeScreen(),
      overrides: [
        ...await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz'}),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: backend, retryDelays: const []),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

double top(WidgetTester tester, Type type) => tester.getTopLeft(find.byType(type)).dy;

void main() {
  const nb = '\u00A0';

  group('golden', () {
    setUpAll(loadNovaFonts);

    testWidgets('dashboard light', (tester) async {
      await pumpHome(tester, dashboardJson());
      tester.view.physicalSize = const Size(390, 1500);
      await tester.pumpAndSettle();
      await expectLater(find.byType(HomeScreen), matchesGoldenFile('goldens/dashboard.png'));
    });
  });

  testWidgets('renders every visible block in the saved order', (tester) async {
    await pumpHome(tester, dashboardJson());

    expect(find.text('Xayrli kun, Demo'), findsOneWidget);
    expect(find.text('20${nb}111${nb}000${nb}so‘m'), findsOneWidget);
    expect(find.text('500,00$nb\$'), findsOneWidget);
    expect(find.text('3 ta hamyon'), findsOneWidget);
    expect(find.text('O‘tgan oyning shu davriga qaraganda 24,9$nb% kam'), findsOneWidget);
    expect(find.text('1/3 bajarildi'), findsOneWidget);
    expect(find.text('2 ta muddati o‘tgan'), findsOneWidget);
    expect(find.text('Bugun'), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    expect(find.text('«Oziq-ovqat» byudjeti oshib ketdi (104%).'), findsOneWidget);

    expect(top(tester, BalanceCard), lessThan(top(tester, MonthSummaryCard)));
    expect(top(tester, MonthSummaryCard), lessThan(top(tester, TodayTasksCard)));
    expect(top(tester, GoalsCard), lessThan(top(tester, InsightsCard)));
  });

  testWidgets('hidden blocks are skipped, order follows settings, empty insights take no space', (tester) async {
    final json = dashboardJson(
      insights: const [],
      widgets: const [
        {'key': 'goals', 'visible': true, 'order': 1},
        {'key': 'month_summary', 'visible': true, 'order': 2},
        {'key': 'balance', 'visible': false, 'order': 3},
        {'key': 'insights', 'visible': true, 'order': 4},
      ],
    )..['balance'] = null;
    await pumpHome(tester, json);

    expect(find.byType(BalanceCard), findsNothing);
    expect(find.byType(InsightsCard), findsNothing);
    expect(find.byType(TodayTasksCard), findsNothing);
    expect(top(tester, GoalsCard), lessThan(top(tester, MonthSummaryCard)));
  });

  testWidgets('ticking a task updates at once and calls the API', (tester) async {
    final backend = await pumpHome(tester, dashboardJson());

    await tester.tap(find.text('Hisobotni topshirish'));
    await tester.pump();
    expect(find.text('2/3 bajarildi'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(backend.calls, contains('POST /tasks/t1/complete'));

    await tester.tap(find.text('Sport'));
    await tester.pumpAndSettle();
    expect(backend.calls, contains('POST /tasks/t3/reopen'));
    expect(find.text('1/3 bajarildi'), findsOneWidget);
  });

  testWidgets('a failed task update is rolled back with a message', (tester) async {
    final backend = await pumpHome(tester, dashboardJson());
    backend.failTasks = true;

    await tester.tap(find.text('Hisobotni topshirish'));
    await tester.pumpAndSettle();

    expect(find.text('1/3 bajarildi'), findsOneWidget);
    expect(find.text('Vazifani yangilab bo‘lmadi'), findsOneWidget);
  });

  testWidgets('customize: switch a block off and save — every block incl. habits is listed', (tester) async {
    final backend = await pumpHome(tester, dashboardJson());

    await tester.tap(find.byTooltip('Dashboardni sozlash'));
    await tester.pumpAndSettle();
    expect(find.text('Odatlar'), findsOneWidget); // available since stage 18
    await tester.tap(find.byType(Switch).at(1)); // month summary
    await tester.pump();
    backend.dashboard = dashboardJson()..['month_summary'] = null;
    (backend.dashboard['widgets']! as List<Object?>)[1] = {'key': 'month_summary', 'visible': false, 'order': 2};
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final sent = ((backend.bodies['PATCH /settings']! as Map)['dashboard_widgets']! as List).cast<Map<String, Object?>>();
    expect(sent.map((w) => w['key']), ['balance', 'month_summary', 'today_tasks', 'upcoming_payments', 'goals', 'habits', 'insights']);
    expect(sent[1]['visible'], isFalse);
    expect(sent.map((w) => w['order']), [1, 2, 3, 4, 5, 6, 7]);
    expect(find.byType(MonthSummaryCard), findsNothing);
  });

  testWidgets('server error shows a retry that recovers', (tester) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1;
    final backend = Backend(dashboardJson())..failDashboard = true;
    final tokens = InMemoryTokenStorage('1|t');
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themed(
        const HomeScreen(),
        overrides: [
          ...await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz'}),
          apiClientProvider.overrideWith(
            (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: backend, retryDelays: const []),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Serverda muammo yuz berdi. Birozdan keyin qayta urinib ko‘ring.'), findsOneWidget);

    backend.failDashboard = false;
    await tester.tap(find.text('Qayta urinish'));
    await tester.pumpAndSettle();
    expect(find.byType(BalanceCard), findsOneWidget);
  });
}
