import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  late ProviderContainer container;
  late GoRouter router;

  setUp(() {
    mockApiService = MockAuthApiService();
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

  // pumpAndSettle would hang here: the screen's cooldown timer is periodic,
  // so always pump fixed durations instead. goNamed needs a few frames to
  // flush the navigation before assertions can run.
  Future<void> pumpPromptScreen(
    WidgetTester tester, {
    String email = 'hasan@flux.dev',
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    router.goNamed('verifyPrompt', extra: email);
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  Widget createApp() {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    );
  }

  setUpTest() {
    container = ProviderContainer(
      overrides: [
        authApiServiceProvider.overrideWithValue(mockApiService),
        authRepositoryProvider.overrideWithValue(mockRepository),
        authStorageProvider.overrideWithValue(createAuthStorage()),
      ],
    );
    addTearDown(container.dispose);
    router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('Home')),
        ),
        GoRoute(
          path: '/auth/verify',
          name: 'verifyPrompt',
          builder: (_, __) => const VerificationPromptScreen(),
        ),
        GoRoute(
          path: '/auth/login',
          name: 'login',
          builder: (_, __) => const Scaffold(body: Text('Login Screen')),
        ),
      ],
    );
  }

  group('VerificationPromptScreen', () {
    testWidgets('renders headline, recipient email, hints and actions',
        (WidgetTester tester) async {
      setUpTest();
      await pumpPromptScreen(tester);

      expect(find.text('Check your email'), findsOneWidget);
      expect(
        find.textContaining('hasan@flux.dev', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('expires in 24 hours'), findsOneWidget);
      expect(
        find.text("Don't see it? Check your spam or junk folder."),
        findsOneWidget,
      );
      expect(find.text("I've verified my email"), findsOneWidget);
      expect(find.text('Back to Login'), findsOneWidget);
    });

    testWidgets('starts a 60s resend cooldown and counts down',
        (WidgetTester tester) async {
      setUpTest();
      await pumpPromptScreen(tester);

      expect(find.text('Resend email in 60s'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend email in 59s'), findsOneWidget);
    });

    testWidgets('cannot resend while cooling down',
        (WidgetTester tester) async {
      setUpTest();
      await pumpPromptScreen(tester);

      await tester.tap(find.textContaining('Resend email in'));
      await tester.pump();

      verifyNever(() => mockApiService.resendVerification(any()));
    });

    testWidgets('resends after the cooldown and restarts it on success',
        (WidgetTester tester) async {
      setUpTest();
      when(() => mockApiService.resendVerification(any()))
          .thenAnswer((_) async {});
      await pumpPromptScreen(tester);

      // Burn the whole cooldown.
      await tester.pump(const Duration(seconds: 61));
      expect(find.text("Didn't get it? Resend email"), findsOneWidget);

      await tester.tap(find.text("Didn't get it? Resend email"));
      await tester.pump();
      await tester.pump();

      verify(() => mockApiService.resendVerification('hasan@flux.dev'))
          .called(1);
      expect(find.text('Email sent again — check your inbox.'),
          findsOneWidget);
      expect(find.text('Resend email in 60s'), findsOneWidget);
    });

    testWidgets('shows the mapped error when resending fails',
        (WidgetTester tester) async {
      setUpTest();
      when(() => mockApiService.resendVerification(any()))
          .thenThrow(Exception('network down'));
      await pumpPromptScreen(tester);

      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text("Didn't get it? Resend email"));
      await tester.pump();
      await tester.pump();

      expect(find.text('Failed to resend. Please try again.'),
          findsOneWidget);
      expect(find.text('Email sent again — check your inbox.'), findsNothing);
    });

    testWidgets("'I've verified my email' navigates to login",
        (WidgetTester tester) async {
      setUpTest();
      await pumpPromptScreen(tester);

      await tester.tap(find.text("I've verified my email"));
      await tester.pump();
      await tester.pump();

      expect(find.text('Login Screen'), findsOneWidget);
    });

    testWidgets("'Back to Login' navigates to login",
        (WidgetTester tester) async {
      setUpTest();
      await pumpPromptScreen(tester);

      await tester.tap(find.text('Back to Login'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Login Screen'), findsOneWidget);
    });
  });
}
