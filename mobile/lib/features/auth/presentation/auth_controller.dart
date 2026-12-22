import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../data/auth_repository.dart';
import '../data/user.dart';

sealed class AuthState {
  const AuthState();
}

final class Authenticated extends AuthState {
  const Authenticated(this.user);

  final User user;
}

final class Unauthenticated extends AuthState {
  const Unauthenticated({this.sessionExpired = false});

  /// True when the server rejected the token (show "please sign in again").
  final bool sessionExpired;
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

/// Single source of truth for "who is signed in". The router redirects on its changes.
class AuthController extends AsyncNotifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<AuthState> build() async {
    ref.listen(unauthorizedSignalProvider, (_, _) => _expire());

    if (!await _repo.hasToken()) return const Unauthenticated();

    try {
      return Authenticated(await _repo.me());
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthenticated) {
        await _repo.clear();
        return const Unauthenticated(sessionExpired: true);
      }
      // Offline start: keep the user in with the last known profile.
      final cached = _repo.cachedUser;
      if (cached != null) return Authenticated(cached);
      rethrow;
    }
  }

  /// Throws [ApiException] on failure; state is only changed on success, so the login
  /// screen keeps its own loading/error UI and the router does not bounce.
  Future<void> login(String identifier, String password) async {
    final user = await _repo.login(identifier, password);
    state = AsyncData(Authenticated(user));
  }

  Future<void> completeRegistration(String identifier, String code) async {
    final user = await _repo.verifyRegistration(identifier, code);
    state = AsyncData(Authenticated(user));
  }

  /// After a profile change on the server (profile, deletion, restore): keep state and cache in step.
  Future<void> setUser(User user) async {
    await _repo.cacheUser(user);
    state = AsyncData(Authenticated(user));
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncData(Unauthenticated());
  }

  Future<void> _expire() async {
    if (state.value is! Authenticated) return;
    await _repo.clear();
    state = const AsyncData(Unauthenticated(sessionExpired: true));
  }
}
