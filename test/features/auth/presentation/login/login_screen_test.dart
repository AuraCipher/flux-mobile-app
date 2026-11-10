import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/features/auth/presentation/login/login_screen.dart';
import 'package:flux/features/auth/presentation/signup/signup_screen.dart';
import 'package:flux/features/auth/providers/auth_provider.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/auth_state.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Mirrors the app's refreshListenable wiring: the router re-evaluates
/// redirects when the auth state changes.
class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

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
    when(() => mock.delete(key: any(named: 'key'))).thenAnswer((_) async => ());
    when(() => mock.deleteAll()).thenAnswer((_) async => ());
    return AuthStorage(SecureStorage(mock));
  }

  ProviderContainer createContainer() {
    final container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(mockRepository),
      authStorageProvider.overrideWithValue(createAuthStorage()),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  Widget createLoginApp(ProviderContainer container) {
    final refresh = _RouterRefresh();
    container.listen(authStateProvider, (_, __) => refresh.refresh());
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/auth/login',
          refreshListenable: refresh,
          redirect: (context, state) {
            final auth = container.read(authStateProvider).valueOrNull;
            final isLoggedIn = auth is AuthStateAuthenticated;
            final isAuthRoute = state.matchedLocation.startsWith('/auth');
            if (isLoggedIn && isAuthRoute) return '/shell';
            return null;
          },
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
            GoRoute(
              path: '/shell',
              name: 'shell',
              builder: (_, __) => const Scaffold(body: Text('Shell')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> submitLogin(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).at(0), 'someuser');
    await tester.enterText(find.byType(TextField).at(1), 'Password123');
    await tester.pump();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
  }

  group('LoginScreen', () {
    testWidgets('renders Username and Password fields and buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp(createContainer()));
      await tester.pumpAndSettle();

      // Instagram-themed form uses FluxButton with 'Log in'
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text("Don't have an account?"), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
    });

    testWidgets('Create Account navigates to signup',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoginApp(createContainer()));
      await tester.pumpAndSettle();

      final btn = find.text('Create Account');
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(find.text('Join Flux and start chatting'), findsOneWidget);
    });

    testWidgets('successful login navigates to shell without dialog',
        (WidgetTester tester) async {
      when(() => mockRepository.login(any(), any())).thenAnswer(
        (_) async => AuthLoginResult(
          accessToken: 'at',
          refreshToken: 'rt',
          user: {'id': 'u1', 'email': 'e@x.dev', 'username': 'u'},
        ),
      );

      await tester.pumpWidget(createLoginApp(createContainer()));
      await tester.pumpAndSettle();
      await submitLogin(tester);

      expect(find.text('Shell'), findsOneWidget);
      expect(find.text('Account scheduled for deletion'), findsNothing);
    });

    testWidgets(
        'login to deleted account shows recovery dialog; restore logs in',
        (WidgetTester tester) async {
      var loginCalls = 0;
      when(() => mockRepository.login(any(), any())).thenAnswer((_) async {
        loginCalls++;
        if (loginCalls == 1) {
          throw AuthException(
            'This account is scheduled for deletion.',
            'REQUIRES_RECOVERY',
            'e@x.dev',
          );
        }
        return AuthLoginResult(
          accessToken: 'at',
          refreshToken: 'rt',
          user: {'id': 'u1', 'email': 'e@x.dev', 'username': 'u'},
        );
      });
      when(() => mockRepository.recoverAccount(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => ());

      await tester.pumpWidget(createLoginApp(createContainer()));
      await tester.pumpAndSettle();
      await submitLogin(tester);

      // Dialog explains both outcomes and offers the choice
      expect(find.text('Account scheduled for deletion'), findsOneWidget);
      expect(find.text('Log in & restore'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Log in & restore'));
      await tester.pumpAndSettle();

      // Restored + logged in fresh → shell
      expect(find.text('Shell'), findsOneWidget);
      verify(() => mockRepository.recoverAccount(
            email: 'e@x.dev',
            password: 'Password123',
          )).called(1);
      expect(loginCalls, 2);
    });

    testWidgets('cancelling the recovery dialog stays on login',
        (WidgetTester tester) async {
      when(() => mockRepository.login(any(), any())).thenThrow(
        AuthException(
          'This account is scheduled for deletion.',
          'REQUIRES_RECOVERY',
          'e@x.dev',
        ),
      );

      await tester.pumpWidget(createLoginApp(createContainer()));
      await tester.pumpAndSettle();
      await submitLogin(tester);

      expect(find.text('Account scheduled for deletion'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Nothing changed — still on the login form, no recover call
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Shell'), findsNothing);
      verifyNever(() => mockRepository.recoverAccount(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ));
    });
  });
}
