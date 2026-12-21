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
import 'package:nova/features/goals/goals_screen.dart';
import 'package:nova/features/money/money_screen.dart';

import '../helpers/dashboard_fixture.dart';
import '../helpers/money_fixture.dart';
import '../helpers/test_app.dart';

class _SignedInBackend implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    const user = {'id': 'u1', 'name': 'Demo', 'locale': 'uz', 'timezone': 'Asia/Tashkent', 'base_currency': 'UZS'};
    final Object body = switch (o.path) {
      '/auth/me' => {
        'success': true,
        'data': {'user': user},
      },
      '/dashboard' => {'success': true, 'data': dashboardJson()},
      final path => emptyMoneyRoute(path),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _pumpSignedIn(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final tokens = InMemoryTokenStorage('1|abc');
  await tester.pumpWidget(
    ProviderScope(
      retry: noProviderRetry,
      overrides: [
        ...await testOverrides(tokens: tokens, prefs: {'nova.locale': 'uz'}),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'http://api.test', token: tokens.read, locale: () => 'uz', adapter: _SignedInBackend()),
        ),
      ],
      child: const NovaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, size) in [('phone', const Size(400, 860)), ('wide', const Size(1400, 860))]) {
    testWidgets('$name: tabs switch and settings sheet changes language', (tester) async {
      await _pumpSignedIn(tester, size);

      await tester.tap(find.text('Pul').last);
      await tester.pumpAndSettle();
      expect(find.byType(MoneyScreen), findsOneWidget);

      await tester.tap(find.text('Maqsadlar').last);
      await tester.pumpAndSettle();
      expect(find.byType(GoalsScreen), findsOneWidget);

      await tester.tap(find.text('Asosiy').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Русский'));
      await tester.pumpAndSettle();
      expect(find.text('Деньги'), findsWidgets);
    });
  }
}
