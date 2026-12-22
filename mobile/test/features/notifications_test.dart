import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/router/routes.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/auth/data/user.dart';
import 'package:nova/features/auth/presentation/auth_controller.dart';
import 'package:nova/features/notifications/data/notification_models.dart';
import 'package:nova/features/notifications/data/push_registration.dart';
import 'package:nova/features/notifications/notifications_screen.dart';
import 'package:nova/features/notifications/presentation/notification_bell.dart';
import 'package:nova/features/notifications/presentation/notification_settings_section.dart';

import '../helpers/fake_backend.dart';
import '../helpers/test_app.dart';

Map<String, Object?> noteJson(
  String id,
  String title, {
  String type = 'reminder',
  String? body,
  Map<String, Object?> data = const {},
  bool read = false,
}) => {
  'id': id,
  'type': type,
  'title': title,
  'body': body,
  'data': data,
  'read_at': read ? '2026-12-22T06:00:00Z' : null,
  'created_at': '2026-12-21T05:00:00Z',
};

Map<String, Object?> pageOk(List<Object?> items, {int unread = 0, String? next}) => ok(items, {
  'unread_count': unread,
  'pagination': {'next_cursor': next},
});

Future<FakeBackend> pumpWith(WidgetTester tester, Map<String, Handler> routes, {String at = Routes.notifications}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend(routes);
  final tokens = InMemoryTokenStorage('1|t');
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (_, _) => const Scaffold(
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(56),
            child: Row(children: [NotificationBell()]),
          ),
          body: SingleChildScrollView(child: NotificationSettingsSection()),
        ),
      ),
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(
        path: Routes.planner,
        builder: (_, _) => const Scaffold(body: Text('PLANNER')),
      ),
      GoRoute(
        path: Routes.money,
        builder: (_, _) => const Scaffold(body: Text('MONEY')),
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

void main() {
  testWidgets('history: unread first look, opening one marks it read and goes to the planner', (tester) async {
    final backend = await pumpWith(tester, {
      'GET /notifications': (_) => (
        200,
        pageOk([
          noteJson('n1', 'Shifokor', data: {'remindable_type': 'task', 'remindable_id': 't1'}),
          noteJson('n2', '“Oziq-ovqat” byudjeti oshib ketdi', type: 'budget_threshold', body: '1 060 000 UZS / 1 000 000 UZS', read: true),
        ], unread: 1),
      ),
      'POST /notifications/n1/read': (_) => (200, ok(noteJson('n1', 'Shifokor', read: true))),
    });

    expect(find.text('Shifokor'), findsOneWidget);
    expect(find.text('1 060 000 UZS / 1 000 000 UZS'), findsOneWidget);
    expect(find.byTooltip('Hammasini o‘qilgan deb belgilash'), findsOneWidget);

    await tester.tap(find.text('Shifokor'));
    await tester.pumpAndSettle();

    expect(backend.called('POST /notifications/n1/read'), hasLength(1));
    expect(find.text('PLANNER'), findsOneWidget);
  });

  testWidgets('mark all read', (tester) async {
    final backend = await pumpWith(tester, {
      'GET /notifications': (_) => (200, pageOk([noteJson('n1', 'A'), noteJson('n2', 'B')], unread: 2)),
      'POST /notifications/read-all': (_) => (200, ok({'updated': 2})),
    });

    await tester.tap(find.byTooltip('Hammasini o‘qilgan deb belgilash'));
    await tester.pumpAndSettle();

    expect(backend.called('POST /notifications/read-all'), hasLength(1));
    expect(find.byTooltip('Hammasini o‘qilgan deb belgilash'), findsNothing);
  });

  testWidgets('empty history', (tester) async {
    await pumpWith(tester, {'GET /notifications': (_) => (200, pageOk([]))});
    expect(find.text('Hozircha bildirishnoma yo‘q'), findsOneWidget);
  });

  testWidgets('bell shows the unread count; settings toggle push and clear quiet hours', (tester) async {
    final backend = await pumpWith(tester, {
      'GET /notifications': (_) => (200, pageOk([noteJson('n1', 'A')], unread: 3)),
      'GET /settings': (_) => (200, ok({'notifications_enabled': true, 'quiet_hours_start': '22:00', 'quiet_hours_end': '07:00'})),
      'PATCH /settings': (o) {
        final body = (o.data as Map).cast<String, Object?>();
        return (
          200,
          ok({
            'notifications_enabled': body['notifications_enabled'] ?? true,
            'quiet_hours_start': body.containsKey('quiet_hours_start') ? body['quiet_hours_start'] : '22:00',
            'quiet_hours_end': body.containsKey('quiet_hours_end') ? body['quiet_hours_end'] : '07:00',
          }),
        );
      },
    }, at: Routes.home);

    expect(find.text('3'), findsOneWidget);
    expect(find.textContaining('22:00 – 07:00'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(backend.body('PATCH /settings'), {'notifications_enabled': false});

    await tester.tap(find.byTooltip('Olib tashlash'));
    await tester.pumpAndSettle();
    expect(backend.body('PATCH /settings'), {'quiet_hours_start': null, 'quiet_hours_end': null});
    expect(find.text('O‘chiq'), findsOneWidget);
  });

  test('where a notification leads', () {
    AppNotification n(String type, [Map<String, Object?> data = const {}]) =>
        AppNotification(id: 'x', type: type, title: 't', data: data, createdAt: DateTime(2026));
    expect(destinationFor(n('reminder', {'remindable_type': 'task'})), Routes.planner);
    expect(destinationFor(n('reminder')), isNull);
    expect(destinationFor(n('budget_threshold')), Routes.money);
    expect(destinationFor(n('debt_due')), Routes.money);
    expect(destinationFor(n('something_new')), isNull);
  });

  test('push token is sent to /devices after sign-in and on refresh', () async {
    final backend = FakeBackend({
      'POST /devices': (_) => (200, ok({'push_enabled': true})),
    });
    final refresh = StreamController<String>();
    final tokens = InMemoryTokenStorage('1|t');
    final container = ProviderContainer(
      overrides: [
        ...await testOverrides(tokens: tokens),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: backend, retryDelays: const []),
        ),
        pushTokenSourceProvider.overrideWithValue(_FakeTokens('first-token', refresh.stream)),
        authControllerProvider.overrideWith(_SignedIn.new),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(refresh.close);

    container.listen(pushRegistrationProvider, (_, _) {});
    await container.read(authControllerProvider.future);
    await pumpEventQueue();
    refresh.add('rotated-token');
    await pumpEventQueue();

    final sent = backend.called('POST /devices').map((r) => (r.data as Map)['fcm_token']).toList();
    expect(sent, ['first-token', 'rotated-token']);
    expect((backend.called('POST /devices').first.data as Map)['id'], isNotNull);
  });
}

class _FakeTokens implements PushTokenSource {
  _FakeTokens(this._token, this.onTokenRefresh);

  final String _token;

  @override
  final Stream<String> onTokenRefresh;

  @override
  Future<String?> token() async => _token;
}

class _SignedIn extends AuthController {
  @override
  Future<AuthState> build() async =>
      Authenticated(User.fromJson(const {'id': 'u1', 'name': 'Aziz', 'locale': 'uz', 'timezone': 'Asia/Tashkent', 'base_currency': 'UZS'}));
}
