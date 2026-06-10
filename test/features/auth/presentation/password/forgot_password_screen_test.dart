import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flux/features/auth/presentation/password/forgot_password_screen.dart';
import 'package:flux/features/auth/presentation/password/reset_password_screen.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/core/network/api_exception.dart';

class MockAuthApiService extends Mock implements AuthApiService {}
class MockAuthRepository extends Mock implements AuthRepository {}
class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockAuthApiService mockApiService;
  late MockAuthRepository mockRepository;

  setUp(() {
    mockApiService = MockAuthApiService();
    mockRepository = MockAuthRepository();

    when(() => mockRepository.refresh()).thenThrow(
      AuthException('No token', 'NO_REFRESH_TOKEN'),
    );
    when(() => mockRepository.logout()).thenAnswer((_) async => ());
    when(() => mockApiService.forgotPassword(any())).thenAnswer((_) async => ());
  });

  AuthStorage createAuthStorage() {
    final mock = MockFlutterSecureStorage();
    when(() => mock.read(key: any(named: 'key')))
        .thenAnswer((_) async => null);
    when(() => mock.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        )).thenAnswer((_) async => ());
    when(() => mock.delete(key: any(named: 'key')))
        .thenAnswer((_) async => ());
    when(() => mock.deleteAll()).thenAnswer((_) async => ());
    return AuthStorage(SecureStorage(mock));
  }

  Widget createTestApp(String initialRoute) {
    return ProviderScope(
      overrides: [
        authApiServiceProvider.overrideWithValue(mockApiService),
        authRepositoryProvider.overrideWithValue(mockRepository),
        authStorageProvider.overrideWithValue(createAuthStorage()),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: initialRoute,
          routes: [
            GoRoute(
              path: '/auth/forgot-password',
              name: 'forgotPassword',
              builder: (_, __) => const ForgotPasswordScreen(),
            ),
            GoRoute(
              path: '/auth/reset-password',
              name: 'resetPassword',
              builder: (_, __) => const ResetPasswordScreen(),
            ),
            GoRoute(
              path: '/auth/login',
              name: 'login',
              builder: (_, __) => const Scaffold(body: Text('Login Screen')),
            ),
          ],
        ),
      ),
    );
  }

  group('ForgotPasswordScreen', () {
    testWidgets('renders email field and send button',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp('/auth/forgot-password'));
      await tester.pumpAndSettle();

      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('Send Reset Link'), findsOneWidget);
      expect(find.text('Back to Login'), findsOneWidget);
    });

    testWidgets('shows sent state after successful submit',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp('/auth/forgot-password'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'test@flux.test');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.text('Email sent!'), findsOneWidget);
      expect(find.text('test@flux.test'), findsOneWidget);
    });

    testWidgets('shows error on API failure',
        (WidgetTester tester) async {
      when(() => mockApiService.forgotPassword(any())).thenThrow(
        const ApiException(message: 'Rate limited', code: 'RATE_LIMITED'),
      );

      await tester.pumpWidget(createTestApp('/auth/forgot-password'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'test@flux.test');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.text('Too many attempts. Please wait and try again.'),
          findsOneWidget);
    });

    testWidgets('Back to Login navigates correctly',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp('/auth/forgot-password'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Back to Login'));
      await tester.pumpAndSettle();

      expect(find.text('Login Screen'), findsOneWidget);
    });
  });
}
