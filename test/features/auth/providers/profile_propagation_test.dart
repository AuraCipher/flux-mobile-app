import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/providers/auth_provider.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/auth_state.dart';
import 'package:flux/features/auth/providers/profile_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// A secure-storage mock backed by a shared [backing] map, so several
/// containers (i.e. several "app starts") can read the same persisted
/// session — proving restored sessions see the updated profile.
MockFlutterSecureStorage _backingStorage(Map<String, String> backing) {
  final mock = MockFlutterSecureStorage();
  when(() => mock.read(key: any(named: 'key'))).thenAnswer(
    (inv) async => backing[inv.namedArguments[#key]],
  );
  when(() => mock.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((inv) async {
    backing[inv.namedArguments[#key] as String] =
        inv.namedArguments[#value] as String;
  });
  when(() => mock.delete(key: any(named: 'key'))).thenAnswer((inv) async {
    backing.remove(inv.namedArguments[#key]);
  });
  when(() => mock.deleteAll()).thenAnswer((_) async => backing.clear());
  return mock;
}

/// A cached session for `olduser` with synthetic old tokens.
void _seedSession(Map<String, String> backing) {
  backing
    ..['auth_access_token'] = 'access-old'
    ..['auth_refresh_token'] = 'refresh-old'
    ..['auth_session_flag'] = 'true'
    ..['auth_remember_me'] = 'true'
    ..['auth_cached_at'] = '2026-01-01T00:00:00.000'
    ..['auth_user_data'] = jsonEncode({
      'id': 'user-1',
      'email': 'test@flux.test',
      'username': 'olduser',
      'displayName': 'Old Name',
      'avatarUrl': 'https://example.com/old.png',
    });
}

UserProfile _updatedProfile() => UserProfile(
      id: 'user-1',
      email: 'test@flux.test',
      username: 'newuser',
      displayName: 'New Name',
      avatarUrl: 'https://example.com/old.png',
      bio: 'New bio',
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
    );

/// The background refresh is gated (never completed) so the state stays in
/// the cached (stale) phase for the duration of the assertions —
/// deterministic, and it keeps `repository.refresh()` observable (the
/// propagation must not trigger an extra refresh).
MockAuthRepository _gatedRepository() {
  final repository = MockAuthRepository();
  final gate = Completer<AuthRefreshResult>(); // deliberately never completed
  when(() => repository.refresh()).thenAnswer((_) => gate.future);
  when(() => repository.logout()).thenAnswer((_) async {});
  return repository;
}

Future<ProviderContainer> _startApp(
  Map<String, String> backing, {
  required MockAuthRepository repository,
  required MockAuthApiService api,
}) async {
  final container = ProviderContainer(
    overrides: [
      authApiServiceProvider.overrideWithValue(api),
      authRepositoryProvider.overrideWithValue(repository),
      authStorageProvider.overrideWithValue(
        AuthStorage(SecureStorage(_backingStorage(backing))),
      ),
    ],
  );
  // Drive (and await) session restoration.
  await container.read(authStateProvider.future);
  return container;
}

void main() {
  setUp(() {});

  test(
      'a successful update merges into AuthState and the cached session, '
      'preserving unchanged fields and both tokens', () async {
    final backing = <String, String>{};
    _seedSession(backing);
    final repository = _gatedRepository();
    final api = MockAuthApiService();

    final container =
        await _startApp(backing, repository: repository, api: api);
    addTearDown(container.dispose);

    // Cached (stale) phase: accessToken is '' until the background refresh
    // lands — propagation must not disturb it.
    final beforeState = container.read(authStateProvider).value!;
    expect(beforeState, isA<AuthStateAuthenticated>());
    final before = beforeState as AuthStateAuthenticated;
    expect(before.accessToken, '');

    // Load the profile through the API mock, then update two fields —
    // avatarUrl and bio are NOT passed (unchanged) and must be preserved
    // everywhere.
    when(() => api.getProfile()).thenAnswer((_) async => _updatedProfile());
    when(() => api.updateProfile(
          displayName: 'New Name',
          username: 'newuser',
          avatarUrl: null,
          bio: null,
        )).thenAnswer((_) async => _updatedProfile());

    await container.read(profileProvider.notifier).loadProfile();
    final ok = await container
        .read(profileProvider.notifier)
        .updateProfile(displayName: 'New Name', username: 'newuser');
    expect(ok, isTrue);

    // 1. AuthState shows the edits immediately.
    final afterState = container.read(authStateProvider).value!;
    expect(afterState, isA<AuthStateAuthenticated>());
    final after = afterState as AuthStateAuthenticated;
    expect(after.username, 'newuser');
    expect(after.displayName, 'New Name');
    expect(after.avatarUrl, 'https://example.com/old.png'); // preserved
    expect(after.email, 'test@flux.test'); // untouched
    expect(after.userId, 'user-1'); // untouched
    expect(after.accessToken, before.accessToken); // token untouched
    expect(after.isStale, before.isStale);

    // 2. The cached session user data is merged, not replaced.
    final userData =
        jsonDecode(backing['auth_user_data']!) as Map<String, dynamic>;
    expect(userData['username'], 'newuser');
    expect(userData['displayName'], 'New Name');
    expect(userData['avatarUrl'], 'https://example.com/old.png');
    expect(userData['email'], 'test@flux.test');
    expect(userData['id'], 'user-1');

    // 3. Tokens in storage remain exactly as seeded.
    expect(backing['auth_access_token'], 'access-old');
    expect(backing['auth_refresh_token'], 'refresh-old');

    // 4. Propagation never triggers a token refresh of its own: the only
    // refresh is the one background refresh from session restoration.
    verify(() => repository.refresh()).called(1);
  });

  test(
      'a fresh app start over the same storage restores the updated profile '
      '(future sessions read the merged cache)', () async {
    final backing = <String, String>{};
    _seedSession(backing);
    final repository = _gatedRepository();
    final api = MockAuthApiService();
    when(() => api.getProfile()).thenAnswer((_) async => _updatedProfile());
    when(() => api.updateProfile(
          displayName: 'New Name',
          username: 'newuser',
          avatarUrl: null,
          bio: null,
        )).thenAnswer((_) async => _updatedProfile());

    // First app start: restore cached session, edit the profile.
    final first =
        await _startApp(backing, repository: repository, api: api);
    await first.read(profileProvider.notifier).loadProfile();
    await first
        .read(profileProvider.notifier)
        .updateProfile(displayName: 'New Name', username: 'newuser');
    first.dispose();

    // Second app start: restoration from the SAME persisted storage.
    final second =
        await _startApp(backing, repository: repository, api: api);
    addTearDown(second.dispose);

    final restoredState = second.read(authStateProvider).value!;
    expect(restoredState, isA<AuthStateAuthenticated>());
    final restored = restoredState as AuthStateAuthenticated;
    expect(restored.username, 'newuser');
    expect(restored.displayName, 'New Name');
    expect(restored.avatarUrl, 'https://example.com/old.png');
    expect(restored.email, 'test@flux.test');
  });

  test('a bio-only update leaves the cached identity data unchanged',
      () async {
    final backing = <String, String>{};
    _seedSession(backing);
    final repository = _gatedRepository();
    final api = MockAuthApiService();

    final container =
        await _startApp(backing, repository: repository, api: api);
    addTearDown(container.dispose);

    when(() => api.getProfile()).thenAnswer((_) async => _updatedProfile());
    when(() => api.updateProfile(
          displayName: null,
          username: null,
          avatarUrl: null,
          bio: 'Just a new bio',
        )).thenAnswer((_) async => _updatedProfile());

    await container.read(profileProvider.notifier).loadProfile();
    final ok =
        await container.read(profileProvider.notifier).updateProfile(
              bio: 'Just a new bio',
            );
    expect(ok, isTrue);

    // Identity fields untouched in state…
    final state =
        container.read(authStateProvider).value! as AuthStateAuthenticated;
    expect(state.username, 'olduser');
    expect(state.displayName, 'Old Name');
    expect(state.avatarUrl, 'https://example.com/old.png');

    // …and the cached user data is byte-identical to the seed.
    final userData =
        jsonDecode(backing['auth_user_data']!) as Map<String, dynamic>;
    expect(userData['username'], 'olduser');
    expect(userData['displayName'], 'Old Name');
    expect(userData['avatarUrl'], 'https://example.com/old.png');
    expect(userData['bio'], isNull); // bio is not part of the identity cache
  });

  test('updateCachedProfile is a no-op while unauthenticated', () async {
    final backing = <String, String>{}; // no cached session
    final repository = _gatedRepository();
    final api = MockAuthApiService();

    final container =
        await _startApp(backing, repository: repository, api: api);
    addTearDown(container.dispose);

    expect(container.read(authStateProvider).value, isA<AuthStateUnauthenticated>());

    await container
        .read(authStateProvider.notifier)
        .updateCachedProfile(displayName: 'Should Not Apply');

    expect(backing['auth_user_data'], isNull);
    expect(
      container.read(authStateProvider).value,
      isA<AuthStateUnauthenticated>(),
    );
  });
}
