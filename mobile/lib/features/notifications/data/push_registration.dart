import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'notifications_repository.dart';

/// Where the device push token comes from. Firebase (firebase_messaging) plugs in here once
/// the project's Firebase config exists; until then there is no token and the app relies on
/// the in-app history (the server keeps every notification).
abstract interface class PushTokenSource {
  Future<String?> token();

  Stream<String> get onTokenRefresh;
}

class NoPushTokenSource implements PushTokenSource {
  const NoPushTokenSource();

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

final pushTokenSourceProvider = Provider<PushTokenSource>((ref) => const NoPushTokenSource());

/// Keep alive from the app root: after sign-in (and on token refresh) sends the token to
/// POST /devices. Failures are retried on the next sign-in / refresh — push is best effort.
final pushRegistrationProvider = Provider<void>((ref) {
  final source = ref.watch(pushTokenSourceProvider);
  StreamSubscription<String>? refreshes;

  Future<void> register(String token) async {
    try {
      await ref.read(notificationsRepositoryProvider).registerDevice(ref.read(authRepositoryProvider).device, token);
    } catch (e) {
      debugPrint('push registration failed: $e');
    }
  }

  void sync(AuthState? state) {
    refreshes?.cancel();
    refreshes = null;
    if (state is! Authenticated) return;
    unawaited(source.token().then((t) => t == null ? null : register(t)));
    refreshes = source.onTokenRefresh.listen(register);
  }

  ref.listen(authControllerProvider, (_, next) => sync(next.value), fireImmediately: true);
  ref.onDispose(() => refreshes?.cancel());
});
