import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/features/auth/presentation/signup/signup_screen.dart';
import 'package:flux/features/auth/presentation/signup/signup_form.dart';
import 'package:flux/features/auth/presentation/signup/verification_prompt_screen.dart';
import 'package:flux/features/auth/presentation/widgets/flux_button.dart';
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

      expect(find.byType(TextField), findsNWidgets(4));
      expect(find.text('Join Flux and start chatting'), findsOneWidget);
      expect(find.text('Already have an account? '), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
    });

    testWidgets('shows the Create Account button',
        (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      // FluxButton renders the label text
      expect(find.text('Create Account'), findsAtLeast(1));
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

    testWidgets('duplicate username stays on signup with inline error',
        (WidgetTester tester) async {
      // Backend 409 body: { code: 'CONFLICT', field: 'username', ... }
      when(() => mockApiService.signup(
            email: any(named: 'email'),
            username: any(named: 'username'),
            password: any(named: 'password'),
          )).thenThrow(const ApiException(
        message: 'A user with this username already exists',
        statusCode: 409,
        code: 'CONFLICT',
        field: 'username',
      ));

      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byType(TextField).at(0), 'newmail@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'taken_user');
      await tester.enterText(find.byType(TextField).at(2), 'Password1!');
      await tester.enterText(find.byType(TextField).at(3), 'Password1!');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(FluxButton));
      await tester.tap(find.byType(FluxButton), warnIfMissed: false);
      await tester.pump();
      await tester.pump();

      // Inline error under the username field, no navigation to verify.
      expect(find.text('This username is already taken'), findsOneWidget);
      expect(find.byType(SignupForm), findsOneWidget);
    });

    testWidgets('duplicate email stays on signup with inline error',
        (WidgetTester tester) async {
      // Backend 409 body: { code: 'CONFLICT', field: 'email', ... }
      when(() => mockApiService.signup(
            email: any(named: 'email'),
            username: any(named: 'username'),
            password: any(named: 'password'),
          )).thenThrow(const ApiException(
        message: 'A user with this email already exists',
        statusCode: 409,
        code: 'CONFLICT',
        field: 'email',
      ));

      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byType(TextField).at(0), 'taken@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'fresh_user');
      await tester.enterText(find.byType(TextField).at(2), 'Password1!');
      await tester.enterText(find.byType(TextField).at(3), 'Password1!');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(FluxButton));
      await tester.tap(find.byType(FluxButton), warnIfMissed: false);
      await tester.pump();
      await tester.pump();

      // Inline error under the email field, no navigation to verify.
      expect(find.text('An account with this email already exists'),
          findsOneWidget);
      expect(find.byType(SignupForm), findsOneWidget);
    });

    testWidgets('password missing special character blocks submit with inline error',
        (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      // Missing only the special character — valid before the policy change.
      await tester.enterText(
          find.byType(TextField).at(0), 'special@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'valid_user');
      await tester.enterText(find.byType(TextField).at(2), 'Password1');
      await tester.pumpAndSettle();

      expect(find.text('Must contain a special character'), findsOneWidget);

      await tester.ensureVisible(find.byType(FluxButton));
      await tester.tap(find.byType(FluxButton), warnIfMissed: false);
      await tester.pump();
      await tester.pump();

      // Submit is blocked: no request fired and no server error rendered.
      verifyNever(() => mockApiService.signup(
            email: any(named: 'email'),
            username: any(named: 'username'),
            password: any(named: 'password'),
          ));
      expect(find.text('Server error'), findsNothing);
      expect(find.byType(SignupForm), findsOneWidget);
    });

    testWidgets('confirm-password mismatch blocks submit with inline error',
        (WidgetTester tester) async {
      await tester.pumpWidget(createSignupApp());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byType(TextField).at(0), 'mismatch@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'mismatch_user');
      await tester.enterText(find.byType(TextField).at(2), 'Password1!');
      await tester.enterText(find.byType(TextField).at(3), 'Different1A!');
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);

      await tester.ensureVisible(find.byType(FluxButton));
      await tester.tap(find.byType(FluxButton), warnIfMissed: false);
      await tester.pump();
      await tester.pump();

      // Submit is blocked: no request fired and no server error rendered.
      verifyNever(() => mockApiService.signup(
            email: any(named: 'email'),
            username: any(named: 'username'),
            password: any(named: 'password'),
          ));
      expect(find.text('Server error'), findsNothing);
      expect(find.byType(SignupForm), findsOneWidget);
    });
  });
}
