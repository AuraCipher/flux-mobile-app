import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';
import 'auth_provider.dart';
import 'auth_state.dart';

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
      // Task 04: a failed refresh must not blank out the identity the user
      // is already looking at — keep the last valid cached profile and
      // surface the failure as a non-blocking inline error instead.
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load profile. Please try again.',
      );
    }
  }

  /// Drops all cached profile data. Called when the authenticated account
  /// changes (logout, or login as a different user) so the previous
  /// account's profile can never be displayed to another user.
  void reset() => state = const ProfileState();

  /// Task 04 §6.7 — account-switch safety. The profile cache must never
  /// outlive its owning session:
  ///  - leaving a real authenticated session (logout) drops the cache;
  ///  - the state resolving to a DIFFERENT authenticated user drops it, so
  ///    user B never glimpses user A's profile while B's first load is in
  ///    flight.
  /// The previous value guards both branches: a listener attached while a
  /// load is already in flight (cold start, tests) cannot wipe valid data,
  /// and a same-user rebuild (silent token refresh, edit propagation) is a
  /// no-op.
  void syncWithAuth(AsyncValue<AuthState>? prev, AsyncValue<AuthState> next) {
    final wasAuthenticated = prev?.valueOrNull is AuthStateAuthenticated;
    final auth = next.valueOrNull;
    if (auth is AuthStateAuthenticated) {
      final profile = state.profile;
      if (profile != null &&
          auth.userId.isNotEmpty &&
          profile.id != auth.userId) {
        reset();
      }
      return;
    }
    if (wasAuthenticated) reset();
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

  // --- Task 05 — immediate-save profile extras -----------------------------
  //
  // Gender, the AI-generated-profile label, links and banners save as soon
  // as the user acts on them (they are not part of the main form's Save
  // Changes). Failures are rethrown so the calling widget can show the
  // server message next to the control that failed; `isUpdating` stays
  // reserved for the main form.

  Future<void> setGender(String gender) async {
    final updated = await _apiService.updateProfile(gender: gender);
    state = state.copyWith(profile: updated);
  }

  Future<void> setAiGeneratedProfile(bool enabled) async {
    final updated =
        await _apiService.updateProfile(aiGeneratedProfile: enabled);
    state = state.copyWith(profile: updated);
  }

  Future<void> addLink({required String title, required String url}) async {
    final link = await _apiService.createLink(title: title, url: url);
    final profile = state.profile;
    if (profile == null) return;
    state = state.copyWith(
      profile: profile.copyWith(links: [...profile.links, link]),
    );
  }

  Future<void> editLink(
    String id, {
    required String title,
    required String url,
  }) async {
    final link = await _apiService.updateLink(id, title: title, url: url);
    final profile = state.profile;
    if (profile == null) return;
    state = state.copyWith(
      profile: profile.copyWith(
        links: [
          for (final existing in profile.links)
            if (existing.id == id) link else existing,
        ],
      ),
    );
  }

  Future<void> removeLink(String id) async {
    await _apiService.deleteLink(id);
    final profile = state.profile;
    if (profile == null) return;
    state = state.copyWith(
      profile: profile.copyWith(
        links:
            profile.links.where((link) => link.id != id).toList(growable: false),
      ),
    );
  }

  Future<void> addBanner({
    required String kind,
    required String title,
    required String url,
  }) async {
    final banner =
        await _apiService.createBanner(kind: kind, title: title, url: url);
    final profile = state.profile;
    if (profile == null) return;
    state = state.copyWith(
      profile: profile.copyWith(banners: [...profile.banners, banner]),
    );
  }

  Future<void> editBanner(
    String id, {
    required String kind,
    required String title,
    required String url,
  }) async {
    final banner = await _apiService.updateBanner(
      id,
      kind: kind,
      title: title,
      url: url,
    );
    final profile = state.profile;
    if (profile == null) return;
    state = state.copyWith(
      profile: profile.copyWith(
        banners: [
          for (final existing in profile.banners)
            if (existing.id == id) banner else existing,
        ],
      ),
    );
  }

  Future<void> removeBanner(String id) async {
    await _apiService.deleteBanner(id);
    final profile = state.profile;
    if (profile == null) return;
    state = state.copyWith(
      profile: profile.copyWith(
        banners: profile.banners
            .where((banner) => banner.id != id)
            .toList(growable: false),
      ),
    );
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
  final notifier = ProfileNotifier(apiService, authNotifier);

  // (Doc comment on ProfileNotifier.syncWithAuth.)
  ref.listen<AsyncValue<AuthState>>(
    authStateProvider,
    (prev, next) => notifier.syncWithAuth(prev, next),
  );

  return notifier;
});

/// Task 05 — public (shareable) profile lookup for the deep-link viewer.
/// Auto-disposed per username and requires no authentication.
final publicProfileProvider =
    FutureProvider.autoDispose.family<PublicProfile, String>((ref, username) {
  return ref.watch(authApiServiceProvider).getPublicProfile(username);
});
