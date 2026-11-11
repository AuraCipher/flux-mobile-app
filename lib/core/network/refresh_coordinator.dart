import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The result of one successful token refresh — the shared contract of
/// every refresh path. Lives here (core) so the interceptor, repository
/// and coordinator can share it without core→features imports.
class AuthRefreshResult {
  final String accessToken;
  final String refreshToken;
  AuthRefreshResult({required this.accessToken, required this.refreshToken});
}

/// Single-flight task runner shared by every token-refresh path (HTTP 401
/// recovery, WS re-auth, background silent refresh).
///
/// The backend rotates the refresh token on every use, so two concurrent
/// refreshes presenting the same stored token read as token reuse and
/// revoke ALL sessions (the forced-logout incident). [run] guarantees one
/// POST /auth/refresh per refresh event: the first caller's task executes;
/// concurrent callers share its result (or its failure). A caller arriving
/// after the in-flight task settled starts a fresh refresh with the
/// freshly rotated token — sequential refreshes are legitimate.
///
/// Deliberately generic and dependency-free: dioProvider (interceptor
/// wiring) and authRepositoryProvider both need THE SAME instance, and
/// importing the auth layer here (or reading auth providers from
/// dioProvider's ref) would recreate the import/provider cycle Riverpod's
/// debug mode rejects with CircularDependencyError. Both sides receive
/// this object via [refreshCoordinatorProvider] and submit their own
/// refresh task; only the first submitted task per refresh event runs.
class RefreshCoordinator {
  /// The refresh currently in flight, shared by concurrent callers.
  /// Typed loosely so the coordinator stays independent of the auth layer;
  /// all callers of one refresh event submit the same task type, so the
  /// cast below always holds.
  Future<Object?>? _inFlight;

  /// Runs [task] as the single refresh: if a refresh is already in
  /// flight, its future is returned instead of starting a new POST.
  Future<T> run<T>(Future<T> Function() task) {
    final existing = _inFlight;
    if (existing != null) return existing as Future<T>;

    // Register in-flight BEFORE starting the work so even a
    // synchronously settling task (test fakes) cannot leave a stale
    // future behind for the next caller to reuse.
    final completer = Completer<T>();
    _inFlight = completer.future;
    unawaited(
      task().then(
        completer.complete,
        onError: completer.completeError,
      ).whenComplete(() {
        // Free the slot once this refresh settles (success or failure) so
        // the next caller starts a fresh refresh with the rotated token.
        _inFlight = null;
      }),
    );
    return completer.future;
  }
}

/// Dependency-free provider: dioProvider (interceptor wiring) and
/// authRepositoryProvider read this same instance without any provider
/// depending on the other.
final refreshCoordinatorProvider =
    Provider<RefreshCoordinator>((ref) => RefreshCoordinator());
