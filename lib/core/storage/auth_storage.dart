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
  static const _sessionKey = 'auth_session_flag';
  static const _cachedAtKey = 'auth_cached_at';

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

  /// Store a session flag + cached user data with a timestamp.
  /// Call this after successful login or after verifying tokens are fresh.
  Future<void> setSession({required Map<String, dynamic> user}) async {
    await _storage.write(_sessionKey, 'true');
    await saveUserData(user);
    await _storage.write(_cachedAtKey, DateTime.now().toIso8601String());
  }

  /// Whether the user has a cached session (fast, no network).
  Future<bool> get hasCachedSession async {
    final flag = await _storage.read(_sessionKey);
    return flag == 'true';
  }

  /// Get cached user and timestamp.
  Future<({Map<String, dynamic>? user, DateTime? cachedAt})> getCachedSession() async {
    final user = await userData;
    final cachedAtStr = await _storage.read(_cachedAtKey);
    return (user: user, cachedAt: cachedAtStr != null ? DateTime.parse(cachedAtStr) : null);
  }

  /// Clear all session data — tokens, user, session flag, timestamp.
  Future<void> clearSession() async {
    await _storage.delete(_sessionKey);
    await _storage.delete(_cachedAtKey);
    await clear();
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
