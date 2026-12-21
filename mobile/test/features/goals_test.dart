import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/goals/data/goal_models.dart';
import 'package:nova/features/goals/data/goals_repository.dart';
import 'package:nova/features/goals/goal_detail_screen.dart';
import 'package:nova/features/goals/goals_screen.dart';

import '../helpers/fake_backend.dart';
import '../helpers/goals_fixture.dart';
import '../helpers/test_app.dart';

const nb = '\u00A0';

Future<FakeBackend> pumpGoals(
  WidgetTester tester,
  Map<String, Handler> routes, {
  String at = Routes.goals,
  Size size = const Size(420, 1400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend(
    {'GET /wallets': (_) => (200, walletsOk()), ...routes},
    fallbackGet: (_) => ok(<Object>[], {
      'pagination': {'next_cursor': null},
    }),
  );
  final tokens = InMemoryTokenStorage('1|t');
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: Routes.goals,
        builder: (_, _) => const GoalsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => GoalDetailScreen(id: s.pathParameters['id']!),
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

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('golden', () {
    setUpAll(loadNovaFonts);

    testWidgets('list', (tester) async {
      await pumpGoals(tester, {
        'GET /goals': (o) => (
          200,
          ok([
            goalJson('g1', 'Yangi noutbuk'),
            goalJson(
              'g2',
              'Ingliz tili B2',
              type: 'learning',
              mode: 'milestones',
              percent: 40,
              color: '#10B981',
              milestones: [for (var i = 0; i < 5; i++) milestoneJson('m$i', 'B$i')],
              milestonesDone: 2,
              targetDate: '2027-03-01',
              pace: {'days_left': 70, 'overdue': false, 'on_track': false, 'required_per_month': null},
            ),
            goalJson(
              'g3',
              'Har kuni 10 000 qadam',
              type: 'habit',
              mode: 'manual',
              percent: 60,
              color: '#F59E0B',
              targetDate: null,
              pace: null,
            ),
          ]),
        ),
      }, size: const Size(390, 844));
      await expectLater(find.byType(GoalsScreen), matchesGoldenFile('goldens/goals_list.png'));
    });

    testWidgets('detail', (tester) async {
      await pumpGoals(
        tester,
        {
          'GET /goals/g1': (_) => (
            200,
            ok(
              goalJson(
                'g1',
                'Yangi noutbuk',
                milestones: [milestoneJson('m1', 'Modelni tanlash', done: true), milestoneJson('m2', 'Chegirmani kutish')],
                milestonesDone: 1,
              ),
            ),
          ),
        },
        at: Routes.goal('g1'),
        size: const Size(390, 844),
      );
      await expectLater(find.byType(GoalDetailScreen), matchesGoldenFile('goldens/goal_detail.png'));
    });
  });

  testWidgets('list: progress, amount and pace; tabs filter by status', (tester) async {
    final backend = await pumpGoals(tester, {
      'GET /goals': (o) => o.queryParameters['filter[status]'] == 'active'
          ? (
              200,
              ok([
                goalJson('g1', 'Yangi noutbuk'),
                goalJson(
                  'g2',
                  'Ingliz tili B2',
                  type: 'learning',
                  mode: 'milestones',
                  percent: 40,
                  milestones: [for (var i = 0; i < 5; i++) milestoneJson('m$i', 'B$i')],
                  milestonesDone: 2,
                  pace: {'days_left': 30, 'overdue': false, 'on_track': false, 'required_per_month': null},
                ),
              ]),
            )
          : (200, ok(<Object>[])),
    });

    expect(find.text('Yangi noutbuk'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('2${nb}500${nb}000${nb}so‘m / 10${nb}000${nb}000${nb}so‘m'), findsOneWidget);
    expect(find.text('Rejada'), findsOneWidget);
    expect(find.text('Bosqichlar: 2/5'), findsOneWidget);
    expect(find.text('Ortda qolmoqda'), findsOneWidget);

    await tester.tap(find.text('Yakunlangan'));
    await tester.pumpAndSettle();
    expect(backend.called('GET /goals').last.queryParameters['filter[status]'], 'completed');
    expect(find.text('Bu yerda hozircha hech narsa yo‘q'), findsOneWidget);
  });

  testWidgets('create: financial → amount mode, decimal target, savings wallet; opens the new goal', (tester) async {
    final backend = await pumpGoals(tester, {
      'GET /goals': (o) => (200, ok(<Object>[])),
      'POST /goals': (o) => (201, ok(goalJson((o.data as Map)['id'] as String, 'Mashina', percent: 0, current: '0.00'))),
    });

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Bu maydonni to‘ldiring'), findsNWidgets(2)); // title + target amount

    await tester.enterText(field('Maqsad nomi'), ' Mashina ');
    await tester.enterText(field('Maqsad summasi'), '120000000');
    await tester.tap(find.text('Hamyonsiz').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jamg‘arma').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final sent = backend.body('POST /goals');
    expect(sent['title'], 'Mashina');
    expect(sent['type'], 'financial');
    expect(sent['progress_mode'], 'amount');
    expect(sent['target_amount'], '120000000');
    expect(sent['currency'], 'UZS');
    expect(sent['wallet_id'], 'w-save');
    expect(sent.containsKey('manual_progress'), isFalse);
    expect(sent['id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
    final newId = sent['id']! as String;
    expect(backend.called('GET /goals/$newId'), hasLength(1)); // navigated to its page (404 here is fine)
  });

  testWidgets('choosing a non-financial type suggests milestones; manual mode sends a percent', (tester) async {
    final backend = await pumpGoals(tester, {
      'GET /goals': (o) => (200, ok(<Object>[])),
      'POST /goals': (o) => (201, ok(goalJson('n1', 'Kitob', mode: 'manual'))),
    });
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Maqsad nomi'), 'Kitob');
    await tester.tap(find.text('O‘qish'));
    await tester.pumpAndSettle();
    expect(field('Maqsad summasi'), findsNothing);
    await tester.tap(find.text('Qo‘lda'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), const Offset(120, 0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final sent = backend.body('POST /goals');
    expect(sent['type'], 'learning');
    expect(sent['progress_mode'], 'manual');
    expect(sent['manual_progress'], isA<int>());
    expect(sent['manual_progress'], greaterThan(0));
    expect(sent.containsKey('target_amount'), isFalse);
  });

  testWidgets('plan limit is shown in the form', (tester) async {
    await pumpGoals(tester, {
      'GET /goals': (o) => (200, ok(<Object>[])),
      'POST /goals': (o) => (
        403,
        {
          'success': false,
          'error': {
            'code': 'PLAN_LIMIT_REACHED',
            'message': 'Bepul tarifda 3 tagacha faol maqsad.',
            'details': {'limit': 'active_goals', 'allowed': 3},
          },
        },
      ),
    });
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Maqsad nomi'), 'To‘rtinchi');
    await tester.tap(find.text('Umumiy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Bepul tarifda 3 tagacha faol maqsad.'), findsOneWidget);
  });

  testWidgets('detail: pace and required per month; contribute from another wallet of the same currency', (tester) async {
    final backend = await pumpGoals(tester, {
      'GET /goals/g1': (_) => (200, ok(goalJson('g1', 'Yangi noutbuk'))),
      'POST /goals/g1/contribute': (o) =>
          (201, ok({'goal': goalJson('g1', 'Yangi noutbuk', current: '3000000.00', percent: 30), 'transaction': <String, Object?>{}})),
    }, at: Routes.goal('g1'));

    expect(find.text('Rejada'), findsOneWidget);
    expect(find.text('Oyiga 1${nb}171${nb}429${nb}so‘m kerak'), findsOneWidget);
    expect(find.textContaining('191 kun qoldi'), findsOneWidget);

    await tester.tap(find.text('Pul qo‘shish').hitTestable());
    await tester.pumpAndSettle();
    // Source list: same currency, never the goal's own wallet.
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Dollar'), findsNothing);
    expect(find.text('Jamg‘arma'), findsNothing);
    await tester.tap(find.text('Uzcard').last);
    await tester.pumpAndSettle();
    await tester.enterText(field('Summa'), '500000');
    await tester.tap(find.text('Pul qo‘shish').last);
    await tester.pumpAndSettle();

    final sent = backend.body('POST /goals/g1/contribute');
    expect(sent['from_wallet_id'], 'w-card');
    expect(sent['amount'], '500000');
    expect(sent['id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(find.text('500${nb}000${nb}so‘m qo‘shildi'), findsOneWidget);
  });

  testWidgets('amount goal without a savings wallet explains how to contribute', (tester) async {
    await pumpGoals(tester, {'GET /goals/g1': (_) => (200, ok(goalJson('g1', 'Uy', walletId: null)))}, at: Routes.goal('g1'));
    expect(find.text('Pul qo‘shish uchun maqsadga jamg‘arma hamyonini biriktiring'), findsOneWidget);
  });

  testWidgets('milestones: add, tick, delete', (tester) async {
    final backend = await pumpGoals(tester, {
      'GET /goals/g2': (_) => (
        200,
        ok(
          goalJson(
            'g2',
            'Ingliz tili',
            type: 'learning',
            mode: 'milestones',
            milestones: [milestoneJson('m1', 'A2 kitobi'), milestoneJson('m2', 'B1 testi')],
          ),
        ),
      ),
      'POST /goals/g2/milestones': (o) => (201, ok(milestoneJson('m3', 'IELTS'))),
      'PATCH /goals/g2/milestones/m1': (o) => (200, ok(milestoneJson('m1', 'A2 kitobi', done: true))),
      'DELETE /goals/g2/milestones/m2': (o) => (200, ok(null)),
    }, at: Routes.goal('g2'));

    expect(find.text('0/2 bajarildi'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Yangi bosqich'), '  IELTS ');
    await tester.tap(find.byTooltip('Bosqich qo‘shish'));
    await tester.pumpAndSettle();
    expect(backend.body('POST /goals/g2/milestones')['title'], 'IELTS');

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'A2 kitobi'), matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();
    expect(backend.body('PATCH /goals/g2/milestones/m1')['is_completed'], isTrue);

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'B1 testi'), matching: find.byTooltip('O‘chirish')));
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /goals/g2/milestones/m2'), hasLength(1));
  });

  testWidgets('menu: mark completed, delete goes back to the list', (tester) async {
    final backend = await pumpGoals(tester, {
      'GET /goals': (o) => (200, ok(<Object>[])),
      'GET /goals/g1': (_) => (200, ok(goalJson('g1', 'Yangi noutbuk'))),
      'PATCH /goals/g1': (o) => (200, ok(goalJson('g1', 'Yangi noutbuk', status: 'completed', percent: 100))),
      'DELETE /goals/g1': (o) => (200, ok(null)),
    }, at: Routes.goal('g1'));

    await tester.tap(find.byTooltip('Boshqa amallar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yakunlandi deb belgilash'));
    await tester.pumpAndSettle();
    expect(backend.body('PATCH /goals/g1'), {'status': 'completed'});

    await tester.tap(find.byTooltip('Boshqa amallar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O‘chirish').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('faqat maqsaddan ajratiladi'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'O‘chirish'));
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /goals/g1'), hasLength(1));
    expect(find.byType(GoalsScreen), findsOneWidget);
  });

  test('GoalInput sends only the fields of the chosen mode', () {
    final amount = GoalInput(
      title: ' a ',
      type: GoalType.financial,
      mode: ProgressMode.amount,
      targetAmount: '100',
      currency: 'USD',
      targetDate: DateTime(2027, 1, 5),
    ).toJson();
    expect(amount['title'], 'a');
    expect(amount['target_amount'], '100');
    expect(amount['currency'], 'USD');
    expect(amount['target_date'], '2027-01-05');
    final milestones = const GoalInput(title: 'b', type: GoalType.general, mode: ProgressMode.milestones).toJson();
    expect(milestones.keys, isNot(contains('target_amount')));
    expect(milestones.keys, isNot(contains('manual_progress')));
  });

  test('Goal parses progress and pace; contributions need an active amount goal with a wallet', () {
    final g = Goal.fromJson(goalJson('g', 'x'));
    expect(g.progress.percent, 25);
    expect(g.progress.pace!.onTrack, isTrue);
    expect(g.progress.pace!.requiredPerMonth!.toApi(), '1171429.00');
    expect(g.canContribute, isTrue);
    expect(Goal.fromJson(goalJson('g', 'x', status: 'archived')).canContribute, isFalse);
    expect(Goal.fromJson(goalJson('g', 'x', mode: 'milestones')).canContribute, isFalse);
  });
}
