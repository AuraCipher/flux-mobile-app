import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flux/features/auth/providers/auth_provider.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/auth_state.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/core/storage/auth_storage.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Create a test AuthStorage with a mocked FlutterSecureStorage.
AuthStorage createTestAuthStorage({
  String? token,
}) {
  final mockStorage = MockFlutterSecureStorage();

  when(() => mockStorage.read(key: any(named: 'key')))
      .thenAnswer((invocation) async {
    final key = invocation.namedArguments[#key] as String;
    // If a token is provided and the key is the refresh token key, return it
    if (token != null && key == 'auth_refresh_token') return token;
    return null;
  });

  when(() => mockStorage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      )).thenAnswer((_) async {});

  when(() => mockStorage.delete(key: any(named: 'key')))
      .thenAnswer((_) async {});

  when(() => mockStorage.deleteAll()).thenAnswer((_) async {});

  return AuthStorage(SecureStorage(mockStorage));
}

void main() {
  late MockAuthRepository mockRepository;

  setUp(() {
    mockRepository = MockAuthRepository();
  });

  ProviderContainer createContainer({
    AuthStorage? storage,
  }) {
    return ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(mockRepository),
        if (storage != null)
          authStorageProvider.overrideWithValue(storage),
      ],
    );
  }

  group('AuthNotifier', () {
    test('initial state becomes unauthenticated when refresh fails',
        () async {
      when(() => mockRepository.refresh()).thenThrow(
        AuthException('No refresh token', 'NO_REFRESH_TOKEN'),
      );

      final container = createContainer(
        storage: createTestAuthStorage(),
      );
      addTearDown(container.dispose);

      await container.read(authStateProvider.future);
      final finalState = container.read(authStateProvider);
      expect(finalState.valueOrNull, isA<AuthStateUnauthenticated>());
    });

    test('login transitions to authenticated on success', () async {
      when(() => mockRepository.refresh()).thenThrow(
        AuthException('No refresh token', 'NO_REFRESH_TOKEN'),
      );

      when(() => mockRepository.login(any(), any())).thenAnswer(
        (_) async => AuthLoginResult(
          accessToken: 'new-access-token',
          refreshToken: 'new-refresh-token',
          user: {
            'id': 'user-1',
            'email': 'test@flux.test',
            'username': 'testuser',
            'displayName': 'Test User',
            'avatarUrl': null,
            'isVerified': true,
          },
        ),
      );

      final container = createContainer(
        storage: createTestAuthStorage(),
      );
      addTearDown(container.dispose);

      // Wait for build() to complete (should be unauthenticated)
      await container.read(authStateProvider.future);
      expect(
        container.read(authStateProvider).valueOrNull,
        isA<AuthStateUnauthenticated>(),
      );

      // Perform login
      await container
          .read(authStateProvider.notifier)
          .login('test@flux.test', 'password123');

      final authState = container.read(authStateProvider);
      final value = authState.requireValue;
      expect(value, isA<AuthStateAuthenticated>());

      final authenticated = value as AuthStateAuthenticated;
      expect(authenticated.accessToken, 'new-access-token');
      expect(authenticated.email, 'test@flux.test');
      expect(authenticated.username, 'testuser');
    });

    test('login failure sets error state', () async {
      when(() => mockRepository.refresh()).thenThrow(
        AuthException('No refresh token', 'NO_REFRESH_TOKEN'),
      );

      when(() => mockRepository.login(any(), any())).thenThrow(
        AuthException('Invalid credentials', 'INVALID_CREDENTIALS'),
      );

      final container = createContainer(
        storage: createTestAuthStorage(),
      );
      addTearDown(container.dispose);

      await container.read(authStateProvider.future);

      // AuthNotifier rethrows after setting AsyncError — catch expected
      await container
          .read(authStateProvider.notifier)
          .login('test@flux.test', 'wrong')
          .catchError((_) => null);

      final authState = container.read(authStateProvider);
      expect(authState.hasError, isTrue);
    });

    test('logout transitions to unauthenticated', () async {
      when(() => mockRepository.refresh()).thenThrow(
        AuthException('No refresh token', 'NO_REFRESH_TOKEN'),
      );

      when(() => mockRepository.login(any(), any())).thenAnswer(
        (_) async => AuthLoginResult(
          accessToken: 'at',
          refreshToken: 'rt',
          user: {'id': '1', 'email': 'a@b.com', 'username': 'u'},
        ),
      );

      when(() => mockRepository.logout()).thenAnswer((_) async => () as dynamic);

      final container = createContainer(
        storage: createTestAuthStorage(),
      );
      addTearDown(container.dispose);

      await container.read(authStateProvider.future);
      await container
          .read(authStateProvider.notifier)
          .login('test@flux.test', 'password');

      expect(
        (container.read(authStateProvider).valueOrNull)
            is AuthStateAuthenticated,
        isTrue,
      );

      await container.read(authStateProvider.notifier).logout();

      final authState = container.read(authStateProvider);
      expect(authState.valueOrNull, isA<AuthStateUnauthenticated>());
    });

    test('recoverAndLogin restores the account then authenticates',
        () async {
      when(() => mockRepository.refresh()).thenThrow(
        AuthException('No refresh token', 'NO_REFRESH_TOKEN'),
      );

      var recoverCalls = 0;
      when(() => mockRepository.recoverAccount(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenAnswer((_) async {
        recoverCalls++;
      });

      when(() => mockRepository.login(any(), any())).thenAnswer(
        (_) async => AuthLoginResult(
          accessToken: 'at',
          refreshToken: 'rt',
          user: {'id': '1', 'email': 'a@b.com', 'username': 'u'},
        ),
      );

      final container = createContainer(
        storage: createTestAuthStorage(),
      );
      addTearDown(container.dispose);

      await container.read(authStateProvider.future);
      await container
          .read(authStateProvider.notifier)
          .recoverAndLogin('a@b.com', 'password');

      expect(recoverCalls, 1);
      expect(
        container.read(authStateProvider).valueOrNull,
        isA<AuthStateAuthenticated>(),
      );
    });
  });
}
