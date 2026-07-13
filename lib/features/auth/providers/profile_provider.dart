import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import 'auth_provider.dart';

class ProfileState {
  final bool isLoading;
  final UserProfile? profile;
  final String? error;
  final bool isUpdating;

  const ProfileState({
    this.isLoading = true,
    this.profile,
    this.error,
    this.isUpdating = false,
  });

  ProfileState copyWith({
    bool? isLoading,
    UserProfile? profile,
    String? error,
    bool? isUpdating,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      error: error,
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

  Future<bool> updateProfile({
    String? displayName,
    String? username,
    String? avatarUrl,
    String? bio,
  }) async {
    state = state.copyWith(isUpdating: true, error: null);
    try {
      final updated = await _apiService.updateProfile(
        displayName: displayName,
        username: username,
        avatarUrl: avatarUrl,
        bio: bio,
      );
      state = ProfileState(isLoading: false, profile: updated, isUpdating: false);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isUpdating: false, error: e.message);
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
