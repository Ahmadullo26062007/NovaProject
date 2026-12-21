import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/app.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/core/storage/token_storage.dart';
import 'package:nova/features/auth/presentation/login_screen.dart';
import 'package:nova/features/auth/presentation/onboarding_screen.dart';
import 'package:nova/features/auth/presentation/register_screen.dart';
import 'package:nova/features/auth/presentation/reset_password_screen.dart';
import 'package:nova/features/auth/presentation/verify_screen.dart';
import 'package:nova/features/home/home_screen.dart';

import '../helpers/test_app.dart';

typedef Reply = (int, Object);

/// Scripted backend: `routes['POST /auth/register']` returns a reply for the request body.
class FakeBackend implements HttpClientAdapter {
  FakeBackend(this.routes);

  final Map<String, Reply Function(Map<String, Object?> body)> routes;
  final calls = <String, List<Map<String, Object?>>>{};

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final key = '${o.method} ${o.path}';
    final body = o.data is Map ? (o.data as Map).cast<String, Object?>() : <String, Object?>{};
    calls.putIfAbsent(key, () => []).add(body);
    final handler = routes[key];
    final (status, json) = handler == null
        ? (
            404,
            {
              'success': false,
              'error': {'code': 'NOT_FOUND', 'message': 'x'},
            },
          )
        : handler(body);
    return ResponseBody.fromString(
      jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _user = {'id': 'u1', 'name': 'Aziz Rahimov', 'locale': 'uz', 'timezone': 'Asia/Tashkent', 'base_currency': 'UZS'};
const _ticket = {'identifier': 'a***z@nova.uz', 'channel': 'email', 'expires_in': 300, 'resend_in': 60};
Reply ok(Object? data) => (200, {'success': true, 'data': data});
Reply fail(int status, String code, String message, [Map<String, Object?> extra = const {}]) => (
  status,
  {
    'success': false,
    'error': {'code': code, 'message': message, ...extra},
  },
);

final _wallets = {
  'GET /wallets': (_) => (
    200,
    {
      'success': true,
      'data': <Object>[],
      'meta': {
        'totals': [
          {'currency': 'UZS', 'total': '0.00'},
        ],
      },
    },
  ),
};

Future<(FakeBackend, InMemoryTokenStorage)> pumpApp(
  WidgetTester tester,
  Map<String, Reply Function(Map<String, Object?>)> routes, {
  bool onboarded = true,
}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final backend = FakeBackend({..._wallets, ...routes});
  final tokens = InMemoryTokenStorage();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz', 'nova.onboarded': onboarded}),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: backend),
        ),
      ],
      child: const NovaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (backend, tokens);
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('first run: onboarding → register → wrong code → right code → home', (tester) async {
    final (backend, tokens) = await pumpApp(tester, onboarded: false, {
      'POST /auth/register': (_) => (
        201,
        {
          'success': true,
          'data': {'otp': _ticket},
        },
      ),
      'POST /auth/otp/verify': (b) =>
          b['code'] == '123456' ? ok({'token': '2|new', 'user': _user}) : fail(422, 'INVALID_OTP', 'Kod noto‘g‘ri yoki muddati o‘tgan.'),
    });

    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.tap(find.text('Keyingi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keyingi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boshlash'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    // Client-side validation first: nothing is sent.
    await tester.enterText(field('Ismingiz'), 'A');
    await tester.enterText(field('Email yoki telefon'), 'not-an-email@');
    await tester.enterText(field('Parol'), 'short');
    await tester.tap(find.text('Davom etish'));
    await tester.pumpAndSettle();
    expect(find.text('Ism kamida 2 harf bo‘lsin'), findsOneWidget);
    expect(find.text('To‘g‘ri email yoki +998 bilan telefon kiriting'), findsOneWidget);
    expect(find.text('Kamida 8 belgi: harf va raqam bo‘lsin'), findsOneWidget);
    expect(backend.calls['POST /auth/register'], isNull);

    await tester.enterText(field('Ismingiz'), 'Aziz Rahimov');
    await tester.enterText(field('Email yoki telefon'), 'aziz@nova.uz');
    await tester.enterText(field('Parol'), 'secret123');
    await tester.tap(find.text('Davom etish'));
    await tester.pumpAndSettle();

    final sent = backend.calls['POST /auth/register']!.single;
    expect(sent['email'], 'aziz@nova.uz');
    expect(sent.containsKey('phone'), isFalse);
    expect(sent['password_confirmation'], 'secret123');
    expect(find.byType(VerifyScreen), findsOneWidget);
    expect(find.textContaining('a***z@nova.uz'), findsOneWidget);
    expect(find.text('Qayta yuborish: 60 s'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '000000'); // auto-submits on 6 digits
    await tester.pumpAndSettle();
    expect(find.text('Kod noto‘g‘ri yoki muddati o‘tgan.'), findsOneWidget);
    expect(await tokens.read(), isNull);

    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.pumpAndSettle();
    expect(await tokens.read(), '2|new');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(backend.calls['POST /auth/otp/verify']!.last['device'], isA<Map<String, Object?>>());
  });

  testWidgets('phone registration sends "phone"; resend becomes available after the countdown', (tester) async {
    final (backend, _) = await pumpApp(tester, {
      'POST /auth/register': (_) => (
        201,
        {
          'success': true,
          'data': {
            'otp': {'identifier': '+99890*****67', 'channel': 'sms', 'expires_in': 300, 'resend_in': 2},
          },
        },
      ),
      'POST /auth/otp/send': (_) => ok({
        'otp': {'identifier': '+99890*****67', 'channel': 'sms', 'expires_in': 300, 'resend_in': 60},
      }),
    });

    await tester.tap(find.text('Ro‘yxatdan o‘tish'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Ismingiz'), 'Aziz');
    await tester.enterText(field('Email yoki telefon'), '90 123 45 67');
    await tester.enterText(field('Parol'), 'secret123');
    await tester.tap(find.text('Davom etish'));
    await tester.pumpAndSettle();

    expect(backend.calls['POST /auth/register']!.single['phone'], '90 123 45 67');
    expect(find.textContaining('SMS'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Kodni qayta yuborish'));
    await tester.pumpAndSettle();
    expect(backend.calls['POST /auth/otp/send']!.single['purpose'], 'register');
    expect(find.text('Yangi kod yuborildi'), findsOneWidget);
    expect(find.text('Qayta yuborish: 60 s'), findsOneWidget);
    // Leave no timers running.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('login of an unverified account goes to the code screen', (tester) async {
    await pumpApp(tester, {
      'POST /auth/login': (_) => fail(403, 'ACCOUNT_NOT_VERIFIED', 'Hisob tasdiqlanmagan.', {
        'details': {'otp': _ticket},
      }),
      'POST /auth/otp/verify': (_) => ok({'token': '3|t', 'user': _user}),
    });

    await tester.enterText(field('Email yoki telefon'), 'aziz@nova.uz');
    await tester.enterText(field('Parol'), 'secret123');
    await tester.tap(find.text('Kirish').last);
    await tester.pumpAndSettle();
    expect(find.byType(VerifyScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '654321');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('forgot password → code + new password → login with a notice', (tester) async {
    final (backend, _) = await pumpApp(tester, {
      'POST /auth/password/forgot': (_) => ok({'message': 'Kod yuborildi'}),
      'POST /auth/password/reset': (b) => b['code'] == '111111'
          ? ok({'message': 'ok'})
          : fail(422, 'VALIDATION_FAILED', 'Xato', {
              'fields': {
                'code': ['Kod noto‘g‘ri.'],
              },
            }),
    });

    await tester.tap(find.text('Parolni unutdingizmi?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'aziz@nova.uz');
    await tester.tap(find.text('Kod yuborish'));
    await tester.pumpAndSettle();
    expect(find.byType(ResetPasswordScreen), findsOneWidget);

    await tester.enterText(field('Tasdiqlash kodi'), '999999');
    await tester.enterText(field('Yangi parol'), 'newpass123');
    await tester.tap(find.text('Parolni saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Kod noto‘g‘ri.'), findsOneWidget);

    await tester.enterText(field('Tasdiqlash kodi'), '111111');
    await tester.tap(find.text('Parolni saqlash'));
    await tester.pumpAndSettle();

    final sent = backend.calls['POST /auth/password/reset']!.last;
    expect(sent['identifier'], 'aziz@nova.uz');
    expect(sent['password_confirmation'], 'newpass123');
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Parol yangilandi. Endi yangi parol bilan kiring.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
