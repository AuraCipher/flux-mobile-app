import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'secure_storage.dart';

/// Manages auth-specific secure storage keys.
class AuthStorage {
  final SecureStorage _storage;

  AuthStorage(this._storage);

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';
  static const _userKey = 'auth_user_data';
  static const _rememberMeKey = 'auth_remember_me';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    bool persist = true,
  }) async {
    if (persist) {
      await _storage.write(_accessTokenKey, accessToken);
      await _storage.write(_refreshTokenKey, refreshToken);
    }
  }

  Future<void> setRememberMe(bool value) async {
    await _storage.write(_rememberMeKey, value.toString());
  }

  Future<bool> get rememberMe async {
    final value = await _storage.read(_rememberMeKey);
    return value == 'true';
  }

  Future<String?> get accessToken => _storage.read(_accessTokenKey);
  Future<String?> get refreshToken => _storage.read(_refreshTokenKey);

  Future<void> saveUserData(Map<String, dynamic> user) async {
    await _storage.write(_userKey, jsonEncode(user));
  }

  Future<Map<String, dynamic>?> get userData async {
    final data = await _storage.read(_userKey);
    if (data == null) return null;
    return jsonDecode(data) as Map<String, dynamic>;
  }

  Future<void> clear() async {
    await _storage.delete(_accessTokenKey);
    await _storage.delete(_refreshTokenKey);
    await _storage.delete(_userKey);
  }
}

final authStorageProvider = Provider<AuthStorage>((ref) {
  final secureStorage = SecureStorage(ref.watch(secureStorageProvider));
  return AuthStorage(secureStorage);
});
