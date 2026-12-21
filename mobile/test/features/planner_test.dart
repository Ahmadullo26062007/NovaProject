import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/planner/data/planner_models.dart';
import 'package:nova/features/planner/data/planner_providers.dart';
import 'package:nova/features/planner/data/planner_repository.dart';
import 'package:nova/features/planner/planner_screen.dart';

import '../helpers/fake_backend.dart';
import '../helpers/planner_fixture.dart';
import '../helpers/test_app.dart';

Future<FakeBackend> pumpPlanner(WidgetTester tester, Map<String, Handler> routes, {Size size = const Size(420, 1400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend(routes, fallbackGet: plannerFallback);
  final tokens = InMemoryTokenStorage('1|t');
  await tester.pumpWidget(
    themed(
      const PlannerScreen(),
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

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> openNewTask(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
}

void main() {
  group('golden', () {
    setUpAll(loadNovaFonts);
    // A fixed past day keeps the header stable whatever day the suite runs.
    final day = DateTime(2026, 11, 16);
    DateTime at(int h, int m) => DateTime(2026, 11, 16, h, m);
    final tasks = [
      taskJson('g1', 'Haftalik hisobotni topshirish', day: day, dueAt: at(10, 0), priority: 'urgent'),
      taskJson('g2', 'Ingliz tili darsi', day: day, dueAt: at(18, 30), parent: 'm1'),
      taskJson('g3', 'Dorixonaga borish', day: day),
      taskJson('g4', 'Ertalabki yugurish', day: day, status: 'completed', parent: 'm2'),
    ];
    Map<String, Handler> routes() => {
      'GET /planner/day': (o) => (
        200,
        dayJson(
          day,
          tasks,
          payments: [
            {'kind': 'recurring', 'id': 'r1', 'type': 'expense', 'title': 'Internet', 'amount': '120000.00', 'currency': 'UZS'},
          ],
        ),
      ),
      'GET /reminders': (o) => (200, ok(<Object>[])),
    };

    Future<void> focus(WidgetTester tester) async {
      ProviderScope.containerOf(tester.element(find.byType(PlannerScreen))).read(plannerSelectionProvider.notifier).select(day);
      await tester.pumpAndSettle();
    }

    testWidgets('day', (tester) async {
      await pumpPlanner(tester, routes(), size: const Size(390, 844));
      await focus(tester);
      await expectLater(find.byType(PlannerScreen), matchesGoldenFile('goldens/planner_day.png'));
    });

    testWidgets('task form', (tester) async {
      await pumpPlanner(tester, routes(), size: const Size(390, 900));
      await focus(tester);
      await tester.tap(find.text('Ingliz tili darsi'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/planner_task_form.png'));
    });
  });

  // Tomorrow, so the reminder is never in the past whenever the suite runs.
  final later = DateTime(today.year, today.month, today.day + 1, 10, 0);

  testWidgets('day view: overdue, tasks, payments; toggle is optimistic', (tester) async {
    final backend = await pumpPlanner(tester, {
      'GET /planner/day': (o) => (
        200,
        dayJson(
          today,
          [taskJson('t1', 'Hisobotni yozish', priority: 'high'), taskJson('t2', 'Sport', status: 'completed')],
          overdue: [taskJson('t0', 'Soliq deklaratsiyasi', day: today.subtract(const Duration(days: 2)))],
          payments: [
            {'kind': 'debt', 'id': 'd1', 'type': 'income', 'title': 'Bobur', 'amount': '600000.00', 'currency': 'UZS'},
          ],
        ),
      ),
      'POST /tasks/t1/complete': (o) => (200, ok(taskJson('t1', 'Hisobotni yozish', status: 'completed', revision: 3))),
    });

    expect(find.text('Muddati o‘tgan'), findsOneWidget);
    expect(find.text('Soliq deklaratsiyasi'), findsOneWidget);
    expect(find.text('2 ta vazifa'), findsOneWidget);
    expect(find.text('1/2 bajarildi'), findsOneWidget);
    expect(find.text('Rejadagi to‘lovlar'), findsOneWidget);
    expect(find.text('Bobur'), findsOneWidget);
    expect(backend.called('GET /planner/day').single.queryParameters['date'], formatDay(today));

    final box = find.descendant(of: find.widgetWithText(ListTile, 'Hisobotni yozish'), matching: find.byType(Checkbox));
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(backend.called('POST /tasks/t1/complete'), hasLength(1));
    expect(tester.widget<Checkbox>(box).value, isTrue);
    expect(find.text('2/2 bajarildi'), findsOneWidget);
  });

  testWidgets('a refused toggle rolls back and says so', (tester) async {
    await pumpPlanner(tester, {
      'GET /planner/day': (o) => (200, dayJson(today, [taskJson('t1', 'Kitob o‘qish')])),
      'POST /tasks/t1/complete': (o) => (500, apiError('SERVER_ERROR')),
    });

    final box = find.byType(Checkbox);
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(box).value, isFalse);
    expect(find.text('Vazifani yangilab bo‘lmadi'), findsOneWidget);
  });

  testWidgets('new task: validation, then title/priority/date/weekly repeat sent', (tester) async {
    final backend = await pumpPlanner(tester, {
      'POST /tasks': (o) => (201, ok(taskJson((o.data as Map)['id'] as String, 'Ingliz tili', rule: 'FREQ=WEEKLY'))),
    });
    await openNewTask(tester);
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Bu maydonni to‘ldiring'), findsOneWidget);

    await tester.enterText(field('Nima qilish kerak?'), '  Ingliz tili ');
    await tester.tap(find.text('Yuqori'));
    await tester.tap(find.text('Takrorlanmaydi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Har hafta').last);
    await tester.pumpAndSettle();
    // Add the day after today's weekday too.
    final other = today.weekday % 7 + 1;
    await tester.tap(find.byType(FilterChip).at(other - 1));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final sent = backend.body('POST /tasks');
    expect(sent['title'], 'Ingliz tili');
    expect(sent['priority'], 'high');
    expect(sent['scheduled_for'], formatDay(today));
    expect(sent['due_at'], isNull);
    expect(sent['all_day'], isTrue);
    const codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
    final days = ([today.weekday, other]..sort()).map((d) => codes[d - 1]).join(',');
    expect(sent['recurrence_rule'], 'FREQ=WEEKLY;BYDAY=$days');
    expect(sent['id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(backend.called('POST /reminders'), isEmpty);
    expect(field('Nima qilish kerak?'), findsNothing); // sheet closed
  });

  testWidgets('editing a timed task sets a reminder relative to its time', (tester) async {
    final backend = await pumpPlanner(tester, {
      'GET /planner/day': (o) => (200, dayJson(today, [taskJson('t1', 'Uchrashuv', day: dayOnly(later), dueAt: later)])),
      'GET /reminders': (o) => (200, ok(<Object>[])),
      'PATCH /tasks/t1': (o) => (200, ok(taskJson('t1', 'Uchrashuv', day: dayOnly(later), dueAt: later, revision: 3))),
      'POST /reminders': (o) => (201, ok({})),
    });

    await tester.tap(find.text('Uchrashuv'));
    await tester.pumpAndSettle();
    expect(find.text('Vazifani tahrirlash'), findsOneWidget);
    expect(find.text('10:00'), findsNWidgets(2)); // list row + form time
    expect(backend.called('GET /reminders').single.queryParameters['filter[task_id]'], 't1');

    await tester.tap(find.text('Yo‘q'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 daqiqa oldin').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final patch = backend.body('PATCH /tasks/t1');
    expect(patch['base_revision'], 2);
    expect(patch['all_day'], isFalse);
    expect(DateTime.parse(patch['due_at']! as String).isAtSameMomentAs(later), isTrue);
    final reminder = backend.body('POST /reminders');
    expect(reminder['remindable_type'], 'task');
    expect(reminder['remindable_id'], 't1');
    expect(DateTime.parse(reminder['remind_at']! as String).isAtSameMomentAs(later.subtract(const Duration(minutes: 10))), isTrue);
  });

  testWidgets('series occurrence: scope asked, rule never sent', (tester) async {
    final backend = await pumpPlanner(tester, {
      'GET /planner/day': (o) => (200, dayJson(today, [taskJson('o1', 'Yugurish', parent: 'm1')])),
      'GET /reminders': (o) => (200, ok(<Object>[])),
      'PATCH /tasks/o1': (o) => (200, ok(taskJson('o1', 'Ertalab yugurish', parent: 'm1'))),
    });

    await tester.tap(find.text('Yugurish'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Nima qilish kerak?'), 'Ertalab yugurish');
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('O‘zgarish qaysi vazifalarga tegishli?'), findsOneWidget);
    await tester.tap(find.text('Butun seriya'));
    await tester.pumpAndSettle();

    final patch = backend.body('PATCH /tasks/o1');
    expect(patch['scope'], 'series');
    expect(patch.containsKey('recurrence_rule'), isFalse);
    expect(patch['title'], 'Ertalab yugurish');
  });

  testWidgets('deleting a repeating task asks only-this / series', (tester) async {
    final backend = await pumpPlanner(tester, {
      'GET /planner/day': (o) => (200, dayJson(today, [taskJson('o1', 'Yugurish', parent: 'm1', revision: 5)])),
      'GET /reminders': (o) => (200, ok(<Object>[])),
      'DELETE /tasks/o1': (o) => (200, ok(null)),
    });

    await tester.tap(find.text('Yugurish'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('O‘chirish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Faqat shu kun'));
    await tester.pumpAndSettle();

    final q = backend.called('DELETE /tasks/o1').single.queryParameters;
    expect(q['scope'], 'single');
    expect(q['base_revision'], 5);
    expect(find.text('O‘chirildi'), findsOneWidget);
  });

  testWidgets('edit conflict reloads instead of overwriting', (tester) async {
    await pumpPlanner(tester, {
      'GET /planner/day': (o) => (200, dayJson(today, [taskJson('t1', 'Hisobot')])),
      'GET /reminders': (o) => (200, ok(<Object>[])),
      'PATCH /tasks/t1': (o) => (409, apiError('CONFLICT', details: {'server_record': taskJson('t1', 'Hisobot (yangi)', revision: 7)})),
    });

    await tester.tap(find.text('Hisobot'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Vazifani tahrirlash'), findsNothing);
    expect(find.text('Ma\'lumot boshqa qurilmada o‘zgargan. Yangilangan holat yuklandi.'), findsOneWidget);
  });

  testWidgets('month grid opens the tapped day; navigator moves by month', (tester) async {
    final first = DateTime(today.year, today.month);
    final backend = await pumpPlanner(tester, {
      'GET /calendar': (o) => (
        200,
        ok({
          'month': '',
          'days': [
            {'date': formatDay(DateTime(first.year, first.month, 3)), 'tasks': 4, 'completed': 1, 'payments': 1},
          ],
        }),
      ),
    });

    await tester.tap(find.text('Oy'));
    await tester.pumpAndSettle();
    expect(find.text('1/4'), findsOneWidget);
    final month = '${first.year}-${first.month.toString().padLeft(2, '0')}';
    expect(backend.called('GET /calendar').last.queryParameters['month'], month);

    await tester.tap(find.byTooltip('Keyingi'));
    await tester.pumpAndSettle();
    final next = DateTime(first.year, first.month + 1);
    expect(backend.called('GET /calendar').last.queryParameters['month'], '${next.year}-${next.month.toString().padLeft(2, '0')}');
    await tester.tap(find.byTooltip('Oldingi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('3').first);
    await tester.pumpAndSettle();
    expect(backend.called('GET /planner/day').last.queryParameters['date'], formatDay(DateTime(first.year, first.month, 3)));
  });

  testWidgets('week view lists days; a day header opens that day', (tester) async {
    final backend = await pumpPlanner(tester, {
      'GET /planner/week': (o) => (
        200,
        ok({
          'start': formatDay(today),
          'end': formatDay(today.add(const Duration(days: 6))),
          'days': [
            for (var i = 0; i < 7; i++)
              {
                'date': formatDay(today.add(Duration(days: i))),
                'tasks': i == 2 ? [taskJson('w1', 'Shifokor', day: today.add(const Duration(days: 2)))] : <Object>[],
                'payments': <Object>[],
              },
          ],
        }),
      ),
    });

    await tester.tap(find.text('Hafta'));
    await tester.pumpAndSettle();
    expect(find.text('Shifokor'), findsOneWidget);
    expect(find.text('0/1 bajarildi'), findsOneWidget);

    await tester.tap(find.text('0/1 bajarildi'));
    await tester.pumpAndSettle();
    expect(backend.called('GET /planner/day').last.queryParameters['date'], formatDay(today.add(const Duration(days: 2))));
  });

  group('models', () {
    test('Repeat parses the canonical rule and keeps parts the form does not edit', () {
      final r = Repeat.parse('FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE;COUNT=10');
      expect(r.freq, RepeatFreq.weekly);
      expect(r.weekdays, {1, 3});
      expect(r.toRule(DateTime(2026, 12, 21)), 'FREQ=WEEKLY;BYDAY=MO,WE;INTERVAL=2;COUNT=10');
      expect(const Repeat(RepeatFreq.monthly).toRule(DateTime(2026, 12, 21)), 'FREQ=MONTHLY;BYMONTHDAY=21');
      expect(const Repeat(RepeatFreq.weekly).toRule(DateTime(2026, 12, 23)), 'FREQ=WEEKLY;BYDAY=WE');
      expect(Repeat.parse(null).toRule(DateTime(2026)), isNull);
    });

    test('TaskInput: all-day vs timed, undated, occurrence without rule', () {
      final timed = TaskInput(title: 'a', date: DateTime(2026, 12, 21), time: (hour: 9, minute: 5)).toJson();
      expect(timed['scheduled_for'], '2026-12-21');
      expect(timed['due_at'], startsWith('2026-12-21T09:05:00'));
      expect(timed['all_day'], isFalse);
      final undated = const TaskInput(title: 'b').toJson();
      expect(undated['scheduled_for'], isNull);
      expect(undated['all_day'], isTrue);
      expect(const TaskInput(title: 'c', sendRule: false).toJson().containsKey('recurrence_rule'), isFalse);
    });

    test('task day follows the server rule', () {
      final t = Task.fromJson({...taskJson('x', 'x'), 'scheduled_for': null, 'due_at': '2026-12-21T03:00:00Z', 'all_day': false});
      expect(t.day, dayOnly(DateTime.parse('2026-12-21T03:00:00Z').toLocal()));
      expect(t.time, isNotNull);
    });
  });
}
