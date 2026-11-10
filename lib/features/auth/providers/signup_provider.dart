import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../services/auth_api_service.dart';

class SignupFormState {
  final String email;
  final String username;
  final String password;
  final String confirmPassword;
  final bool isSubmitting;
  final String? emailError;
  final String? usernameError;
  final String? passwordError;
  final String? confirmError;
  final String? generalError;
  final bool isFormValid;
  final bool emailTouched;
  final bool usernameTouched;
  final bool passwordTouched;
  final bool confirmTouched;

  const SignupFormState({
    this.email = '',
    this.username = '',
    this.password = '',
    this.confirmPassword = '',
    this.isSubmitting = false,
    this.emailError,
    this.usernameError,
    this.passwordError,
    this.confirmError,
    this.generalError,
    this.isFormValid = false,
    this.emailTouched = false,
    this.usernameTouched = false,
    this.passwordTouched = false,
    this.confirmTouched = false,
  });

  SignupFormState copyWith({
    String? email,
    String? username,
    String? password,
    String? confirmPassword,
    bool? isSubmitting,
    String? emailError,
    String? usernameError,
    String? passwordError,
    String? confirmError,
    String? generalError,
    bool? isFormValid,
    bool? emailTouched,
    bool? usernameTouched,
    bool? passwordTouched,
    bool? confirmTouched,
  }) {
    return SignupFormState(
      email: email ?? this.email,
      username: username ?? this.username,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      emailError: emailError,
      usernameError: usernameError,
      passwordError: passwordError,
      confirmError: confirmError,
      generalError: generalError,
      isFormValid: isFormValid ?? this.isFormValid,
      emailTouched: emailTouched ?? this.emailTouched,
      usernameTouched: usernameTouched ?? this.usernameTouched,
      passwordTouched: passwordTouched ?? this.passwordTouched,
      confirmTouched: confirmTouched ?? this.confirmTouched,
    );
  }
}

class SignupNotifier extends StateNotifier<SignupFormState> {
  final AuthApiService _apiService;

  SignupNotifier(this._apiService) : super(const SignupFormState());

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');

  void onEmailChanged(String value) {
    state = state.copyWith(email: value, emailTouched: true, generalError: null);
    _validateEmail();
    _updateFormValid();
  }

  void onUsernameChanged(String value) {
    state = state.copyWith(
      username: value,
      usernameTouched: true,
      generalError: null,
    );
    _validateUsername();
    _updateFormValid();
  }

  void onPasswordChanged(String value) {
    state = state.copyWith(
      password: value,
      passwordTouched: true,
      generalError: null,
    );
    _validatePassword();
    // Re-check confirm so an edited password surfaces a mismatch instead of
    // silently disabling the button (only fires once confirm was touched).
    _validateConfirm();
    _updateFormValid();
  }

  void onConfirmChanged(String value) {
    state = state.copyWith(
      confirmPassword: value,
      confirmTouched: true,
      generalError: null,
    );
    _validateConfirm();
    _updateFormValid();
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
    if (state.email.length > 255) {
      state = state.copyWith(emailError: 'Email is too long');
      return;
    }
    state = state.copyWith(emailError: null);
  }

  void _validateUsername() {
    if (!state.usernameTouched) return;
    if (state.username.isEmpty) {
      state = state.copyWith(usernameError: 'Username is required');
      return;
    }
    if (state.username.length < 3) {
      state = state.copyWith(
        usernameError: 'Username must be at least 3 characters',
      );
      return;
    }
    if (state.username.length > 30) {
      state = state.copyWith(
        usernameError: 'Username must be at most 30 characters',
      );
      return;
    }
    if (!_usernameRegex.hasMatch(state.username)) {
      state = state.copyWith(
        usernameError: 'Only letters, numbers, and underscores allowed',
      );
      return;
    }
    state = state.copyWith(usernameError: null);
  }

  void _validatePassword() {
    if (!state.passwordTouched) return;
    if (state.password.isEmpty) {
      state = state.copyWith(passwordError: 'Password is required');
      return;
    }
    if (state.password.length < 8) {
      state = state.copyWith(
        passwordError: 'Password must be at least 8 characters',
      );
      return;
    }
    if (!state.password.contains(RegExp(r'[A-Z]'))) {
      state = state.copyWith(
        passwordError: 'Must contain an uppercase letter',
      );
      return;
    }
    if (!state.password.contains(RegExp(r'[a-z]'))) {
      state = state.copyWith(
        passwordError: 'Must contain a lowercase letter',
      );
      return;
    }
    if (!state.password.contains(RegExp(r'[0-9]'))) {
      state = state.copyWith(passwordError: 'Must contain a digit');
      return;
    }
    if (!state.password.contains(RegExp(r'[^a-zA-Z0-9]'))) {
      state = state.copyWith(
        passwordError: 'Must contain a special character',
      );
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
    final emailOk = _emailRegex.hasMatch(state.email);
    final usernameOk = state.username.length >= 3 &&
        state.username.length <= 30 &&
        _usernameRegex.hasMatch(state.username);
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
      usernameError: state.usernameError,
      passwordError: state.passwordError,
      confirmError: state.confirmError,
      isFormValid: emailOk && usernameOk && passwordOk && confirmOk,
    );
  }

  Future<bool> submit() async {
    state = state.copyWith(isSubmitting: true, generalError: null);

    try {
      await _apiService.signup(
        email: state.email.trim(),
        username: state.username.trim(),
        password: state.password,
      );
      state = state.copyWith(isSubmitting: false);
      return true;
    } on ApiException catch (e) {
      // The backend reports duplicate email/username as a 409 CONFLICT with a
      // `field` discriminator — show it inline on the offending field instead
      // of a general banner.
      String? emailError;
      String? usernameError;
      if (e.isConflict) {
        if (e.field == 'email') {
          emailError = 'An account with this email already exists';
        } else if (e.field == 'username') {
          usernameError = 'This username is already taken';
        }
      }
      state = state.copyWith(
        isSubmitting: false,
        emailError: emailError,
        usernameError: usernameError,
        generalError:
            emailError == null && usernameError == null
                ? _mapServerError(e)
                : null,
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

  Future<void> resendVerification(String email) async {
    state = state.copyWith(isSubmitting: true);
    try {
      await _apiService.resendVerification(email);
      state = state.copyWith(isSubmitting: false, generalError: null);
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        generalError: 'Failed to resend. Please try again.',
      );
    }
  }

  String _mapServerError(ApiException e) {
    switch (e.code) {
      case 'CONFLICT':
        return e.message;
      case 'EMAIL_EXISTS':
        return 'An account with this email already exists';
      case 'USERNAME_TAKEN':
        return 'This username is already taken';
      case 'RATE_LIMITED':
        return 'Too many attempts. Please wait and try again.';
      case 'VALIDATION_ERROR':
        return 'Please check your information and try again.';
      default:
        return e.message;
    }
  }

  void reset() {
    state = const SignupFormState();
  }
}

final signupProvider =
    StateNotifierProvider<SignupNotifier, SignupFormState>((ref) {
  final apiService = ref.watch(authApiServiceProvider);
  return SignupNotifier(apiService);
});
