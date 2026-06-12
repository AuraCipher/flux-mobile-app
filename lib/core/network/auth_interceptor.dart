import 'package:dio/dio.dart';
import '../storage/auth_storage.dart';
import 'refresh_lock.dart';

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
  final RefreshLock _lock = RefreshLock();
  final void Function() _onRefreshFailed;

  AuthInterceptor({
    required AuthStorage storage,
    required Dio dio,
    required void Function() onRefreshFailed,
  })  : _storage = storage,
        _dio = dio,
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
    if (err.response?.statusCode != 401 || _isPublic(err.requestOptions.path)) {
      return handler.next(err);
    }

    try {
      await _lock.synchronized(() async {
        // Check if token was already refreshed by another request
        final currentToken = await _storage.accessToken;
        final requestToken = _extractBearerToken(err.requestOptions);

        if (currentToken != null && currentToken != requestToken) {
          // Token has been refreshed — retry with new token
          err.requestOptions.headers['Authorization'] =
              'Bearer $currentToken';
          final response = await _dio.fetch(err.requestOptions);
          return handler.resolve(response);
        }

        // Need to actually refresh
        final refreshToken = await _storage.refreshToken;
        if (refreshToken == null || refreshToken.isEmpty) {
          _onRefreshFailed();
          return handler.next(err);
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
              _extractRefreshTokenFromResponse(refreshResponse);

          await _storage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken ?? refreshToken,
          );

          // Retry original request with new token
          err.requestOptions.headers['Authorization'] =
              'Bearer $newAccessToken';
          final retryResponse = await _dio.fetch(err.requestOptions);
          return handler.resolve(retryResponse);
        } else {
          _onRefreshFailed();
          return handler.next(err);
        }
      });
    } catch (e) {
      // Network errors (connection lost, timeout) — don't invalidate auth.
      // The user stays in cached state with an offline banner.
      if (e is DioException) {
        switch (e.type) {
          case DioExceptionType.connectionError:
          case DioExceptionType.connectionTimeout:
          case DioExceptionType.sendTimeout:
          case DioExceptionType.receiveTimeout:
            return handler.next(err);
          default:
            break;
        }
      }
      // All other errors — definitive auth failure
      _onRefreshFailed();
      return handler.next(err);
    }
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
