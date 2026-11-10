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

  /// True when this login restored a soft-deleted account (7-day window).
  final bool wasRecovered;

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
    this.wasRecovered = false,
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
    bool? wasRecovered,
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
      wasRecovered: wasRecovered ?? this.wasRecovered,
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
      wasRecovered: false,
    );

    try {
      // Remember-me is always on (Instagram-style — persist tokens by default)
      final wasRecovered = await _authNotifier.login(
        state.login.trim(),
        state.password,
        persist: true,
      );

      await _authStorage.setRememberMe(true);

      state = state.copyWith(isSubmitting: false, wasRecovered: wasRecovered);
      return true;
    } on AuthException catch (e) {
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
