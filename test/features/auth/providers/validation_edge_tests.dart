import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/features/auth/providers/signup_provider.dart';
import 'package:flux/features/auth/providers/password_reset_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';
import 'package:flux/core/network/api_exception.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

void main() {
  late MockAuthApiService mockService;

  setUp(() {
    mockService = MockAuthApiService();
    when(() => mockService.signup(
          email: any(named: 'email'),
          username: any(named: 'username'),
          password: any(named: 'password'),
        )).thenAnswer((_) async => ());
    when(() => mockService.forgotPassword(any())).thenAnswer((_) async => ());
    when(() => mockService.resetPassword(any(), any())).thenAnswer((_) async => ());
  });

  group('SignupFormState', () {
    test('initial state has empty fields', () {
      const state = SignupFormState();
      expect(state.email, '');
      expect(state.username, '');
      expect(state.password, '');
    });

    test('copyWith updates email', () {
      const state = SignupFormState();
      final updated = state.copyWith(email: 'test@flux.test');
      expect(updated.email, 'test@flux.test');
    });

    test('copyWith updates username', () {
      final state = const SignupFormState().copyWith(username: 'testuser');
      expect(state.username, 'testuser');
    });

    test('copyWith sets emailError to null by default', () {
      final state = const SignupFormState().copyWith(emailError: 'Error');
      final reset = state.copyWith(email: 'new@email.com');
      expect(reset.emailError, isNull);
    });

    test('copyWith preserves untouched fields', () {
      final state = const SignupFormState(email: 'test@test.com').copyWith(password: 'newpw');
      expect(state.email, 'test@test.com');
      expect(state.password, 'newpw');
    });
  });

  group('PasswordResetState', () {
    test('initial state has email step', () {
      const state = PasswordResetState();
      expect(state.step, PasswordResetStep.email);
    });

    test('copyWith changes step', () {
      const state = PasswordResetState();
      final updated = state.copyWith(step: PasswordResetStep.sent);
      expect(updated.step, PasswordResetStep.sent);
    });

    test('copyWith updates token', () {
      const state = PasswordResetState();
      final updated = state.copyWith(token: 'abc123');
      expect(updated.token, 'abc123');
    });

    test('tokens remain unmatched by default', () {
      const state = PasswordResetState();
      expect(state.isFormValid, isFalse);
    });
  });

  group('ApiException', () {
    test('isAuthError returns true for 401', () {
      const e = ApiException(message: 'unauth', statusCode: 401);
      expect(e.isAuthError, isTrue);
    });

    test('isRateLimited returns true for 429', () {
      const e = ApiException(message: 'limit', statusCode: 429);
      expect(e.isRateLimited, isTrue);
    });

    test('isNotFound returns true for 404', () {
      const e = ApiException(message: 'gone', statusCode: 404);
      expect(e.isNotFound, isTrue);
    });
  });
}
