import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/auth_storage.dart';
import '../../features/auth/providers/auth_provider.dart' show authStateProvider;
import 'auth_interceptor.dart';
import 'error_interceptor.dart';
import 'refresh_coordinator.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      // Set API_BASE_URL via --dart-define:
      //   Android emulator: http://10.0.2.2:5000 (default)
      //   iOS simulator:    http://localhost:5000
      //   Physical device:  http://<your-local-ip>:5000
      //   Production:       https://api.flux.app
      baseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://192.168.0.107:5000',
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

  // Auth interceptor second (injects Bearer token, handles 401 refresh).
  // Its refresh runs through the shared single-flight RefreshCoordinator —
  // the SAME instance AuthRepository uses — so the HTTP 401 recovery, the
  // WS re-auth and the background silent refresh share ONE POST
  // /auth/refresh (the backend revokes ALL sessions when the same refresh
  // token is used twice).
  // NOTE: never read authRepositoryProvider from this ref here — the
  // repository watches dioProvider, and Riverpod's debug cycle detection
  // rejects that read with CircularDependencyError. The coordinator
  // decouples the two sides instead.
  final authStorage = ref.read(authStorageProvider);
  dio.interceptors.add(AuthInterceptor(
    storage: authStorage,
    dio: dio,
    refreshCoordinator: ref.read(refreshCoordinatorProvider),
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
