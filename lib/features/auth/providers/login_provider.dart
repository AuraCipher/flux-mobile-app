import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/network/api_exception.dart';
import 'auth_provider.dart';
import 'auth_repository.dart';

class LoginFormState {
  final String login;
  final String password;
  final bool isSubmitting;
  final String? loginError;
  final String? passwordError;
  final String? generalError;
  final bool isFormValid;
  final bool loginTouched;
  final bool passwordTouched;
  final bool verificationRequired;

  /// True when the last login hit a soft-deleted account (7-day window) and
  /// the recovery dialog should be shown.
  final bool requiresRecovery;

  /// Account email for the recovery call (user may have logged in by username).
  final String? recoveryEmail;

  const LoginFormState({
    this.login = '',
    this.password = '',
    this.isSubmitting = false,
    this.loginError,
    this.passwordError,
    this.generalError,
    this.isFormValid = false,
    this.loginTouched = false,
    this.passwordTouched = false,
    this.verificationRequired = false,
    this.requiresRecovery = false,
    this.recoveryEmail,
  });

  LoginFormState copyWith({
    String? login,
    String? password,
    bool? isSubmitting,
    String? loginError,
    String? passwordError,
    String? generalError,
    bool? isFormValid,
    bool? loginTouched,
    bool? passwordTouched,
    bool? verificationRequired,
    bool? requiresRecovery,
    String? recoveryEmail,
  }) {
    return LoginFormState(
      login: login ?? this.login,
      password: password ?? this.password,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      loginError: loginError,
      passwordError: passwordError,
      generalError: generalError,
      isFormValid: isFormValid ?? this.isFormValid,
      loginTouched: loginTouched ?? this.loginTouched,
      passwordTouched: passwordTouched ?? this.passwordTouched,
      verificationRequired: verificationRequired ?? this.verificationRequired,
      requiresRecovery: requiresRecovery ?? this.requiresRecovery,
      recoveryEmail: recoveryEmail ?? this.recoveryEmail,
    );
  }
}

class LoginNotifier extends StateNotifier<LoginFormState> {
  final AuthNotifier _authNotifier;
  final AuthStorage _authStorage;

  LoginNotifier(this._authNotifier, this._authStorage)
      : super(const LoginFormState());

  void onLoginChanged(String value) {
    state = state.copyWith(
      login: value,
      loginTouched: true,
      generalError: null,
    );
    _updateFormValid();
  }

  void onPasswordChanged(String value) {
    state = state.copyWith(
      password: value,
      passwordTouched: true,
      generalError: null,
    );
    _updateFormValid();
  }

  void _updateFormValid() {
    final loginOk = state.login.trim().isNotEmpty;
    final passwordOk = state.password.isNotEmpty;
    state = state.copyWith(isFormValid: loginOk && passwordOk);
  }

  Future<bool> submit() async {
    state = state.copyWith(
      isSubmitting: true,
      generalError: null,
      verificationRequired: false,
      requiresRecovery: false,
    );

    try {
      // Remember-me is always on (Instagram-style — persist tokens by default)
      await _authNotifier.login(
        state.login.trim(),
        state.password,
        persist: true,
      );

      await _authStorage.setRememberMe(true);

      state = state.copyWith(isSubmitting: false);
      return true;
    } on AuthException catch (e) {
      if (e.code == 'REQUIRES_RECOVERY') {
        // Deleted account inside the 7-day window — show the recovery
        // dialog instead of an error banner.
        state = state.copyWith(
          isSubmitting: false,
          requiresRecovery: true,
          recoveryEmail: e.email,
          generalError: null,
        );
        return false;
      }
      state = state.copyWith(
        isSubmitting: false,
        generalError: e.message,
        verificationRequired: e.code == 'VERIFICATION_REQUIRED',
      );
      return false;
    } on ApiException catch (e) {
      final mapped = _mapError(e);
      state = state.copyWith(
        isSubmitting: false,
        generalError: mapped,
        verificationRequired: e.code == 'VERIFICATION_REQUIRED',
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }

  /// User confirmed the recovery dialog: restore the account, then log in
  /// normally with the credentials already on the form.
  Future<bool> confirmRecovery() async {
    state = state.copyWith(
      isSubmitting: true,
      generalError: null,
      requiresRecovery: false,
    );
    try {
      await _authNotifier.recoverAndLogin(
        state.recoveryEmail ?? '',
        state.password,
      );
      await _authStorage.setRememberMe(true);
      state = state.copyWith(isSubmitting: false);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isSubmitting: false, generalError: e.message);
      return false;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, generalError: _mapError(e));
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }

  /// User declined the recovery dialog: stay on the form, nothing changes.
  /// The account stays deactivated and is anonymized when the window ends.
  void dismissRecovery() {
    state = state.copyWith(requiresRecovery: false, isSubmitting: false);
  }

  String _mapError(ApiException e) {
    switch (e.code) {
      case 'INVALID_CREDENTIALS':
        return 'Incorrect email/username or password';
      case 'VERIFICATION_REQUIRED':
        return 'Please verify your email before logging in';
      case 'RATE_LIMITED':
        return 'Too many login attempts. Please wait and try again.';
      case 'TIMEOUT':
        return 'Connection timed out. Please check your internet.';
      default:
        return e.message;
    }
  }

  void reset() {
    state = const LoginFormState();
  }
}

final loginProvider =
    StateNotifierProvider<LoginNotifier, LoginFormState>((ref) {
  final authNotifier = ref.watch(authStateProvider.notifier);
  final authStorage = ref.watch(authStorageProvider);
  return LoginNotifier(
    authNotifier,
    authStorage,
  );
});
