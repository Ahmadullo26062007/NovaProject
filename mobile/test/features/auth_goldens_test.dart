import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/providers.dart';
import 'package:nova/app.dart';

import '../helpers/test_app.dart';

/// Whole-screen goldens of the sign-in flow (phone size, Uzbek, light).
/// Update: flutter test --update-goldens test/features/auth_goldens_test.dart
void main() {
  setUpAll(loadNovaFonts);

  Future<void> pump(WidgetTester tester, {required bool onboarded}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: await testOverrides(prefs: {'nova.locale': 'uz', 'nova.onboarded': onboarded, 'nova.theme_mode': 'light'}),
        child: const NovaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('onboarding', (tester) async {
    await pump(tester, onboarded: false);
    await expectLater(find.byType(NovaApp), matchesGoldenFile('goldens/onboarding.png'));
  });

  testWidgets('login', (tester) async {
    await pump(tester, onboarded: true);
    await expectLater(find.byType(NovaApp), matchesGoldenFile('goldens/login.png'));
  });

  testWidgets('register', (tester) async {
    await pump(tester, onboarded: true);
    await tester.tap(find.text('Ro‘yxatdan o‘tish'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(NovaApp), matchesGoldenFile('goldens/register.png'));
  });
}
