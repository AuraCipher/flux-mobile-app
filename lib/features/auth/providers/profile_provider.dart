import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import 'auth_provider.dart';

class ProfileState {
  final bool isLoading;
  final UserProfile? profile;
  final String? error;

  /// Machine-readable code of the last server error (e.g. `USERNAME_TAKEN`,
  /// `USERNAME_COOLDOWN`) — lets the UI place the error on the right field.
  final String? errorCode;

  /// Field discriminator when the server provides one.
  final String? errorField;
  final bool isUpdating;

  const ProfileState({
    this.isLoading = true,
    this.profile,
    this.error,
    this.errorCode,
    this.errorField,
    this.isUpdating = false,
  });

  ProfileState copyWith({
    bool? isLoading,
    UserProfile? profile,
    String? error,
    String? errorCode,
    String? errorField,
    bool? isUpdating,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      error: error,
      errorCode: errorCode,
      errorField: errorField,
      isUpdating: isUpdating ?? this.isUpdating,
    );
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  final AuthApiService _apiService;
  final AuthNotifier _authNotifier;

  ProfileNotifier(this._apiService, this._authNotifier)
      : super(const ProfileState());

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final profile = await _apiService.getProfile();
      state = ProfileState(isLoading: false, profile: profile);
    } on ApiException catch (e) {
      state = ProfileState(isLoading: false, error: e.message);
    } catch (_) {
      state = const ProfileState(
        isLoading: false,
        error: 'Failed to load profile. Please try again.',
      );
    }
  }

  /// Sends the given profile changes to the backend. Only non-null fields
  /// are sent (the screen passes null for untouched fields), the backend
  /// treats undefined fields as "no change", and on success the edited
  /// identity fields are propagated into the cached session + AuthState via
  /// [AuthNotifier.updateCachedProfile] so the Profile tab and the top
  /// header update without a re-login.
  ///
  /// Returns true when the update succeeded. Duplicate submissions are
  /// ignored while one is in flight.
  Future<bool> updateProfile({
    String? displayName,
    String? username,
    String? avatarUrl,
    String? bio,
  }) async {
    if (state.isUpdating) return false;
    state = state.copyWith(isUpdating: true, error: null);
    try {
      final updated = await _apiService.updateProfile(
        displayName: displayName,
        username: username,
        avatarUrl: avatarUrl,
        bio: bio,
      );
      state = ProfileState(isLoading: false, profile: updated, isUpdating: false);

      // Propagate the changed identity fields (null = unchanged — the
      // merge inside updateCachedProfile keeps them intact).
      await _authNotifier.updateCachedProfile(
        displayName: displayName,
        username: username,
        avatarUrl: avatarUrl,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isUpdating: false,
        error: e.message,
        errorCode: e.code,
        errorField: e.field,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isUpdating: false,
        error: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }

  Future<String?> changePassword(
      String currentPassword, String newPassword) async {
    try {
      await _apiService.changePassword(currentPassword, newPassword);
      return null; // null = success
    } on ApiException catch (e) {
      return _mapPasswordError(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<String?> deleteAccount(String password) async {
    try {
      await _apiService.deleteAccount(password);
      await _authNotifier.logout();
      return null;
    } on ApiException catch (e) {
      return _mapDeleteError(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  String _mapPasswordError(ApiException e) {
    switch (e.code) {
      case 'INVALID_PASSWORD':
        return 'Current password is incorrect';
      case 'RATE_LIMITED':
        return 'Too many attempts. Please wait and try again.';
      default:
        return e.message;
    }
  }

  String _mapDeleteError(ApiException e) {
    switch (e.code) {
      case 'INVALID_PASSWORD':
        return 'Password is incorrect';
      default:
        return e.message;
    }
  }

  void clearError() => state = state.copyWith(error: null);
}

final profileProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  final apiService = ref.watch(authApiServiceProvider);
  final authNotifier = ref.watch(authStateProvider.notifier);
  return ProfileNotifier(apiService, authNotifier);
});
