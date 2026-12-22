import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/account/plans_screen.dart';
import 'package:nova/features/account/profile_screen.dart';
import 'package:nova/features/account/sessions_screen.dart';
import 'package:nova/features/money/recurring_screen.dart';

import '../helpers/fake_backend.dart';
import '../helpers/money_fixture.dart';
import '../helpers/test_app.dart';

Map<String, Object?> userJson({String name = 'Aziz Rahimov', String status = 'active', String? deletionAt}) => {
  'id': 'u1',
  'name': name,
  'email': 'aziz@nova.test',
  'locale': 'uz',
  'timezone': 'Asia/Tashkent',
  'base_currency': 'UZS',
  'status': status,
  'deletion_requested_at': deletionAt,
};

Map<String, Object?> planJson(
  String code,
  String name,
  String price, {
  Map<String, Object?> limits = const {},
  Map<String, bool> features = const {},
}) => {
  'code': code,
  'name': name,
  'price': {'amount': price, 'currency': 'UZS'},
  'interval': 'month',
  'limits': {'active_goals': 3, 'analytics_months': 3, 'ai_messages_per_day': 5, ...limits},
  'features': features,
};

final _plans = [
  planJson('free', 'Free', '0.00'),
  planJson(
    'plus',
    'Plus',
    '49000.00',
    limits: {'active_goals': null, 'analytics_months': 24, 'ai_messages_per_day': 100},
    features: {'habits': true, 'advanced_analytics': true},
  ),
  planJson(
    'pro',
    'Pro',
    '99000.00',
    limits: {'active_goals': null, 'analytics_months': 24, 'ai_messages_per_day': 500},
    features: {'habits': true, 'advanced_analytics': true, 'memory': true, 'voice': true},
  ),
];

Map<String, Object?> ruleJson(String id, {bool active = true, String note = 'Internet'}) => {
  'id': id,
  'type': 'expense',
  'wallet_id': 'w1',
  'category_id': null,
  'amount': '250000.00',
  'currency': 'UZS',
  'note': note,
  'frequency': 'monthly',
  'interval': 1,
  'day_of_month': 5,
  'weekdays': null,
  'starts_on': '2026-12-05',
  'ends_on': null,
  'next_run_on': '2027-01-05',
  'last_run_on': null,
  'auto_create': true,
  'is_active': active,
  'revision': 2,
};

Future<FakeBackend> pumpAccount(
  WidgetTester tester,
  Map<String, Handler> routes, {
  String at = Routes.profile,
  double height = 1100,
  List<Uri>? opened,
}) async {
  tester.view.physicalSize = Size(420, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend({
    'GET /auth/me': (_) => (200, ok({'user': userJson()})),
    'GET /subscription': (_) => (200, ok({'plan': _plans[0], 'status': 'active', 'provider': 'system', 'current_period_end': null})),
    'GET /plans': (_) => (200, ok(_plans)),
    'GET /wallets': (_) => (
      200,
      ok(
        [walletJson('w1', 'Karta', '1000000.00')],
        {
          'totals': [
            {'currency': 'UZS', 'total': '1000000.00'},
          ],
        },
      ),
    ),
    'GET /categories': (_) => (200, ok([categoryJson('c1', 'Kommunal')])),
    ...routes,
  });
  final tokens = InMemoryTokenStorage('1|t');
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => const ProfileScreen(),
        routes: [GoRoute(path: 'sessions', builder: (_, _) => const SessionsScreen())],
      ),
      GoRoute(path: Routes.plans, builder: (_, _) => const PlansScreen()),
      GoRoute(path: Routes.recurring, builder: (_, _) => const RecurringScreen()),
    ],
  );
  await tester.pumpWidget(
    themedRouter(
      router,
      overrides: [
        ...await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz'}),
        externalUrlLauncherProvider.overrideWithValue((uri) async {
          opened?.add(uri);
          return true;
        }),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: backend, retryDelays: const []),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

void main() {
  group('golden', () {
    setUpAll(loadNovaFonts);

    testWidgets('plans', (tester) async {
      await pumpAccount(tester, {}, at: Routes.plans, height: 1300);
      await expectLater(find.byType(PlansScreen), matchesGoldenFile('goldens/plans.png'));
    });

    testWidgets('profile', (tester) async {
      await pumpAccount(tester, {});
      await expectLater(find.byType(ProfileScreen), matchesGoldenFile('goldens/profile.png'));
    });
  });

  testWidgets('edit profile updates the signed-in user', (tester) async {
    final backend = await pumpAccount(tester, {
      'PATCH /profile': (o) => (200, ok({...userJson(name: 'Aziz R.'), 'base_currency': 'USD'})),
    });
    expect(find.text('Aziz Rahimov'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);

    await tester.tap(find.byTooltip('Profilni tahrirlash'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Ismingiz'), 'A');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(backend.called('PATCH /profile'), isEmpty, reason: 'name too short');

    await tester.enterText(find.widgetWithText(TextFormField, 'Ismingiz'), ' Aziz R. ');
    await tester.tap(find.text('UZS').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    expect(backend.body('PATCH /profile'), {'name': 'Aziz R.', 'timezone': 'Asia/Tashkent', 'base_currency': 'USD'});
    expect(find.text('Aziz R.'), findsOneWidget);
    expect(find.text('USD · Asia/Tashkent'), findsOneWidget);
  });

  testWidgets('change password: strength check, then sends both fields', (tester) async {
    final backend = await pumpAccount(tester, {
      'PUT /profile/password': (o) => (200, ok({'message': 'ok'})),
    });
    await tester.tap(find.text('Parolni almashtirish'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Joriy parol'), 'old-pass-1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Yangi parol'), 'short');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(backend.called('PUT /profile/password'), isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Yangi parol'), 'newpass123');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(backend.body('PUT /profile/password'), {
      'current_password': 'old-pass-1',
      'password': 'newpass123',
      'password_confirmation': 'newpass123',
    });
    expect(find.text('Parol o‘zgardi. Boshqa qurilmalardan chiqildi.'), findsOneWidget);
  });

  testWidgets('sessions: this device first and not revocable; others ask first', (tester) async {
    var sessions = [
      {
        'id': 's2',
        'platform': 'android',
        'name': 'Pixel 8',
        'app_version': '1.0.0',
        'last_seen_at': '2026-12-20T10:00:00Z',
        'current': false,
      },
      {'id': 's1', 'platform': 'ios', 'name': 'iPhone 15', 'app_version': '1.0.0', 'last_seen_at': '2026-12-22T10:00:00Z', 'current': true},
    ];
    final backend = await pumpAccount(tester, {
      'GET /sessions': (_) => (200, ok(sessions)),
      'DELETE /sessions/s2': (_) {
        sessions = [sessions[1]];
        return (200, ok(null));
      },
    }, at: Routes.sessions);
    expect(tester.getTopLeft(find.text('iPhone 15')).dy, lessThan(tester.getTopLeft(find.text('Pixel 8')).dy));
    expect(find.text('Shu qurilma'), findsOneWidget);
    expect(find.text('Chiqarish'), findsOneWidget);

    await tester.tap(find.text('Chiqarish'));
    await tester.pumpAndSettle();
    expect(find.text('Pixel 8 qayta kirishi kerak bo‘ladi.'), findsOneWidget);
    await tester.tap(find.text('Chiqarish').last);
    await tester.pumpAndSettle();
    expect(backend.called('DELETE /sessions/s2'), hasLength(1));
    expect(find.text('Pixel 8'), findsNothing);
  });

  testWidgets('plans: current marked, paid plan shows the server message (no fake payment)', (tester) async {
    final backend = await pumpAccount(
      tester,
      {
        'POST /subscription/checkout': (_) => (
          501,
          {
            'success': false,
            'error': {'code': 'NOT_IMPLEMENTED', 'message': 'To‘lov tizimi hali ulanmagan.'},
          },
        ),
      },
      at: Routes.plans,
      height: 1400,
    );
    expect(find.text('Joriy tarif'), findsOneWidget);
    expect(find.text('Bepul'), findsOneWidget);
    expect(find.text('Faol maqsadlar: cheksiz'), findsNWidgets(2));
    expect(find.text('Tanlash'), findsNWidgets(2));

    await tester.tap(find.text('Tanlash').first);
    await tester.pumpAndSettle();
    expect(backend.called('POST /subscription/checkout'), hasLength(1));
    expect(find.text('To‘lov tizimi hali ulanmagan.'), findsOneWidget);
  });

  testWidgets('export: prepare → poll → open the signed link', (tester) async {
    var polls = 0;
    final opened = <Uri>[];
    final backend = await pumpAccount(tester, {
      'POST /account/export': (_) => (202, ok({'id': 'e1', 'status': 'pending', 'download_url': null})),
      'GET /account/exports/e1': (_) {
        polls++;
        return polls < 2
            ? (200, ok({'id': 'e1', 'status': 'processing', 'download_url': null}))
            : (200, ok({'id': 'e1', 'status': 'ready', 'size_bytes': 2048, 'download_url': 'https://api.test/dl?signature=abc'}));
      },
    }, opened: opened);

    // The spinner never settles, so advance in small steps to let Dio's futures complete.
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    await tester.tap(find.text('Arxiv tayyorlash'));
    await settle();
    expect(find.text('Tayyorlanmoqda…'), findsOneWidget);
    expect(polls, 0);
    await tester.pump(const Duration(seconds: 3));
    await settle();
    expect(polls, 1);
    expect(find.text('Tayyorlanmoqda…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await settle();
    expect(polls, 2);
    expect(find.text('Tayyorlanmoqda…'), findsNothing);
    expect(backend.called('POST /account/export'), hasLength(1));
    await tester.tap(find.text('Yuklab olish'));
    await tester.pump();
    expect(opened, [Uri.parse('https://api.test/dl?signature=abc')]);
  });

  testWidgets('delete account: password, grace banner, restore', (tester) async {
    final backend = await pumpAccount(tester, {
      'DELETE /account': (o) =>
          (200, ok({'user': userJson(status: 'pending_deletion', deletionAt: '2026-12-22T10:00:00Z'), 'purge_at': '2027-01-21T10:00:00Z'})),
      'POST /account/restore': (_) => (200, ok(userJson())),
    });
    await tester.ensureVisible(find.text('Hisobni o‘chirish'));
    await tester.tap(find.text('Hisobni o‘chirish'));
    await tester.pumpAndSettle();
    final delete = find.widgetWithText(FilledButton, 'O‘chirish');
    expect(tester.widget<FilledButton>(delete).onPressed, isNull, reason: 'password first');
    await tester.enterText(find.widgetWithText(TextFormField, 'Parol'), 'secret123');
    await tester.pump();
    await tester.tap(delete);
    await tester.pumpAndSettle();

    expect(backend.body('DELETE /account'), {'password': 'secret123'});
    expect(find.textContaining('kuni o‘chiriladi'), findsOneWidget);
    expect(find.textContaining('2027'), findsOneWidget);
    expect(find.text('Hisobni o‘chirish'), findsNothing);

    await tester.tap(find.text('O‘chirishni bekor qilish'));
    await tester.pumpAndSettle();
    expect(backend.called('POST /account/restore'), hasLength(1));
    expect(find.textContaining('kuni o‘chiriladi'), findsNothing);
    expect(find.text('Hisob tiklandi'), findsOneWidget);
  });

  testWidgets('recurring: create monthly rule from its start day; pause from the list', (tester) async {
    var rules = <Map<String, Object?>>[];
    final backend = await pumpAccount(tester, {
      'GET /recurring-transactions': (_) => (200, ok(rules)),
      'POST /recurring-transactions': (o) {
        rules = [ruleJson('r1')];
        return (201, ok(rules.first));
      },
      'PATCH /recurring-transactions/r1': (o) {
        rules = [ruleJson('r1', active: false)];
        return (200, ok(rules.first));
      },
    }, at: Routes.recurring);
    expect(find.text('Takroriy to‘lov yo‘q'), findsOneWidget);

    await tester.tap(find.text('Qo‘shish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(backend.called('POST /recurring-transactions'), isEmpty, reason: 'amount and wallet required');

    await tester.enterText(find.widgetWithText(TextFormField, 'Summa'), '250000');
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karta · UZS').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Izoh'), 'Internet');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    final body = backend.body('POST /recurring-transactions');
    final start = DateTime.parse(body['starts_on']! as String);
    expect(body['type'], 'expense');
    expect(body['amount'], '250000');
    expect(body['wallet_id'], 'w1');
    expect(body['frequency'], 'monthly');
    expect(body['day_of_month'], start.day);
    expect(body['weekdays'], isNull);
    expect(body['auto_create'], isTrue);
    expect(body['note'], 'Internet');
    expect(find.text('Internet'), findsOneWidget);
    expect(find.textContaining('Keyingisi'), findsOneWidget);

    await tester.tap(find.byTooltip('To‘xtatish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('To‘xtatish').last);
    await tester.pumpAndSettle();
    expect(backend.body('PATCH /recurring-transactions/r1'), {'is_active': false});
    expect(find.textContaining('To‘xtatilgan'), findsOneWidget);
  });
}
