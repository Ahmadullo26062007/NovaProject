import 'package:flutter/foundation.dart';

/// Build-time configuration. Override with
///   flutter run --dart-define=NOVA_API_URL=https://api.nova.uz/api/v1
abstract final class Env {
  static const _apiUrl = String.fromEnvironment('NOVA_API_URL');

  static String get apiUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    // Local backend (`php artisan serve`): the Android emulator reaches the host via 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000/api/v1';
    return 'http://127.0.0.1:8000/api/v1';
  }

  static const appVersion = '1.0.0';
}
