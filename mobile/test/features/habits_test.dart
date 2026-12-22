import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/habits/habit_detail_screen.dart';
import 'package:nova/features/habits/habits_screen.dart';

import '../helpers/fake_backend.dart';
import '../helpers/test_app.dart';

const _today = '2026-12-23';

List<Map<String, Object?>> _week(List<int> counts, {int target = 1, List<bool>? scheduled}) => [
  for (var i = 0; i < counts.length; i++)
    {
      'date': DateTime.utc(2026, 12, 23).subtract(Duration(days: counts.length - 1 - i)).toIso8601String().substring(0, 10),
      'count': counts[i],
      'done': counts[i] >= target,
      'scheduled': scheduled?[i] ?? true,
    },
];

Map<String, Object?> habitJson(
  String id,
  String name, {
  int count = 0,
  int target = 1,
  int streak = 0,
  int longest = 0,
  String icon = 'book',
  String color = '#6366F1',
  bool scheduled = true,
  List<int>? days,
  int? rate,
  int revision = 3,
}) => {
  'id': id,
  'name': name,
  'description': null,
  'icon': icon,
  'color': color,
  'frequency': scheduled ? 'daily' : 'weekly',
  'weekdays': scheduled ? null : [1, 5],
  'target_per_day': target,
  'reminder_time': null,
  'is_archived': false,
  'current_streak': streak,
  'longest_streak': longest,
  'today': {'date': _today, 'count': count, 'done': count >= target, 'scheduled': scheduled},
  'completion_rate_30d': rate,
  'days': _week([
    ...days ?? [1, 1, 0, 1, 1, 1],
    count,
  ], target: target),
  'revision': revision,
};

Future<FakeBackend> pumpHabits(WidgetTester tester, Map<String, Handler> routes, {String at = Routes.habits}) async {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend(routes);
  final tokens = InMemoryTokenStorage('1|t');
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: Routes.habits,
        builder: (_, _) => const HabitsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => HabitDetailScreen(id: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    themedRouter(
      router,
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

(int, Map<String, Object?>) _list(List<Map<String, Object?>> items, {bool allows = true}) => (200, ok(items, {'plan_allows': allows}));

void main() {
  group('golden', () {
    setUpAll(loadNovaFonts);

    testWidgets('habits list', (tester) async {
      await pumpHabits(tester, {
        'GET /habits': (_) => _list([
          habitJson('h1', 'Kitob o‘qish', count: 1, streak: 12, longest: 20),
          habitJson('h2', 'Suv ichish', icon: 'water', color: '#06B6D4', target: 8, count: 3, streak: 4),
          habitJson('h3', 'Sport', icon: 'gym', color: '#F97316', scheduled: false, days: [0, 0, 1, 0, 0, 0]),
        ]),
      });
      await expectLater(find.byType(HabitsScreen), matchesGoldenFile('goldens/habits_list.png'));
    });
  });

  testWidgets('check-in is instant and sends the absolute count for today', (tester) async {
    final backend = await pumpHabits(tester, {
      'GET /habits': (_) => _list([habitJson('h1', 'Kitob o‘qish', streak: 2), habitJson('h2', 'Suv ichish', target: 3, count: 1)]),
      'PUT /habits/h1/logs/$_today': (o) => (200, ok(habitJson('h1', 'Kitob o‘qish', count: 1, streak: 3))),
      'PUT /habits/h2/logs/$_today': (o) => (200, ok(habitJson('h2', 'Suv ichish', target: 3, count: 2))),
    });
    expect(find.text('2 kun'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('Bajarildi deb belgilash: Kitob')));
    await tester.pumpAndSettle();
    expect(backend.body('PUT /habits/h1/logs/$_today'), {'count': 1});
    expect(find.text('3 kun'), findsOneWidget);

    // Several times a day: one tap adds one.
    await tester.tap(find.bySemanticsLabel(RegExp('Bajarildi deb belgilash: Suv')));
    await tester.pumpAndSettle();
    expect(backend.body('PUT /habits/h2/logs/$_today'), {'count': 2});
    expect(find.text('2/3'), findsOneWidget);
  });

  testWidgets('offline check-in is kept, queued and shown on the saved list', (tester) async {
    final backend = await pumpHabits(tester, {
      'GET /habits': (_) => _list([habitJson('h1', 'Kitob o‘qish', streak: 2)]),
    });
    backend.offline = true;
    await tester.tap(find.bySemanticsLabel(RegExp('Bajarildi deb belgilash: Kitob')));
    await tester.pumpAndSettle();
    expect(find.text('Internet yo‘q — saqlandi, aloqa tiklanganda yuboriladi'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Kitob o‘qish, 1/1')), findsOneWidget, reason: 'stays checked');

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('oxirgi saqlangan holat'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Kitob o‘qish, 1/1')), findsOneWidget, reason: 'from the outbox');
  });

  testWidgets('a failed check-in rolls back and says why', (tester) async {
    await pumpHabits(tester, {
      'GET /habits': (_) => _list([habitJson('h1', 'Kitob o‘qish', streak: 2)]),
      'PUT /habits/h1/logs/$_today': (o) => (500, apiError('SERVER_ERROR')),
    });
    await tester.tap(find.bySemanticsLabel(RegExp('Bajarildi deb belgilash: Kitob')));
    await tester.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget, reason: 'optimistic');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.text('Serverda muammo yuz berdi. Birozdan keyin qayta urinib ko‘ring.'), findsOneWidget);
  });

  testWidgets('without the plan: banner, no add button, no check-ins', (tester) async {
    final backend = await pumpHabits(tester, {
      'GET /habits': (_) => _list([habitJson('h1', 'Kitob o‘qish')], allows: false),
    });
    expect(find.textContaining('Plus va Pro'), findsOneWidget);
    expect(find.text('Yangi odat'), findsNothing);
    await tester.tap(find.bySemanticsLabel(RegExp('Bajarildi deb belgilash')));
    await tester.pumpAndSettle();
    expect(backend.called('PUT /habits/h1/logs/$_today'), isEmpty);
  });

  testWidgets('new weekly habit: name and days are required, then everything is sent', (tester) async {
    final backend = await pumpHabits(tester, {'GET /habits': (_) => _list([]), 'POST /habits': (o) => (201, ok(habitJson('h9', 'Sport')))});
    expect(find.text('Birinchi odatingizni qo‘shing'), findsOneWidget);
    await tester.tap(find.text('Yangi odat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tanlangan kunlari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Kamida bitta kunni tanlang'), findsOneWidget);
    expect(backend.called('POST /habits'), isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nomi'), '  Sport  ');
    await tester.tap(find.byType(FilterChip).at(4)); // Friday
    await tester.tap(find.byType(FilterChip).at(0)); // Monday
    await tester.tap(find.byTooltip('+'));
    await tester.pump();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final body = backend.body('POST /habits');
    expect(body['id'], isA<String>());
    expect(body['name'], 'Sport');
    expect(body['frequency'], 'weekly');
    expect(body['weekdays'], [1, 5]);
    expect(body['target_per_day'], 2);
    expect(body['reminder_time'], isNull);
    expect(find.text('Yangi odat'), findsOneWidget, reason: 'sheet closed, list again');
  });

  testWidgets('detail shows streaks, rate and history; delete asks first', (tester) async {
    final backend = await pumpHabits(tester, {
      'GET /habits': (_) => _list([habitJson('h1', 'Kitob o‘qish', streak: 5, longest: 9, rate: 83)]),
      'GET /habits/h1': (_) =>
          (200, ok({...habitJson('h1', 'Kitob o‘qish', streak: 5, longest: 9, rate: 83), 'days': _week(List.filled(35, 1))})),
      'DELETE /habits/h1': (_) => (200, ok(null)),
    });
    await tester.tap(find.text('Kitob o‘qish'));
    await tester.pumpAndSettle();
    expect(find.text('5 kun'), findsOneWidget);
    expect(find.text('9 kun'), findsOneWidget);
    expect(find.text('83%'), findsOneWidget);
    expect(find.text('So‘nggi 5 hafta'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O‘chirish').last);
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /habits/h1'), isEmpty, reason: 'asks first');
    await tester.tap(find.text('O‘chirish').last);
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /habits/h1'), hasLength(1));
  });
}
