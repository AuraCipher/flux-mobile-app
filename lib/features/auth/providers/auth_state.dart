import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_state.freezed.dart';

@freezed
sealed class AuthState with _$AuthState {
  /// App just started — checking stored credentials.
  const factory AuthState.initial() = AuthStateInitial;

  /// User is authenticated with tokens and profile data.
  /// [isStale] is true when showing cached data before background refresh completes.
  const factory AuthState.authenticated({
    required String accessToken,
    required String userId,
    required String email,
    required String username,
    String? displayName,
    String? avatarUrl,
    @Default(false) bool isStale,
  }) = AuthStateAuthenticated;

  /// User is not authenticated. Optional [error] message.
  const factory AuthState.unauthenticated([String? error]) =
      AuthStateUnauthenticated;

  /// Auth action in progress (login, logout, refresh).
  const factory AuthState.loading() = AuthStateLoading;
}
