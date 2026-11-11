import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/refresh_coordinator.dart'
    show AuthRefreshResult, RefreshCoordinator, refreshCoordinatorProvider;
import '../../../core/storage/auth_storage.dart';

// Backward-compatible re-export: AuthRefreshResult moved to core (shared
// refresh contract used by the interceptor and the coordinator too).
export '../../../core/network/refresh_coordinator.dart' show AuthRefreshResult;

class AuthRepository {
  final Dio _dio;
  final AuthStorage _storage;

  /// Shared single-flight runner — THE SAME instance the HTTP 401
  /// interceptor uses, so a WS/background refresh never POSTs in parallel
  /// with an interceptor recovery (the backend reads a second POST with
  /// the same refresh token as token reuse and revokes ALL sessions).
  final RefreshCoordinator _refreshCoordinator;

  AuthRepository(this._dio, this._storage, this._refreshCoordinator);

  /// Login with email/username and password.
  Future<AuthLoginResult> login(String login, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'login': login,
      'password': password,
    });

    if (response.statusCode == 200) {
      final data = response.data['data'] as Map<String, dynamic>;

      // Soft-deleted account logging in inside the 7-day recovery window:
      // the backend issues tokens but flags the session with
      // requiresRecovery. Do NOT auto-restore — surface the choice to the
      // user via the login screen's dialog. The email from the response is
      // needed by /auth/recover when the user confirms (they may have typed
      // a username to log in).
      if (data['requiresRecovery'] == true) {
        final email =
            (data['user'] as Map<String, dynamic>)['email'] as String?;
        throw AuthException(
          'This account is scheduled for deletion.',
          'REQUIRES_RECOVERY',
          email,
        );
      }

      return AuthLoginResult(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String? ?? _extractRefreshToken(response) ?? '',
        user: data['user'] as Map<String, dynamic>,
      );
    }

    throw _parseError(response);
  }

  /// Restores a soft-deleted account (7-day recovery window).
  /// Throws [AuthException] if recovery is rejected (wrong password,
  /// window expired, nothing to recover).
  Future<void> recoverAccount({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post('/auth/recover', data: {
        'email': email,
        'password': password,
      });
      if (response.statusCode != 200) {
        throw _parseError(response);
      }
    } on DioException catch (e) {
      final err = e.error;
      if (err is ApiException) {
        throw AuthException(err.message, err.code);
      }
      throw AuthException(
        'Unable to reactivate your account. Please try again.',
        'RECOVERY_FAILED',
      );
    }
  }

  /// Refresh access token using stored refresh token.
  ///
  /// Single-flight via the shared [RefreshCoordinator]: concurrent callers
  /// (HTTP 401 recovery, WS re-auth, this background refresh) share ONE
  /// POST /auth/refresh. The rotated pair is persisted here, once, before
  /// the result reaches any caller.
  Future<AuthRefreshResult> refresh() =>
      _refreshCoordinator.run(_runRefresh);

  Future<AuthRefreshResult> _runRefresh() async {
    // Read at POST time: another path may have rotated the token just
    // before this refresh started — never reuse a captured stale token.
    final refreshToken = await _storage.refreshToken;
    if (refreshToken == null) {
      throw AuthException('No refresh token available', 'NO_REFRESH_TOKEN');
    }

    final response = await _dio.post('/auth/refresh', data: {
      'refreshToken': refreshToken,
    });

    if (response.statusCode == 200) {
      final data = response.data['data'] as Map<String, dynamic>;
      final result = AuthRefreshResult(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String? ??
            _extractRefreshToken(response) ??
            refreshToken,
      );
      await _storage.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      return result;
    }

    if (response.statusCode == 401) {
      // Definitive rejection (revoked/reused token) — wipe the session.
      await _storage.clear();
    }

    throw _parseError(response);
  }

  /// Logout — invalidate refresh token server-side.
  Future<void> logout() async {
    try {
      final refreshToken = await _storage.refreshToken;
      if (refreshToken != null) {
        await _dio.post('/auth/logout', data: {
          'refreshToken': refreshToken,
        });
      }
    } catch (_) {
      // Logout is best-effort; clear local state regardless
    }
    await _storage.clear();
  }

  /// Get cached user data from storage.
  Future<Map<String, dynamic>?> getCachedUser() => _storage.userData;

  /// Extract refresh token from Set-Cookie header.
  String? _extractRefreshToken(Response response) {
    final setCookie = response.headers.value('set-cookie');
    if (setCookie != null) {
      final match = RegExp(r'refreshToken=([^;]+)').firstMatch(setCookie);
      if (match != null) return match.group(1);
    }
    return null;
  }

  AuthException _parseError(Response response) {
    final body = response.data is Map ? response.data as Map : <String, dynamic>{};
    final message = body['error'] as String? ?? 'An error occurred';
    final code = body['code'] as String?;
    return AuthException(message, code);
  }
}

// --- Result Types ---

class AuthLoginResult {
  final String accessToken;
  final String refreshToken;
  final Map<String, dynamic> user;

  AuthLoginResult({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });
}

// AuthRefreshResult moved to core/network/refresh_coordinator.dart (shared
// by the interceptor too) and is re-exported above for compatibility.

class AuthException implements Exception {
  final String message;
  final String? code;

  /// Extra context for specific codes — e.g. REQUIRES_RECOVERY carries the
  /// account email (the user may have logged in with their username).
  final String? email;

  AuthException(this.message, [this.code, this.email]);

  @override
  String toString() => 'AuthException($code): $message';
}

// --- Provider ---

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final storage = ref.watch(authStorageProvider);
  final refreshCoordinator = ref.watch(refreshCoordinatorProvider);
  return AuthRepository(dio, storage, refreshCoordinator);
});
