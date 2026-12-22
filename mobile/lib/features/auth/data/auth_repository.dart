import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/storage/token_storage.dart';
import 'otp_ticket.dart';
import 'user.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider), ref.watch(tokenStorageProvider), ref.watch(preferencesProvider)),
);

/// Talks to /auth/* (docs/API.md §2.2) and owns the stored token.
class AuthRepository {
  AuthRepository(this._api, this._tokens, this._prefs);

  final ApiClient _api;
  final TokenStorage _tokens;
  final AppPreferences _prefs;

  Future<bool> hasToken() async => (await _tokens.read()) != null;

  User? get cachedUser {
    final raw = _prefs.cachedUser;
    return raw == null ? null : User.decode(raw);
  }

  Map<String, Object?> get device => {'id': _prefs.deviceId, 'platform': _platform, 'name': _deviceName, 'app_version': Env.appVersion};

  Future<User> login(String identifier, String password) async {
    final result = await _api.post('/auth/login', body: {'identifier': identifier.trim(), 'password': password, 'device': device});
    return _signedIn(result.map);
  }

  /// Registration step 1: the server sends an OTP to the email/phone.
  Future<OtpTicket> register({required String name, required String identifier, required String password, required String locale}) async {
    final value = identifier.trim();
    final result = await _api.post(
      '/auth/register',
      body: {
        'name': name.trim(),
        // The register endpoint takes either an email or a phone (not "identifier").
        if (value.contains('@')) 'email': value else 'phone': value,
        'password': password,
        'password_confirmation': password,
        'locale': locale,
      },
    );
    return OtpTicket.fromJson((result.map['otp']! as Map).cast<String, Object?>());
  }

  /// Registration step 2: the code from SMS/email → token.
  Future<User> verifyRegistration(String identifier, String code) async {
    final result = await _api.post(
      '/auth/otp/verify',
      body: {'identifier': identifier.trim(), 'code': code, 'purpose': 'register', 'device': device},
    );
    return _signedIn(result.map);
  }

  Future<OtpTicket> resendOtp(String identifier, OtpPurpose purpose) async {
    final result = await _api.post('/auth/otp/send', body: {'identifier': identifier.trim(), 'purpose': purpose.api});
    return OtpTicket.fromJson((result.map['otp']! as Map).cast<String, Object?>());
  }

  Future<void> forgotPassword(String identifier) async {
    await _api.post('/auth/password/forgot', body: {'identifier': identifier.trim()});
  }

  Future<void> resetPassword({required String identifier, required String code, required String password}) async {
    await _api.post(
      '/auth/password/reset',
      body: {'identifier': identifier.trim(), 'code': code, 'password': password, 'password_confirmation': password},
    );
  }

  Future<User> me() async {
    final result = await _api.get('/auth/me');
    final user = User.fromJson((result.map['user']! as Map).cast<String, Object?>());
    await _prefs.setCachedUser(user.encode());
    return user;
  }

  Future<void> cacheUser(User user) => _prefs.setCachedUser(user.encode());

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
      // Signing out locally must work offline; the server token expires on its own.
    }
    await clear();
  }

  Future<void> clear() async {
    await _tokens.delete();
    await _prefs.setCachedUser(null);
  }

  Future<User> _signedIn(Map<String, Object?> data) async {
    await _tokens.write(data['token']! as String);
    final user = User.fromJson((data['user']! as Map).cast<String, Object?>());
    await _prefs.setCachedUser(user.encode());
    return user;
  }

  static String get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => 'web',
    };
  }

  static String get _deviceName {
    if (kIsWeb) return 'Kunim Web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iPhone',
      _ => 'Desktop',
    };
  }
}
