import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/auth_storage.dart';
import '../../features/auth/providers/auth_provider.dart' show authStateProvider;
import 'auth_interceptor.dart';
import 'error_interceptor.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      // Set API_BASE_URL via --dart-define:
      //   Android emulator: http://10.0.2.2:3000 (default)
      //   iOS simulator:    http://localhost:3000
      //   Physical device:  http://<your-local-ip>:3000
      //   Production:       https://api.flux.app
      baseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://192.168.0.107:3000',
      ),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  // Error interceptor first (catches all errors, normalizes to ApiException)
  dio.interceptors.add(ErrorInterceptor());

  // Auth interceptor second (injects Bearer token, handles 401 refresh)
  final authStorage = ref.read(authStorageProvider);
  dio.interceptors.add(AuthInterceptor(
    storage: authStorage,
    dio: dio,
    onRefreshFailed: () {
      // Defer invalidation to avoid circular dependency:
      // dioProvider → authStateProvider → authRepositoryProvider → dioProvider
      Future.microtask(() => ref.invalidate(authStateProvider));
    },
  ));

  // No HTTP log interceptor: it would print request/response bodies, the
  // Authorization header, and set-cookie (refresh-token) headers through
  // debugPrint — AUTH-02, docs/a13.md. Re-adding one must not log bodies,
  // credentials, tokens, cookies, or query parameters.

  return dio;
});
