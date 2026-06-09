import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/features/auth/presentation/login/login_screen.dart';
import 'package:flux/features/auth/presentation/signup/signup_screen.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockAuthRepository mockRepository;

  setUp(() {
    mockRepository = MockAuthRepository();
    when(() => mockRepository.refresh()).thenThrow(
      AuthException('No token', 'NO_REFRESH_TOKEN'),
    );
    when(() => mockRepository.logout()).thenAnswer((_) async => ());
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

  Widget createLoginApp() {
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(mockRepository),
        authStorageProvider.overrideWithValue(createAuthStorage()),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/auth/login',
          routes: [
            GoRoute(
              path: '/auth/login',
              name: 'login',
              builder: (_, __) => const LoginScreen(),
            ),
            GoRoute(
              path: '/auth/signup',
              name: 'signup',
              builder: (_, __) => const SignupScreen(),
            ),
            GoRoute(
              path: '/auth/forgot-password',
              name: 'forgotPassword',
              builder: (_, __) => const Scaffold(
                body: Text('Forgot Password'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  group('LoginScreen', () {
    testWidgets('renders Username and Password fields and buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp());
      await tester.pumpAndSettle();

      // Instagram-themed form uses FluxButton with 'Log in'
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text("Don't have an account?"), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
    });

    testWidgets('Create Account navigates to signup',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp());
      await tester.pumpAndSettle();

      final btn = find.text('Create Account');
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(find.text('Join Flux and start chatting'), findsOneWidget);
    });
  });
}
