import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'auth_state.dart';
import 'auth_repository.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/network/api_exception.dart';

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    try {
      // Phase 1: Check local cache (instant, no network)
      final storage = ref.read(authStorageProvider);
      final cached = await storage.hasCachedSession;

      if (!cached) {
        return const AuthState.unauthenticated();
      }

      // Read cached user data for instant UI
      final session = await storage.getCachedSession();
      final user = session.user;

      final cachedState = AuthState.authenticated(
        accessToken: '', // Will be replaced by background refresh
        userId: user?['id'] as String? ?? '',
        email: user?['email'] as String? ?? '',
        username: user?['username'] as String? ?? '',
        displayName: user?['displayName'] as String?,
        avatarUrl: user?['avatarUrl'] as String?,
        isStale: true,
      );

      // Emit cached state immediately — UI shows MainShell right away
      state = AsyncData(cachedState);

      // Phase 2: Background refresh (fire and forget, never blocks UI)
      _silentRefresh();

      return cachedState;
    } catch (_) {
      // Secure storage failure — treat as unauthenticated
      return const AuthState.unauthenticated();
    }
  }

  /// Silently refresh tokens in the background.
  /// Never transitions to unauthenticated on network errors —
  /// only on definitive 401 (token revoked, user deleted).
  Future<void> _silentRefresh() async {
    try {
      final repository = ref.read(authRepositoryProvider);
      final storage = ref.read(authStorageProvider);

      final result = await repository.refresh();

      // Tokens are persisted by the repository itself (single rotation
      // point shared with the HTTP interceptor and WS re-auth).
      final user = await storage.userData;

      // Update state with fresh tokens
      state = AsyncData(
        AuthState.authenticated(
          accessToken: result.accessToken,
          userId: user?['id'] as String? ?? '',
          email: user?['email'] as String? ?? '',
          username: user?['username'] as String? ?? '',
          displayName: user?['displayName'] as String?,
          avatarUrl: user?['avatarUrl'] as String?,
          isStale: false,
        ),
      );
    } catch (e) {
      // Network errors — stay in cached state, don't log out
      // ApiException can be direct (e.g. from repository) or wrapped
      // inside DioException.error (via ErrorInterceptor)
      ApiException? apiError;
      if (e is ApiException) {
        apiError = e;
      } else if (e is DioException && e.error is ApiException) {
        apiError = e.error as ApiException;
      } else if (e is DioException) {
        // Raw DioException — check response status directly
        final statusCode = e.response?.statusCode;
        if (statusCode == 401) {
          await ref.read(authStorageProvider).clearSession();
          state = const AsyncData(AuthState.unauthenticated());
          return;
        }
      }

      if (apiError != null) {
        if (apiError.statusCode == 401) {
          // Definitive rejection — token revoked or invalid
          await ref.read(authStorageProvider).clearSession();
          state = const AsyncData(AuthState.unauthenticated());
          return;
        }
        // Other API errors (rate limited, server error, timeout) — stay cached
        return;
      }

      if (e is AuthException && e.code == 'NO_REFRESH_TOKEN') {
        // No stored refresh token — can't refresh
        await ref.read(authStorageProvider).clearSession();
        state = const AsyncData(AuthState.unauthenticated());
        return;
      }

      // Connection errors, timeouts, or unknown errors — stay in cached state
      // Don't log the user out just because network is flaky
    }
  }

  Future<void> login(String login, String password, {bool persist = true}) async {
    state = const AsyncLoading();
    try {
      final repository = ref.read(authRepositoryProvider);
      final result = await repository.login(login, password);

      await ref.read(authStorageProvider).saveTokens(
            accessToken: result.accessToken,
            refreshToken: result.refreshToken,
            persist: persist,
          );

      // Save session cache for offline startup
      await ref.read(authStorageProvider).setSession(user: result.user);

      state = AsyncData(
        AuthState.authenticated(
          accessToken: result.accessToken,
          userId: result.user['id'] as String,
          email: result.user['email'] as String,
          username: result.user['username'] as String,
          displayName: result.user['displayName'] as String?,
          avatarUrl: result.user['avatarUrl'] as String?,
          isStale: false,
        ),
      );
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  /// Restores a soft-deleted account (7-day window), then logs in fresh.
  /// Used by the login screen's recovery dialog. Throws on failure.
  Future<void> recoverAndLogin(
    String email,
    String password, {
    bool persist = true,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    await repository.recoverAccount(email: email, password: password);
    await login(email, password, persist: persist);
  }

  /// Merges edited profile fields into the cached session user data
  /// (`auth_user_data`) and the current authenticated [AuthState].
  ///
  /// Called after a successful profile update so the Profile tab, the top
  /// header and any AuthState readers reflect the edit immediately — and so
  /// the next session restoration (offline startup reads this cache) shows
  /// the updated values without a re-login.
  ///
  /// Contract:
  /// - Only identity fields the UI edits (displayName, username, avatarUrl)
  ///   change; every other field is untouched.
  /// - Access/refresh tokens are never read or written here — token
  ///   persistence stays with the login/refresh paths.
  /// - No-op unless the current state is authenticated (no second auth
  ///   system, no session lifecycle interference).
  Future<void> updateCachedProfile({
    String? displayName,
    String? username,
    String? avatarUrl,
  }) async {
    final current = state.value;
    if (current is! AuthStateAuthenticated) return;

    // 1. Persist the merge into the cached session user data.
    final storage = ref.read(authStorageProvider);
    final cached = await storage.userData ?? <String, dynamic>{};
    final merged = <String, dynamic>{...cached};
    if (displayName != null) merged['displayName'] = displayName;
    if (username != null) merged['username'] = username;
    if (avatarUrl != null) merged['avatarUrl'] = avatarUrl;
    await storage.saveUserData(merged);

    // 2. Update the live authenticated state by rebuilding it explicitly:
    // the generated copyWith types non-nullable fields (username) as
    // String, so it cannot express "leave unchanged". Carrying every field
    // over from the current state preserves the tokens and everything not
    // being edited (email, userId, isStale).
    state = AsyncData(AuthState.authenticated(
      accessToken: current.accessToken,
      userId: current.userId,
      email: current.email,
      username: username ?? current.username,
      displayName: displayName ?? current.displayName,
      avatarUrl: avatarUrl ?? current.avatarUrl,
      isStale: current.isStale,
    ));
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).logout();
      // Clear session flag + tokens + user data
      await ref.read(authStorageProvider).clearSession();
      state = const AsyncData(AuthState.unauthenticated());
    } catch (_) {
      await ref.read(authStorageProvider).clearSession();
      state = const AsyncData(AuthState.unauthenticated());
    }
  }
}

final authStateProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
