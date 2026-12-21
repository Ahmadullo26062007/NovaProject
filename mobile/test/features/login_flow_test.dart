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
import 'package:nova/features/home/home_screen.dart';
import 'package:nova/features/auth/presentation/login_screen.dart';

import '../helpers/test_app.dart';

/// Fake backend for the end-to-end auth flow.
class FakeBackend implements HttpClientAdapter {
  final calls = <String>[];
  String? loginBody;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add('${o.method} ${o.path}');
    const user = {'id': 'u1', 'name': 'Aziz Rahimov', 'locale': 'uz', 'timezone': 'Asia/Tashkent', 'base_currency': 'UZS'};
    final (int status, Object body) = switch ('${o.method} ${o.path}') {
      'POST /auth/login' when (o.data as Map)['password'] == 'password' => (
        200,
        {
          'success': true,
          'data': {'token': '1|abc', 'user': user},
        },
      ),
      'POST /auth/login' => (
        401,
        {
          'success': false,
          'error': {'code': 'INVALID_CREDENTIALS', 'message': 'Login yoki parol noto‘g‘ri.'},
        },
      ),
      'GET /wallets' => (
        200,
        {
          'success': true,
          'data': [
            {'id': 'w1'},
            {'id': 'w2'},
          ],
          'meta': {
            'totals': [
              {'currency': 'UZS', 'total': '20111000.00'},
            ],
          },
        },
      ),
      'POST /auth/logout' => (200, {'success': true, 'data': null}),
      _ => (
        404,
        {
          'success': false,
          'error': {'code': 'NOT_FOUND', 'message': 'x'},
        },
      ),
    };
    if (o.path == '/auth/login') loginBody = jsonEncode(o.data);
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

void main() {
  testWidgets('sign in with wrong then right password → home shows total balance', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    final tokens = InMemoryTokenStorage();
    final base = await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz', 'nova.onboarded': true});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...base,
          apiClientProvider.overrideWith(
            (ref) => ApiClient(baseUrl: 'http://api.test/api/v1', token: tokens.read, locale: () => 'uz', adapter: backend),
          ),
        ],
        child: const NovaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'demo@nova.local');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
    await tester.tap(find.text('Kirish').last);
    await tester.pumpAndSettle();
    expect(find.text('Login yoki parol noto‘g‘ri.'), findsOneWidget);
    expect(await tokens.read(), isNull);

    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.text('Kirish').last);
    await tester.pumpAndSettle();

    expect(await tokens.read(), '1|abc');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.textContaining('Aziz'), findsOneWidget);
    expect(find.text('20\u00A0111\u00A0000\u00A0so‘m'), findsOneWidget);
    final sent = jsonDecode(backend.loginBody!) as Map<String, Object?>;
    expect((sent['device']! as Map)['platform'], isNotNull);
  });
}
