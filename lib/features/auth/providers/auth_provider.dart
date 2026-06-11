import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_state.dart';
import 'auth_repository.dart';
import '../../../core/storage/auth_storage.dart';

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    return _checkAuth();
  }

  Future<AuthState> _checkAuth() async {
    final repository = ref.read(authRepositoryProvider);
    try {
      final result = await repository.refresh();
      final user = await repository.getCachedUser();

      await ref.read(authStorageProvider).saveTokens(
            accessToken: result.accessToken,
            refreshToken: result.refreshToken,
          );

      return AuthState.authenticated(
        accessToken: result.accessToken,
        userId: user?['id'] as String? ?? '',
        email: user?['email'] as String? ?? '',
        username: user?['username'] as String? ?? '',
        displayName: user?['displayName'] as String?,
        avatarUrl: user?['avatarUrl'] as String?,
      );
    } catch (_) {
      return const AuthState.unauthenticated();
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

      await ref.read(authStorageProvider).saveUserData(result.user);

      state = AsyncData(
        AuthState.authenticated(
          accessToken: result.accessToken,
          userId: result.user['id'] as String,
          email: result.user['email'] as String,
          username: result.user['username'] as String,
          displayName: result.user['displayName'] as String?,
          avatarUrl: result.user['avatarUrl'] as String?,
        ),
      );
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).logout();
      state = const AsyncData(AuthState.unauthenticated());
    } catch (_) {
      await ref.read(authStorageProvider).clear();
      state = const AsyncData(AuthState.unauthenticated());
    }
  }
}

final authStateProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
