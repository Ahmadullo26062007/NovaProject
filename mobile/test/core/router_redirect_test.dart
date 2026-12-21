import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/router/app_router.dart';
import 'package:nova/features/auth/data/user.dart';
import 'package:nova/features/auth/presentation/auth_controller.dart';

void main() {
  const user = User(id: 'u1', name: 'Aziz Rahimov', locale: 'uz', timezone: 'Asia/Tashkent', baseCurrency: 'UZS');
  const loading = AsyncLoading<AuthState>();
  const signedIn = AsyncData<AuthState>(Authenticated(user));
  const signedOut = AsyncData<AuthState>(Unauthenticated());

  test('unknown session → splash', () {
    expect(authRedirect(loading, Routes.home), Routes.splash);
    expect(authRedirect(loading, Routes.splash), isNull);
    expect(authRedirect(AsyncError<AuthState>(Exception(), StackTrace.empty), Routes.money), Routes.splash);
  });

  test('first run, signed out → onboarding', () {
    expect(authRedirect(signedOut, Routes.home, onboarded: false), Routes.onboarding);
    expect(authRedirect(signedOut, Routes.onboarding, onboarded: false), isNull);
    expect(authRedirect(signedOut, Routes.register, onboarded: false), isNull);
  });

  test('signed in never sees auth pages', () {
    for (final page in [Routes.onboarding, Routes.register, Routes.verify, Routes.forgot, Routes.reset]) {
      expect(authRedirect(signedIn, page), Routes.home, reason: page);
    }
  });

  test('signed out → login, public pages allowed', () {
    expect(authRedirect(signedOut, Routes.home), Routes.login);
    expect(authRedirect(signedOut, Routes.money), Routes.login);
    expect(authRedirect(signedOut, Routes.splash), Routes.login);
    expect(authRedirect(signedOut, Routes.login), isNull);
    expect(authRedirect(signedOut, Routes.forgot), isNull);
  });

  test('signed in → leaves splash/login, stays elsewhere', () {
    expect(authRedirect(signedIn, Routes.login), Routes.home);
    expect(authRedirect(signedIn, Routes.splash), Routes.home);
    expect(authRedirect(signedIn, Routes.planner), isNull);
  });

  test('first name for greetings', () {
    expect(user.firstName, 'Aziz');
  });
}
