import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';

enum PasswordResetStep { email, sent, token, success }

class PasswordResetState {
  final PasswordResetStep step;
  final String email;
  final String token;
  final String password;
  final String confirmPassword;
  final bool isSubmitting;
  final String? emailError;
  final String? tokenError;
  final String? passwordError;
  final String? confirmError;
  final String? generalError;
  final bool emailTouched;
  final bool tokenTouched;
  final bool passwordTouched;
  final bool confirmTouched;
  final bool isFormValid;

  const PasswordResetState({
    this.step = PasswordResetStep.email,
    this.email = '',
    this.token = '',
    this.password = '',
    this.confirmPassword = '',
    this.isSubmitting = false,
    this.emailError,
    this.tokenError,
    this.passwordError,
    this.confirmError,
    this.generalError,
    this.emailTouched = false,
    this.tokenTouched = false,
    this.passwordTouched = false,
    this.confirmTouched = false,
    this.isFormValid = false,
  });

  PasswordResetState copyWith({
    PasswordResetStep? step,
    String? email,
    String? token,
    String? password,
    String? confirmPassword,
    bool? isSubmitting,
    String? emailError,
    String? tokenError,
    String? passwordError,
    String? confirmError,
    String? generalError,
    bool? emailTouched,
    bool? tokenTouched,
    bool? passwordTouched,
    bool? confirmTouched,
    bool? isFormValid,
  }) {
    return PasswordResetState(
      step: step ?? this.step,
      email: email ?? this.email,
      token: token ?? this.token,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      emailError: emailError,
      tokenError: tokenError,
      passwordError: passwordError,
      confirmError: confirmError,
      generalError: generalError,
      emailTouched: emailTouched ?? this.emailTouched,
      tokenTouched: tokenTouched ?? this.tokenTouched,
      passwordTouched: passwordTouched ?? this.passwordTouched,
      confirmTouched: confirmTouched ?? this.confirmTouched,
      isFormValid: isFormValid ?? this.isFormValid,
    );
  }
}

class PasswordResetNotifier extends StateNotifier<PasswordResetState> {
  final AuthApiService _apiService;

  PasswordResetNotifier(this._apiService) : super(const PasswordResetState());

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _hex64Regex = RegExp(r'^[0-9a-f]{64}$');

  // ── Email Step ──

  void onEmailChanged(String value) {
    state = state.copyWith(email: value, emailTouched: true, generalError: null);
    _validateEmail();
  }

  void _validateEmail() {
    if (!state.emailTouched) return;
    if (state.email.isEmpty) {
      state = state.copyWith(emailError: 'Email is required');
      return;
    }
    if (!_emailRegex.hasMatch(state.email)) {
      state = state.copyWith(emailError: 'Enter a valid email address');
      return;
    }
    state = state.copyWith(emailError: null);
  }

  Future<void> submitEmail() async {
    state = state.copyWith(isSubmitting: true, generalError: null);
    try {
      await _apiService.forgotPassword(state.email.trim());
      state = state.copyWith(step: PasswordResetStep.sent, isSubmitting: false);
    } on ApiException catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: _mapError(e),
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: 'Something went wrong. Please try again.',
      );
    }
  }

  // ── Token Step ──

  void onTokenChanged(String value) {
    state = state.copyWith(token: value.trim(), tokenTouched: true, generalError: null);
    _validateToken();
  }

  void onPasswordChanged(String value) {
    state = state.copyWith(password: value, passwordTouched: true, generalError: null);
    _validatePassword();
    // Re-check confirm so an edited password surfaces a mismatch instead of
    // silently disabling the button (only fires once confirm was touched).
    _validateConfirm();
    _updateFormValid();
  }

  void onConfirmChanged(String value) {
    state = state.copyWith(confirmPassword: value, confirmTouched: true, generalError: null);
    _validateConfirm();
    _updateFormValid();
  }

  void _validateToken() {
    if (!state.tokenTouched) return;
    if (state.token.isEmpty) {
      state = state.copyWith(tokenError: 'Reset token is required');
      return;
    }
    if (!_hex64Regex.hasMatch(state.token)) {
      state = state.copyWith(tokenError: 'Invalid reset token format');
      return;
    }
    state = state.copyWith(tokenError: null);
  }

  void _validatePassword() {
    if (!state.passwordTouched) return;
    if (state.password.isEmpty) {
      state = state.copyWith(passwordError: 'Password is required');
      return;
    }
    if (state.password.length < 8) {
      state = state.copyWith(passwordError: 'At least 8 characters');
      return;
    }
    if (!state.password.contains(RegExp(r'[A-Z]'))) {
      state = state.copyWith(passwordError: 'Must contain uppercase');
      return;
    }
    if (!state.password.contains(RegExp(r'[a-z]'))) {
      state = state.copyWith(passwordError: 'Must contain lowercase');
      return;
    }
    if (!state.password.contains(RegExp(r'[0-9]'))) {
      state = state.copyWith(passwordError: 'Must contain a digit');
      return;
    }
    if (!state.password.contains(RegExp(r'[^a-zA-Z0-9]'))) {
      state = state.copyWith(passwordError: 'Must contain a special character');
      return;
    }
    state = state.copyWith(passwordError: null);
  }

  void _validateConfirm() {
    if (!state.confirmTouched) return;
    if (state.confirmPassword.isEmpty) {
      state = state.copyWith(confirmError: 'Please confirm your password');
      return;
    }
    if (state.confirmPassword != state.password) {
      state = state.copyWith(confirmError: 'Passwords do not match');
      return;
    }
    state = state.copyWith(confirmError: null);
  }

  void _updateFormValid() {
    final tokenOk = _hex64Regex.hasMatch(state.token);
    final passwordOk = state.password.length >= 8 &&
        state.password.contains(RegExp(r'[A-Z]')) &&
        state.password.contains(RegExp(r'[a-z]')) &&
        state.password.contains(RegExp(r'[0-9]')) &&
        state.password.contains(RegExp(r'[^a-zA-Z0-9]'));
    final confirmOk = state.confirmPassword == state.password &&
        state.confirmPassword.isNotEmpty;
    // Preserve field errors: copyWith assigns error fields unconditionally,
    // so recompute validity without clearing what the validators set.
    state = state.copyWith(
      emailError: state.emailError,
      tokenError: state.tokenError,
      passwordError: state.passwordError,
      confirmError: state.confirmError,
      isFormValid: tokenOk && passwordOk && confirmOk,
    );
  }

  Future<void> submitReset() async {
    state = state.copyWith(isSubmitting: true, generalError: null);
    try {
      await _apiService.resetPassword(state.token, state.password);
      state = state.copyWith(step: PasswordResetStep.success, isSubmitting: false);
    } on ApiException catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: _mapError(e),
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: 'Something went wrong. Please try again.',
      );
    }
  }

  String _mapError(ApiException e) {
    switch (e.code) {
      case 'TOKEN_EXPIRED':
        return 'This reset link has expired or already been used. Please request a new one.';
      case 'RATE_LIMITED':
        return 'Too many attempts. Please wait and try again.';
      case 'TIMEOUT':
        return 'Connection timed out. Please check your internet.';
      default:
        return e.message;
    }
  }

  void goBackToEmail() {
    state = const PasswordResetState(step: PasswordResetStep.email);
  }

  void goToToken() {
    state = state.copyWith(step: PasswordResetStep.token);
  }

  void reset() {
    state = const PasswordResetState();
  }
}

final passwordResetProvider =
    StateNotifierProvider<PasswordResetNotifier, PasswordResetState>((ref) {
  final apiService = ref.watch(authApiServiceProvider);
  return PasswordResetNotifier(apiService);
});
