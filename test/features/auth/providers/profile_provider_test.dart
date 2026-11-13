import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/profile_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

late MockAuthApiService mockApiService;
late MockAuthRepository mockRepository;

UserProfile _profile({
  String username = 'testuser',
  String displayName = 'Test User',
  String? bio = 'Hello Flux',
  String? avatarUrl = 'https://example.com/a.png',
}) =>
    UserProfile(
      id: 'user-1',
      email: 'test@flux.test',
      username: username,
      displayName: displayName,
      avatarUrl: avatarUrl,
      bio: bio,
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
    );

void _stubUpdateSuccess(UserProfile profile) => when(() => mockApiService
    .updateProfile(
      displayName: any(named: 'displayName'),
      username: any(named: 'username'),
      avatarUrl: any(named: 'avatarUrl'),
      bio: any(named: 'bio'),
    ))
    .thenAnswer((_) async => profile);

void _stubUpdateThrow(ApiException error) => when(() => mockApiService
    .updateProfile(
      displayName: any(named: 'displayName'),
      username: any(named: 'username'),
      avatarUrl: any(named: 'avatarUrl'),
      bio: any(named: 'bio'),
    ))
    .thenThrow(error);

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      authApiServiceProvider.overrideWithValue(mockApiService),
      authRepositoryProvider.overrideWithValue(mockRepository),
      authStorageProvider.overrideWithValue(_emptyAuthStorage()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

AuthStorage _emptyAuthStorage() {
  final mock = MockFlutterSecureStorage();
  when(() => mock.read(key: any(named: 'key'))).thenAnswer((_) async => null);
  when(() => mock.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((_) async {});
  when(() => mock.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  return AuthStorage(SecureStorage(mock));
}

void main() {
  setUp(() {
    mockApiService = MockAuthApiService();
    mockRepository = MockAuthRepository();
    when(() => mockRepository.refresh()).thenAnswer(
      (_) async => AuthRefreshResult(
        accessToken: 'test-at',
        refreshToken: 'test-rt',
      ),
    );
    when(() => mockRepository.logout()).thenAnswer((_) async => ());
  });

  group('ProfileNotifier — loadProfile', () {
    test('success replaces the state with the loaded profile', () async {
      final profile = _profile();
      when(() => mockApiService.getProfile()).thenAnswer((_) async => profile);
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      expect(container.read(profileProvider).isLoading, isTrue);

      await notifier.loadProfile();

      final state = container.read(profileProvider);
      expect(state.isLoading, isFalse);
      expect(state.profile, profile);
      expect(state.error, isNull);
    });

    test('an ApiException becomes the state error', () async {
      when(() => mockApiService.getProfile()).thenThrow(
        const ApiException(
          message: 'Unable to connect to server. Please try again.',
          code: 'CONNECTION_ERROR',
        ),
      );
      final container = _container();

      await container.read(profileProvider.notifier).loadProfile();

      final state = container.read(profileProvider);
      expect(state.isLoading, isFalse);
      expect(state.profile, isNull);
      expect(state.error, 'Unable to connect to server. Please try again.');
    });

    test('an unexpected error maps to the generic load failure message',
        () async {
      when(() => mockApiService.getProfile()).thenThrow(StateError('boom'));
      final container = _container();

      await container.read(profileProvider.notifier).loadProfile();

      final state = container.read(profileProvider);
      expect(state.isLoading, isFalse);
      expect(state.error, 'Failed to load profile. Please try again.');
    });
  });

  group('ProfileNotifier — updateProfile', () {
    test('success returns true, swaps the profile and clears the error',
        () async {
      final updated = _profile(username: 'newuser', bio: 'New bio');
      _stubUpdateSuccess(updated);
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      final ok = await notifier.updateProfile(
        username: 'newuser',
        bio: 'New bio',
      );

      final state = container.read(profileProvider);
      expect(ok, isTrue);
      expect(state.profile, updated);
      expect(state.isUpdating, isFalse);
      expect(state.error, isNull);
      expect(state.errorCode, isNull);
    });

    test('a USERNAME_TAKEN conflict is exposed via error/errorCode', () async {
      _stubUpdateThrow(const ApiException(
        message: 'Username is already taken',
        statusCode: 409,
        code: 'USERNAME_TAKEN',
        field: 'username',
      ));
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      final ok = await notifier.updateProfile(username: 'takenname');

      final state = container.read(profileProvider);
      expect(ok, isFalse);
      expect(state.isUpdating, isFalse);
      expect(state.profile, isNull);
      expect(state.error, 'Username is already taken');
      expect(state.errorCode, 'USERNAME_TAKEN');
      expect(state.errorField, 'username');
    });

    test('a USERNAME_COOLDOWN error carries the code and remaining time',
        () async {
      _stubUpdateThrow(const ApiException(
        message: 'You can change your username again in 24 hours',
        statusCode: 429,
        code: 'USERNAME_COOLDOWN',
      ));
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      await notifier.updateProfile(username: 'newname');

      final state = container.read(profileProvider);
      expect(state.error, 'You can change your username again in 24 hours');
      expect(state.errorCode, 'USERNAME_COOLDOWN');
    });

    test('an unexpected error maps to the generic failure message', () async {
      when(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
          )).thenThrow(StateError('boom'));
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      final ok = await notifier.updateProfile(bio: 'x');

      final state = container.read(profileProvider);
      expect(ok, isFalse);
      expect(state.error, 'Something went wrong. Please try again.');
      expect(state.errorCode, isNull);
    });

    test('a failed update clears when the next attempt succeeds', () async {
      _stubUpdateThrow(const ApiException(
        message: 'Username is already taken',
        statusCode: 409,
        code: 'USERNAME_TAKEN',
      ));
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      await notifier.updateProfile(username: 'takenname');
      expect(container.read(profileProvider).errorCode, 'USERNAME_TAKEN');

      final updated = _profile(username: 'newuser');
      _stubUpdateSuccess(updated);
      final ok = await notifier.updateProfile(username: 'newuser');

      final state = container.read(profileProvider);
      expect(ok, isTrue);
      expect(state.profile, updated);
      expect(state.error, isNull);
      expect(state.errorCode, isNull);
    });

    test('ignores a second submission while one is in flight', () async {
      final gate = Completer<UserProfile>();
      when(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
          )).thenAnswer((_) => gate.future);
      final container = _container();
      final notifier = container.read(profileProvider.notifier);

      // First call sets isUpdating synchronously (before its first await).
      final first = notifier.updateProfile(bio: 'first');
      expect(container.read(profileProvider).isUpdating, isTrue);

      final second = await notifier.updateProfile(bio: 'second');
      expect(second, isFalse);

      verify(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
          )).called(1);

      gate.complete(_profile(bio: 'first'));
      expect(await first, isTrue);
      expect(container.read(profileProvider).isUpdating, isFalse);
    });
  });
}
