import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the refresh token between launches, so a signed-in user stays signed
/// in. The short-lived access token only ever lives in memory.
abstract interface class TokenStorage {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String? token);
}

/// The Keychain on iOS and encrypted storage on Android.
class SecureTokenStorage implements TokenStorage {
  const SecureTokenStorage();

  static const _key = 'inf_rt';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      // A Keychain that cannot be read only means signing in again.
      return null;
    }
  }

  @override
  Future<void> writeRefreshToken(String? token) async {
    try {
      if (token == null) {
        await _storage.delete(key: _key);
      } else {
        await _storage.write(key: _key, value: token);
      }
    } on Exception {
      // Not fatal: the session still works until the app closes.
    }
  }
}

/// For tests, and for platforms without secure storage.
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> readRefreshToken() async => _token;

  @override
  Future<void> writeRefreshToken(String? token) async => _token = token;
}
