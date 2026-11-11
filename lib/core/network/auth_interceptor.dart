import 'package:dio/dio.dart';
import '../storage/auth_storage.dart';
import 'refresh_coordinator.dart';

/// Public endpoints that don't need authentication.
const _publicEndpoints = [
  '/auth/login',
  '/auth/signup',
  '/auth/forgot-password',
  '/auth/reset-password',
  '/auth/recover',
  '/auth/refresh',
  '/health',
];

class AuthInterceptor extends InterceptorsWrapper {
  final AuthStorage _storage;
  final Dio _dio;
  final void Function() _onRefreshFailed;

  /// Shared single-flight refresh runner — THE SAME [RefreshCoordinator]
  /// instance AuthRepository uses, so the interceptor's 401 recovery and
  /// the WS/background refresh paths share ONE POST /auth/refresh. (The
  /// backend revokes ALL sessions when it sees the same refresh token
  /// used twice.)
  final RefreshCoordinator _refreshCoordinator;

  /// Marks a request that already went through one refresh-and-retry cycle.
  /// A second 401 passes through untouched instead of refreshing again,
  /// which prevents infinite refresh loops.
  static const _retriedExtraKey = 'flux_refresh_retried';

  AuthInterceptor({
    required AuthStorage storage,
    required Dio dio,
    required RefreshCoordinator refreshCoordinator,
    required void Function() onRefreshFailed,
  })  : _storage = storage,
        _dio = dio,
        _refreshCoordinator = refreshCoordinator,
        _onRefreshFailed = onRefreshFailed;

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    if (_isPublic(options.path)) {
      return handler.next(options);
    }

    final token = await _storage.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401 ||
        _isPublic(err.requestOptions.path) ||
        err.requestOptions.extra[_retriedExtraKey] == true) {
      return handler.next(err);
    }

    final recovered = await _attemptRecovery(err.requestOptions);
    if (recovered != null) {
      return handler.resolve(recovered);
    }
    return handler.next(err);
  }

  @override
  void onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    final options = response.requestOptions;
    // NOTE: the client's validateStatus accepts every status below 500,
    // so HTTP 401 arrives here (not in onError) — refresh must run here.
    if (response.statusCode != 401 ||
        _isPublic(options.path) ||
        options.extra[_retriedExtraKey] == true) {
      return handler.next(response);
    }

    final recovered = await _attemptRecovery(options);
    if (recovered != null) {
      return handler.resolve(recovered);
    }
    return handler.next(response);
  }

  /// Runs one 401 recovery cycle: reuse a fresher token when another request
  /// already refreshed, otherwise run the shared single-flight refresh and
  /// retry the original request.
  /// Returns the retry [Response], or null when the original response/error
  /// must pass through unchanged.
  ///
  /// Never throws: transport failures resolve to pass-through without
  /// invalidating auth; only definitive failures invoke [_onRefreshFailed].
  Future<Response?> _attemptRecovery(RequestOptions options) async {
    try {
      // Check if token was already refreshed by another request
      final currentToken = await _storage.accessToken;
      final requestToken = _extractBearerToken(options);

      if (currentToken != null && currentToken != requestToken) {
        // Token has been refreshed — retry with new token
        return await _retry(options, currentToken);
      }

      // Single-flight refresh: concurrent callers across ALL paths (this
      // interceptor, WS re-auth, background silent refresh) share one
      // POST /auth/refresh. This path's task persists the rotated pair.
      final result = await _refreshCoordinator.run(() async {
        final refreshToken = await _storage.refreshToken;
        if (refreshToken == null || refreshToken.isEmpty) {
          throw StateError('No refresh token available');
        }

        final refreshResponse = await _dio.post(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
        );

        if (refreshResponse.statusCode == 200) {
          final data =
              refreshResponse.data['data'] as Map<String, dynamic>;
          final newAccessToken = data['accessToken'] as String;
          final newRefreshToken =
              _extractRefreshTokenFromResponse(refreshResponse) ??
                  refreshToken;

          await _storage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
          );

          return AuthRefreshResult(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
          );
        }

        if (refreshResponse.statusCode == 401) {
          // Definitive rejection (invalid/revoked refresh token) — the
          // stored pair is worthless; wipe it like the repository does.
          await _storage.clear();
        }

        // Any non-200 is a definitive failure for this recovery.
        throw StateError(
            'Refresh rejected with status ${refreshResponse.statusCode}');
      });

      return await _retry(options, result.accessToken);
    } catch (e) {
      // Network errors (connection lost, timeout) — don't invalidate auth.
      // The user stays in cached state with an offline banner.
      if (e is DioException) {
        switch (e.type) {
          case DioExceptionType.connectionError:
          case DioExceptionType.connectionTimeout:
          case DioExceptionType.sendTimeout:
          case DioExceptionType.receiveTimeout:
            return null;
          default:
            break;
        }
      }
      // All other errors — definitive auth failure (no refresh token,
      // rejected/revoked refresh token, unexpected failure).
      _onRefreshFailed();
      return null;
    }
  }

  /// Retries [options] once with the refreshed token, marking it with the
  /// retry-once guard so a second 401 passes through (no refresh loops).
  Future<Response> _retry(RequestOptions options, String accessToken) async {
    options.headers['Authorization'] = 'Bearer $accessToken';
    options.extra[_retriedExtraKey] = true;
    return _dio.fetch(options);
  }

  bool _isPublic(String path) {
    return _publicEndpoints.any((endpoint) => path.startsWith(endpoint));
  }

  String? _extractBearerToken(RequestOptions options) {
    final auth = options.headers['Authorization'] as String?;
    if (auth != null && auth.startsWith('Bearer ')) {
      return auth.substring(7);
    }
    return null;
  }

  String? _extractRefreshTokenFromResponse(Response response) {
    // Body is reliable on all platforms (mobile + web). Cookie is web-only.
    final bodyToken = response.data?['data']?['refreshToken'] as String?;
    if (bodyToken != null) return bodyToken;

    final setCookie = response.headers.value('set-cookie');
    if (setCookie != null) {
      final match = RegExp(r'refreshToken=([^;]+)').firstMatch(setCookie);
      if (match != null) return match.group(1);
    }
    return null;
  }
}
