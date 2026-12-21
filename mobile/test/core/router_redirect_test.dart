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

  test('signed out → login, public pages allowed', () {
    expect(authRedirect(signedOut, Routes.home), Routes.login);
    expect(authRedirect(signedOut, Routes.money), Routes.login);
    expect(authRedirect(signedOut, Routes.splash), Routes.login);
    expect(authRedirect(signedOut, Routes.login), isNull);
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
