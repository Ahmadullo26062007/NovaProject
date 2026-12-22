import 'package:flutter/foundation.dart';

/// Build-time configuration. Override with
///   flutter run --dart-define=NOVA_API_URL=https://api.nova.uz/api/v1
abstract final class Env {
  static const _apiUrl = String.fromEnvironment('NOVA_API_URL');

  static String get apiUrl => resolveApiUrl(defined: _apiUrl, web: kIsWeb, release: kReleaseMode, page: Uri.base);

  /// A release web build is served by the API's own nginx (infra/deploy), so it calls `/api/v1`
  /// on the domain it was loaded from.
  @visibleForTesting
  static String resolveApiUrl({required String defined, required bool web, required bool release, required Uri page}) {
    if (defined.isNotEmpty) return defined;
    if (web && release) return '${page.origin}/api/v1';
    // Local backend (`php artisan serve`): the Android emulator reaches the host via 10.0.2.2.
    if (!web && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000/api/v1';
    return 'http://127.0.0.1:8000/api/v1';
  }

  static const appVersion = '1.0.0';
}
