import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/features/auth/presentation/signup/signup_screen.dart';
import 'package:flux/features/auth/presentation/signup/verification_prompt_screen.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';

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
    when(() => mockApiService.signup(
          email: any(named: 'email'),
          username: any(named: 'username'),
          password: any(named: 'password'),
        )).thenThrow(const ApiException(message: 'Server error'));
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

  Widget createSignupApp() {
    return ProviderScope(
      overrides: [
        authApiServiceProvider.overrideWithValue(mockApiService),
        authRepositoryProvider.overrideWithValue(mockRepository),
        authStorageProvider.overrideWithValue(createAuthStorage()),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/auth/signup',
          routes: [
            GoRoute(
              path: '/auth/signup',
              name: 'signup',
              builder: (_, __) => const SignupScreen(),
            ),
            GoRoute(
              path: '/auth/verify',
              name: 'verifyPrompt',
              builder: (_, __) => const VerificationPromptScreen(),
            ),
            GoRoute(
              path: '/auth/login',
              name: 'login',
              builder: (_, __) => const Scaffold(
                body: Text('Login Screen'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  group('SignupScreen', () {
    testWidgets('renders all form fields and buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNWidgets(3));
      expect(find.text('Join Flux and start chatting'), findsOneWidget);
      expect(find.text('Already have an account? '), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
    });

    testWidgets('submit button shows and starts disabled',
        (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      final createBtn = find.widgetWithText(FilledButton, 'Create Account');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(createBtn);
      expect(button.onPressed, isNull);
    });

    testWidgets('shows password strength hints', (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      expect(find.text('At least 8 characters'), findsOneWidget);
      expect(find.text('One uppercase letter'), findsOneWidget);
      expect(find.text('One lowercase letter'), findsOneWidget);
      expect(find.text('One digit'), findsOneWidget);
    });

    testWidgets('Log In link navigates to login screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      final loginBtn = find.text('Log In');
      await tester.ensureVisible(loginBtn);
      await tester.pumpAndSettle();
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      expect(find.text('Login Screen'), findsOneWidget);
    });
  });
}
