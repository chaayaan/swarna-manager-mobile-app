import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the auth token in secure storage and keeps an in-memory copy
/// so the Dio interceptor does not hit the keystore on every request.
class TokenStorage {
  static const _key = 'auth_token';
  final FlutterSecureStorage _storage;
  String? _cached;
  bool _loaded = false;

  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<String?> read() async {
    if (_loaded) return _cached;
    try {
      _cached = await _storage.read(key: _key);
    } catch (_) {
      _cached = null;
    }
    _loaded = true;
    return _cached;
  }

  Future<void> save(String token) async {
    _cached = token;
    _loaded = true;
    await _storage.write(key: _key, value: token);
  }

  Future<void> clear() async {
    _cached = null;
    _loaded = true;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}
