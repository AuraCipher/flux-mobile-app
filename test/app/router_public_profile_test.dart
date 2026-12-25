import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/app/router.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/providers/auth_provider.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/auth_state.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Resolves to a signed-out session once [gate] completes.
class _GatedUnauthenticatedNotifier extends AuthNotifier {
  final Completer<AuthState> gate = Completer<AuthState>();

  @override
  Future<AuthState> build() => gate.future;
}

AuthStorage _authStorage() {
  final mock = MockFlutterSecureStorage();
  when(() => mock.read(key: any(named: 'key'))).thenAnswer((_) async => null);
  when(() => mock.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((_) async {});
  when(() => mock.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  when(() => mock.deleteAll()).thenAnswer((_) async {});
  return AuthStorage(SecureStorage(mock));
}

PublicProfile _publicProfile() => PublicProfile(
      username: 'testuser',
      displayName: 'Test User',
      isVerified: true,
    );

void main() {
  late MockAuthApiService api;
  late MockAuthRepository repository;

  setUp(() {
    api = MockAuthApiService();
    repository = MockAuthRepository();
    when(() => repository.refresh()).thenAnswer(
      (_) async => AuthRefreshResult(
        accessToken: 'test-at',
        refreshToken: 'test-rt',
      ),
    );
    when(() => repository.logout()).thenAnswer((_) async => ());
    when(() => api.getPublicProfile('testuser'))
        .thenAnswer((_) async => _publicProfile());
  });

  ProviderContainer containerFor(_GatedUnauthenticatedNotifier notifier) {
    final container = ProviderContainer(
      overrides: [
        authApiServiceProvider.overrideWithValue(api),
        authRepositoryProvider.overrideWithValue(repository),
        authStorageProvider.overrideWithValue(_authStorage()),
        authStateProvider.overrideWith(() => notifier),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  testWidgets(
      'a signed-out visitor can open /profile/:username but not the '
      'protected profile sub-routes', (tester) async {
    final notifier = _GatedUnauthenticatedNotifier();
    final container = containerFor(notifier);
    final router = container.read(routerProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    notifier.gate.complete(const AuthState.unauthenticated());
    await tester.pumpAndSettle();

    router.go('/profile/testuser');
    await tester.pumpAndSettle();

    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('@testuser'), findsOneWidget);

    // Static sub-routes stay behind auth.
    router.go('/profile/edit');
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/auth/login',
    );
    expect(find.text('Edit profile'), findsNothing);
  });

  testWidgets('a public-profile deep link survives auth initialization',
      (tester) async {
    final notifier = _GatedUnauthenticatedNotifier();
    final container = containerFor(notifier);
    final router = container.read(routerProvider);

    // Simulate the platform delivering the deep link while auth is still
    // resolving (cold start).
    router.go('/profile/testuser');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    // Still initializing — the public route must not be bounced to splash.
    expect(find.text('Test User'), findsOneWidget);

    notifier.gate.complete(const AuthState.unauthenticated());
    await tester.pumpAndSettle();

    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('@testuser'), findsOneWidget);
  });
}
