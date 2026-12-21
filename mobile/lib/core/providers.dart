import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/env.dart';
import 'l10n/l10n.dart';
import 'network/api_client.dart';
import 'storage/preferences.dart';
import 'storage/token_storage.dart';

/// Overridden in main() after SharedPreferences is loaded (and in tests).
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('override in main()'));

final preferencesProvider = Provider<AppPreferences>((ref) => AppPreferences(ref.watch(sharedPreferencesProvider)));

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

/// Fired by the API client on any 401; the auth controller listens and signs out.
final unauthorizedSignalProvider = NotifierProvider<UnauthorizedSignal, int>(UnauthorizedSignal.new);

class UnauthorizedSignal extends Notifier<int> {
  @override
  int build() => 0;

  void fire() => state++;
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokens = ref.watch(tokenStorageProvider);
  return ApiClient(
    baseUrl: Env.apiUrl,
    token: tokens.read,
    locale: () => ref.read(localeControllerProvider).languageCode,
    onUnauthorized: () => ref.read(unauthorizedSignalProvider.notifier).fire(),
  );
});

/// App language: saved choice → device language (if supported) → Uzbek.
final localeControllerProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final saved = ref.watch(preferencesProvider).localeCode;
    if (saved != null) return Locale(saved);
    final device = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return NovaLocales.all.firstWhere((l) => l.languageCode == device, orElse: () => NovaLocales.uz);
  }

  Future<void> set(Locale locale) async {
    state = locale;
    await ref.read(preferencesProvider).setLocaleCode(locale.languageCode);
  }
}

final themeModeControllerProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(preferencesProvider).themeMode;

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(preferencesProvider).setThemeMode(mode);
  }
}

/// No automatic provider retries: ApiClient already retries transport failures with the
/// same Idempotency-Key, and screens show an explicit "Try again" (errors appear at once).
Duration? noProviderRetry(int retryCount, Object error) => null;
