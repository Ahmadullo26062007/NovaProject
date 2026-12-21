import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Non-secret app preferences. Secrets (token) never go here — see TokenStorage.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'nova.theme_mode';
  static const _localeKey = 'nova.locale';
  static const _deviceKey = 'nova.device_id';
  static const _userKey = 'nova.cached_user';
  static const _onboardedKey = 'nova.onboarded';

  ThemeMode get themeMode => ThemeMode.values.asNameMap()[_prefs.getString(_themeKey)] ?? ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);

  String? get localeCode => _prefs.getString(_localeKey);

  Future<void> setLocaleCode(String code) => _prefs.setString(_localeKey, code);

  /// Stable per-install id; the server issues one token per device.
  String get deviceId {
    final existing = _prefs.getString(_deviceKey);
    if (existing != null) return existing;
    final id = const Uuid().v7();
    _prefs.setString(_deviceKey, id);
    return id;
  }

  /// Onboarding is shown once per install.
  bool get onboarded => _prefs.getBool(_onboardedKey) ?? false;

  Future<void> setOnboarded() => _prefs.setBool(_onboardedKey, true);

  /// Last known profile (no secrets) so the app can start offline.
  String? get cachedUser => _prefs.getString(_userKey);

  Future<void> setCachedUser(String? json) => json == null ? _prefs.remove(_userKey) : _prefs.setString(_userKey, json);
}
