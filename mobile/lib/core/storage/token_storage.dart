import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the API token lives: Keychain (iOS) / Keystore-backed storage (Android) /
/// encrypted localStorage (web). Kept in memory after the first read.
abstract interface class TokenStorage {
  Future<String?> read();

  Future<void> write(String token);

  Future<void> delete();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'nova.api_token';

  String? _cache;
  bool _loaded = false;

  @override
  Future<String?> read() async {
    if (!_loaded) {
      _cache = await _storage.read(key: _key);
      _loaded = true;
    }
    return _cache;
  }

  @override
  Future<void> write(String token) async {
    _cache = token;
    _loaded = true;
    await _storage.write(key: _key, value: token);
  }

  @override
  Future<void> delete() async {
    _cache = null;
    _loaded = true;
    await _storage.delete(key: _key);
  }
}

class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> delete() async => _token = null;
}
