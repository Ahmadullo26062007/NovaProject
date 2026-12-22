import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/money/data/money_models.dart';
import 'package:nova/features/money/data/money_repository.dart';
import 'package:nova/features/money/money_screen.dart';
import 'package:nova/features/money/presentation/money_tabs.dart';

import '../helpers/fake_backend.dart';
import '../helpers/money_fixture.dart';
import '../helpers/test_app.dart';

final _food = categoryJson('c-food', 'Oziq-ovqat');
final _salary = categoryJson('c-salary', 'Maosh', type: 'income', icon: 'briefcase');

Map<String, Handler> baseRoutes({List<Map<String, Object?>>? transactions}) => {
  'GET /wallets': (_) => (
    200,
    ok(
      [
        walletJson('w1', 'Uzcard', '14820000.00'),
        walletJson('w2', 'Naqd', '1291000.00', type: 'cash'),
        walletJson('w3', 'Dollar', '500.00', currency: 'USD'),
      ],
      {
        'totals': [
          {'currency': 'UZS', 'total': '16111000.00'},
          {'currency': 'USD', 'total': '500.00'},
        ],
      },
    ),
  ),
  'GET /categories': (_) => (200, ok([_food, _salary])),
  'GET /transactions': (_) => (
    200,
    ok(transactions ?? [txJson('t1', category: _food, note: 'Tushlik')], {
      'pagination': {'next_cursor': null},
    }),
  ),
};

Future<FakeBackend> pumpMoney(WidgetTester tester, Map<String, Handler> extra, {Map<String, Handler>? base}) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend({...(base ?? baseRoutes()), ...extra}, fallbackGet: emptyMoneyRoute);
  final tokens = InMemoryTokenStorage('1|t');
  await tester.pumpWidget(
    themed(
      const MoneyScreen(),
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

    final list = [
      txJson('g1', category: _food, note: 'Tushlik', amount: '85000.00'),
      txJson('g2', category: _salary, type: 'income', amount: '9000000.00'),
      txJson('g3', type: 'transfer', transferWallet: 'w2', amount: '500000.00'),
      txJson('g4', category: _food, amount: '230000.00', occurredAt: '2026-12-19T10:00:00Z', note: 'Korzinka'),
    ];

    // Day headers ("Bugun") and the form's default date depend on today: pin it.
    final today = Clock.fixed(DateTime(2026, 12, 21, 12));

    testWidgets(
      'transactions',
      (tester) => withClock(today, () async {
        await pumpMoney(tester, {
          'GET /analytics/summary': (_) =>
              (200, ok({'currency': 'UZS', 'income': '9000000.00', 'expense': '1181000.00', 'net': '7819000.00'})),
        }, base: baseRoutes(transactions: list));
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        await expectLater(find.byType(MoneyScreen), matchesGoldenFile('goldens/money_transactions.png'));
      }),
    );

    testWidgets(
      'add form',
      (tester) => withClock(today, () async {
        await pumpMoney(tester, {}, base: baseRoutes(transactions: list));
        tester.view.physicalSize = const Size(390, 844);
        await tester.tap(find.text('Qo‘shish'));
        await tester.pumpAndSettle();
        await tester.enterText(field('Summa'), '150000');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Oziq-ovqat'));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/money_add_form.png'));
      }),
    );
  });

  testWidgets('add an expense: validation, category, decimal-string amount, client id', (tester) async {
    final backend = await pumpMoney(tester, {'POST /transactions': (o) => (201, ok(txJson('new', amount: '150000.00', category: _food)))});
    expect(find.text('Oziq-ovqat'), findsOneWidget); // list item
    final listLoads = backend.called('GET /transactions').length;

    await tester.tap(find.text('Qo‘shish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Bu maydonni to‘ldiring'), findsOneWidget);
    expect(backend.called('POST /transactions'), isEmpty);

    await tester.enterText(field('Summa'), '150000');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Oziq-ovqat'));
    await tester.enterText(field('Izoh'), '  Bozor  ');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final sent = backend.body('POST /transactions');
    expect(sent['type'], 'expense');
    expect(sent['wallet_id'], 'w1');
    expect(sent['amount'], '150000');
    expect(sent['amount'], isA<String>());
    expect(sent['category_id'], 'c-food');
    expect(sent['note'], 'Bozor');
    expect(sent['id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(sent['occurred_at'], matches(RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d[+-]\d\d:\d\d$')));
    expect(find.text('Yangi amal'), findsNothing); // sheet closed
    expect(backend.called('GET /transactions').length, greaterThan(listLoads)); // list reloaded
  });

  testWidgets('new category dialog: cancel and save both close cleanly', (tester) async {
    final backend = await pumpMoney(tester, {'POST /categories': (_) => (201, ok(categoryJson('c-new', 'Kitoblar')))});
    await tester.tap(find.text('Qo‘shish'));
    await tester.pumpAndSettle();

    // Cancel: the controller used to be disposed while the dialog was still fading out.
    await tester.tap(find.text('Yangi kategoriya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Kitob');
    await tester.tap(find.text('Bekor qilish'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(backend.called('POST /categories'), isEmpty);

    await tester.tap(find.text('Yangi kategoriya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Kitoblar');
    await tester.tap(find.widgetWithText(FilledButton, 'Saqlash'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(backend.body('POST /categories')['name'], 'Kitoblar');
  });

  testWidgets('a failed save keeps the same client id on retry (no double booking)', (tester) async {
    var attempt = 0;
    final backend = await pumpMoney(tester, {
      'POST /transactions': (o) => ++attempt == 1
          ? (
              500,
              {
                'success': false,
                'error': {'code': 'SERVER_ERROR', 'message': 'x'},
              },
            )
          : (201, ok(txJson('new'))),
    });

    await tester.tap(find.text('Qo‘shish'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Summa'), '25000,5');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Serverda muammo yuz berdi. Birozdan keyin qayta urinib ko‘ring.'), findsOneWidget);

    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final posts = backend.called('POST /transactions');
    expect(posts, hasLength(2));
    expect((posts[0].data as Map)['id'], (posts[1].data as Map)['id']);
    expect((posts[1].data as Map)['amount'], '25000.5');
  });

  testWidgets('transfer: same wallet refused, other currency asks for the received amount', (tester) async {
    final backend = await pumpMoney(tester, {'POST /transactions': (o) => (201, ok(txJson('tr', type: 'transfer', transferWallet: 'w3')))});

    await tester.tap(find.text('Qo‘shish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O‘tkazma').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Oziq-ovqat'), findsNothing); // no categories on transfers

    await tester.enterText(field('Summa'), '6000000');
    await tester.tap(find.text('Qaysi hamyonga'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dollar').last);
    await tester.pumpAndSettle();
    expect(field('Tushadigan summa (USD)'), findsOneWidget);
    await tester.enterText(field('Tushadigan summa (USD)'), '480');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final sent = backend.body('POST /transactions');
    expect(sent['type'], 'transfer');
    expect(sent['transfer_wallet_id'], 'w3');
    expect(sent['transfer_amount'], '480');
    expect(sent['category_id'], isNull);
  });

  testWidgets('edit conflict (409 + server_record) reloads instead of overwriting', (tester) async {
    final backend = await pumpMoney(tester, {
      'PATCH /transactions/t1': (o) => (
        409,
        {
          'success': false,
          'error': {
            'code': 'CONFLICT',
            'message': 'x',
            'details': {'server_record': txJson('t1', revision: 9)},
          },
        },
      ),
    });

    await tester.tap(find.text('Oziq-ovqat'));
    await tester.pumpAndSettle();
    expect(find.text('Amalni tahrirlash'), findsOneWidget);
    await tester.enterText(field('Summa'), '70000');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    expect(backend.body('PATCH /transactions/t1')['base_revision'], 3);
    expect(find.text('Amalni tahrirlash'), findsNothing);
    expect(find.text('Ma\'lumot boshqa qurilmada o‘zgargan. Yangilangan holat yuklandi.'), findsOneWidget);
  });

  testWidgets('delete asks first and sends base_revision', (tester) async {
    final backend = await pumpMoney(tester, {'DELETE /transactions/t1': (o) => (200, ok(null))});

    await tester.tap(find.text('Oziq-ovqat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('O‘chirish'));
    await tester.pumpAndSettle();
    expect(find.text('O‘chirilsinmi?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'O‘chirish'));
    await tester.pumpAndSettle();

    final req = backend.called('DELETE /transactions/t1').single;
    expect(req.queryParameters['base_revision'], 3);
    expect(find.text('O‘chirildi'), findsOneWidget);
  });

  testWidgets('debt-made transactions are read-only', (tester) async {
    await pumpMoney(
      tester,
      {},
      base: baseRoutes(
        transactions: [txJson('t9', category: _salary, type: 'income', source: 'debt')],
      ),
    );

    await tester.tap(find.text('Maosh'));
    await tester.pumpAndSettle();
    expect(find.text('Bu amal qarz orqali yaratilgan — uni «Qarzlar» bo‘limida o‘zgartiring.'), findsOneWidget);
    expect(find.text('Saqlash'), findsNothing);
    expect(find.byTooltip('O‘chirish'), findsNothing);
  });

  testWidgets('infinite list asks for the next cursor', (tester) async {
    final page1 = [
      for (var i = 0; i < 30; i++)
        txJson('a$i', category: _food, occurredAt: '2026-12-${(21 - i ~/ 3).toString().padLeft(2, '0')}T07:00:00Z'),
    ];
    final backend = await pumpMoney(tester, {
      'GET /transactions': (o) => o.queryParameters['cursor'] == null
          ? (
              200,
              ok(page1, {
                'pagination': {'next_cursor': 'CUR2'},
              }),
            )
          : (
              200,
              ok(
                [txJson('last', category: _salary, type: 'income')],
                {
                  'pagination': {'next_cursor': null},
                },
              ),
            ),
    });

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
    await tester.pumpAndSettle();

    expect(backend.called('GET /transactions').map((r) => r.queryParameters['cursor']), [null, 'CUR2']);
    expect(find.text('Maosh'), findsOneWidget);
  });

  testWidgets('type filter and search go to the server', (tester) async {
    final backend = await pumpMoney(tester, {});

    await tester.tap(find.widgetWithText(ChoiceChip, 'Kirim'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'bozor');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final last = backend.called('GET /transactions').last.queryParameters;
    expect(last['type'], 'income');
    expect(last['q'], 'bozor');
  });

  testWidgets('wallet with history: delete offers archive instead', (tester) async {
    final backend = await pumpMoney(tester, {
      'DELETE /wallets/w2': (o) => (
        409,
        {
          'success': false,
          'error': {
            'code': 'CONFLICT',
            'message': 'x',
            'details': {'suggestion': 'archive'},
          },
        },
      ),
      'PATCH /wallets/w2': (o) => (200, ok(walletJson('w2', 'Naqd', '1291000.00', archived: true))),
    });

    await tester.tap(find.text('Hamyonlar'));
    await tester.pumpAndSettle();
    expect(find.text('16${'\u00A0'}111${'\u00A0'}000${'\u00A0'}so‘m'), findsOneWidget);
    await tester.tap(find.text('Naqd').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('O‘chirish'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'O‘chirish'));
    await tester.pumpAndSettle();
    expect(find.textContaining('uni o‘chirib bo‘lmaydi'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Arxivlash'));
    await tester.pumpAndSettle();

    expect(backend.body('PATCH /wallets/w2')['is_archived'], isTrue);
  });

  testWidgets('budgets show state colours and text; debts record a payment', (tester) async {
    final backend = await pumpMoney(tester, {
      'GET /budgets': (_) => (
        200,
        ok([
          {
            'id': 'b1',
            'category_id': 'c-food',
            'amount': '1000000.00',
            'currency': 'UZS',
            'spent': '1040000.00',
            'remaining': '0.00',
            'overspent': '40000.00',
            'percent': 104,
            'alert_thresholds': [80, 100],
          },
        ]),
      ),
      'GET /debts': (_) => (
        200,
        ok([
          {
            'id': 'd1',
            'direction': 'lent',
            'counterparty_name': 'Bobur',
            'amount': '1000000.00',
            'paid': '400000.00',
            'remaining': '600000.00',
            'currency': 'UZS',
            'status': 'open',
            'issued_at': '2026-12-01',
            'due_date': '2027-01-10',
          },
        ]),
      ),
      'POST /debts/d1/payments': (o) => (201, ok({})),
    });
    const nb = '\u00A0';

    await tester.tap(find.text('Byudjet'));
    await tester.pumpAndSettle();
    expect(find.text('104%'), findsOneWidget);
    expect(find.text('Oshib ketdi: 40${nb}000${nb}so‘m'), findsOneWidget);

    await tester.tap(find.text('Qarzlar'));
    await tester.pumpAndSettle();
    expect(find.text('Bobur'), findsOneWidget);
    expect(find.text('Qoldiq: 600${nb}000${nb}so‘m'), findsOneWidget);
    await tester.tap(find.text('To‘lov qo‘shish'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Summa'), '200000');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    expect(backend.body('POST /debts/d1/payments')['amount'], '200000');
    expect(backend.body('POST /debts/d1/payments').containsKey('wallet_id'), isFalse);
  });

  group('models', () {
    test('TxInput keeps local time with its offset and drops categories on transfers', () {
      final json = TxInput(
        type: TxType.transfer,
        walletId: 'a',
        transferWalletId: 'b',
        amount: '1',
        occurredAt: DateTime(2026, 12, 21, 9, 5, 7),
        categoryId: 'c',
        note: '  ',
      ).toJson();
      expect(json['occurred_at'], startsWith('2026-12-21T09:05:07'));
      expect(json['category_id'], isNull);
      expect(json['note'], isNull);
    });

    test('debt percent and budget warning use integers', () {
      final debt = Debt.fromJson({
        'id': 'd',
        'direction': 'borrowed',
        'counterparty_name': 'X',
        'amount': '300.00',
        'paid': '100.00',
        'remaining': '200.00',
        'currency': 'UZS',
        'status': 'open',
      });
      expect(debt.percent, 33);
      final budget = Budget.fromJson({
        'id': 'b',
        'amount': '100.00',
        'spent': '85.00',
        'remaining': '15.00',
        'overspent': '0.00',
        'currency': 'UZS',
        'percent': 85,
        'alert_thresholds': [90, 80],
      });
      expect(budget.warning, isTrue);
      expect(budget.exceeded, isFalse);
    });
  });

  // Keeps the tab types referenced so a rename breaks the test.
  test('tabs exist', () => expect([TransactionsTab, WalletsTab, BudgetsTab, DebtsTab], hasLength(4)));
}
