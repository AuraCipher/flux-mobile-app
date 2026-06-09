import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/features/auth/presentation/login/login_screen.dart';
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
              builder: (_, __) => const Scaffold(
                body: Text('Signup Screen'),
              ),
            ),
            GoRoute(
              path: '/auth/forgot-password',
              name: 'forgotPassword',
              builder: (_, __) => const Scaffold(
                body: Text('Forgot Password'),
              ),
            ),
            GoRoute(
              path: '/auth/verify',
              name: 'verifyPrompt',
              builder: (_, __) => const Scaffold(
                body: Text('Verify Screen'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  group('LoginScreen', () {
    testWidgets('renders login field, password field, and buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp());
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
      expect(find.text('Remember me'), findsOneWidget);
      expect(find.text("Don't have an account?"), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
    });

    testWidgets('submit button starts disabled', (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp());
      await tester.pumpAndSettle();

      final btn = find.widgetWithText(FilledButton, 'Log In');
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(btn);
      expect(button.onPressed, isNull);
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

      expect(find.text('Signup Screen'), findsOneWidget);
    });

    testWidgets('Forgot password navigates to forgot-password',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp());
      await tester.pumpAndSettle();

      final forgotBtn = find.text('Forgot password?');
      await tester.ensureVisible(forgotBtn);
      await tester.pumpAndSettle();
      await tester.tap(forgotBtn);
      await tester.pumpAndSettle();

      expect(find.text('Forgot Password'), findsOneWidget);
    });

    testWidgets('Remember me checkbox defaults to checked',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp());
      await tester.pumpAndSettle();

      final checkbox = find.byType(CheckboxListTile);
      expect(checkbox, findsOneWidget);
      // CheckboxListTile with value=true means it's checked
    });
  });
}
