import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/presentation/profile/edit_profile_screen.dart';
import 'package:flux/features/auth/presentation/widgets/flux_button.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/profile_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';
import 'package:flux/shared/widgets/flux_avatar.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

late MockAuthApiService mockApiService;
late MockAuthRepository mockRepository;

/// The profile the editing session starts from.
UserProfile _baselineProfile() => UserProfile(
      id: 'user-1',
      email: 'test@flux.test',
      username: 'testuser',
      displayName: 'Test User',
      avatarUrl: 'https://example.com/old.png',
      bio: 'Hello Flux',
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
    );

void _stubUpdateProfileSuccess() {
  when(() => mockApiService.updateProfile(
        displayName: any(named: 'displayName'),
        username: any(named: 'username'),
        avatarUrl: any(named: 'avatarUrl'),
        bio: any(named: 'bio'),
      )).thenAnswer((_) async => _baselineProfile());
}

void _stubUpdateProfileFailure(ApiException error) {
  when(() => mockApiService.updateProfile(
        displayName: any(named: 'displayName'),
        username: any(named: 'username'),
        avatarUrl: any(named: 'avatarUrl'),
        bio: any(named: 'bio'),
      )).thenThrow(error);
}

void _verifyNeverUpdateProfile() => verifyNever(() => mockApiService
    .updateProfile(
      displayName: any(named: 'displayName'),
      username: any(named: 'username'),
      avatarUrl: any(named: 'avatarUrl'),
      bio: any(named: 'bio'),
    ));

AuthStorage _authStorage() {
  final mock = MockFlutterSecureStorage();
  when(() => mock.read(key: any(named: 'key'))).thenAnswer((_) async => null);
  when(() => mock.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((_) async {});
  when(() => mock.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  when(() => mock.deleteAll()).thenAnswer((_) async {});
  return AuthStorage(SecureStorage(mock));
}

Widget _app(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            name: 'home',
            builder: (context, _) => TextButton(
              onPressed: () => context.pushNamed('editProfile'),
              child: const Text('Open Edit'),
            ),
          ),
          GoRoute(
            path: '/profile/edit',
            name: 'editProfile',
            builder: (_, __) => const EditProfileScreen(),
          ),
        ],
      ),
    ),
  );
}

/// Pumps the app, loads the profile through the (mocked) API, then opens
/// the edit screen — the normal push-from-ProfileScreen path. [profile]
/// replaces the default baseline for layout-focused tests.
Future<void> _openScreen(
  WidgetTester tester, {
  UserProfile? profile,
}) async {
  final container = ProviderContainer(
    overrides: [
      authApiServiceProvider.overrideWithValue(mockApiService),
      authRepositoryProvider.overrideWithValue(mockRepository),
      authStorageProvider.overrideWithValue(_authStorage()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(_app(container));

  when(() => mockApiService.getProfile())
      .thenAnswer((_) async => profile ?? _baselineProfile());
  await container.read(profileProvider.notifier).loadProfile();

  await tester.tap(find.text('Open Edit'));
  await tester.pumpAndSettle();
}

/// The four fields always render in this order.
enum _Field { displayName, username, bio, avatarUrl }

Future<void> _enterField(WidgetTester tester, _Field field, String text) async {
  await tester.enterText(find.byType(TextField).at(field.index), text);
}

Future<void> _save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Save Changes'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save Changes'));
  await tester.pump();
}

TextField _fieldWidget(WidgetTester tester, _Field field) =>
    tester.widget<TextField>(find.byType(TextField).at(field.index));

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

  group('EditProfileScreen — rendering', () {
    testWidgets('shows the current profile values in all four fields',
        (tester) async {
      await _openScreen(tester);

      expect(
        _fieldWidget(tester, _Field.displayName).controller!.text,
        'Test User',
      );
      expect(
        _fieldWidget(tester, _Field.username).controller!.text,
        'testuser',
      );
      expect(_fieldWidget(tester, _Field.bio).controller!.text, 'Hello Flux');
      expect(
        _fieldWidget(tester, _Field.avatarUrl).controller!.text,
        'https://example.com/old.png',
      );
      expect(find.text('Save Changes'), findsOneWidget);
    });
  });

  group('EditProfileScreen — client-side validation', () {
    testWidgets('rejects a username shorter than 3 characters before any request',
        (tester) async {
      await _openScreen(tester);
      await _enterField(tester, _Field.username, 'ab');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        _fieldWidget(tester, _Field.username).decoration!.errorText,
        'Username must be at least 3 characters',
      );
      _verifyNeverUpdateProfile();
    });

    testWidgets('rejects a username with invalid characters', (tester) async {
      await _openScreen(tester);
      await _enterField(tester, _Field.username, 'bad name!');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        _fieldWidget(tester, _Field.username).decoration!.errorText,
        'Username can only contain letters, numbers, and underscores',
      );
      _verifyNeverUpdateProfile();
    });

    testWidgets('rejects a javascript: avatar URL before any request',
        (tester) async {
      await _openScreen(tester);
      await _enterField(tester, _Field.avatarUrl, 'javascript:alert(1)');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        _fieldWidget(tester, _Field.avatarUrl).decoration!.errorText,
        'Only HTTP and HTTPS URLs are supported',
      );
      _verifyNeverUpdateProfile();
    });

    testWidgets('rejects a data: avatar URL and a relative path',
        (tester) async {
      await _openScreen(tester);

      await _enterField(tester, _Field.avatarUrl, 'data:image/png;base64,AAAA');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();
      expect(
        _fieldWidget(tester, _Field.avatarUrl).decoration!.errorText,
        'Only HTTP and HTTPS URLs are supported',
      );

      await _enterField(tester, _Field.avatarUrl, '/relative/path.png');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();
      expect(
        _fieldWidget(tester, _Field.avatarUrl).decoration!.errorText,
        'Enter a valid HTTP or HTTPS URL',
      );
      _verifyNeverUpdateProfile();
    });

    testWidgets('rejects a bio longer than 500 characters', (tester) async {
      await _openScreen(tester);
      await _enterField(tester, _Field.bio, 'a' * 501);
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        _fieldWidget(tester, _Field.bio).decoration!.errorText,
        'Bio must be at most 500 characters',
      );
      _verifyNeverUpdateProfile();
    });

    testWidgets('rejects clearing the display name while it is set',
        (tester) async {
      await _openScreen(tester);
      await _enterField(tester, _Field.displayName, '');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        _fieldWidget(tester, _Field.displayName).decoration!.errorText,
        "Display name can't be empty",
      );
      _verifyNeverUpdateProfile();
    });

    testWidgets('accepts an http:// avatar URL and a 30-char username',
        (tester) async {
      _stubUpdateProfileSuccess();
      await _openScreen(tester);

      await _enterField(tester, _Field.username, 'a' * 30);
      await _enterField(tester, _Field.avatarUrl, 'http://example.com/a.png');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      // Both changes went through and the screen popped back.
      expect(find.text('Open Edit'), findsOneWidget);
      verify(() => mockApiService.updateProfile(
            displayName: null,
            username: 'a' * 30,
            avatarUrl: 'http://example.com/a.png',
            bio: null,
          )).called(1);
    });
  });

  group('EditProfileScreen — update behavior', () {
    testWidgets('sends only the changed field and pops on success',
        (tester) async {
      _stubUpdateProfileSuccess();
      await _openScreen(tester);

      await _enterField(tester, _Field.displayName, 'New Name');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateProfile(
            displayName: 'New Name',
            username: null,
            avatarUrl: null,
            bio: null,
          )).called(1);
      expect(find.text('Open Edit'), findsOneWidget);
    });

    testWidgets('trims surrounding whitespace before sending', (tester) async {
      _stubUpdateProfileSuccess();
      await _openScreen(tester);

      await _enterField(tester, _Field.displayName, '  New Name  ');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateProfile(
            displayName: 'New Name',
            username: null,
            avatarUrl: null,
            bio: null,
          )).called(1);
    });

    testWidgets('clearing the bio sends an empty string (API permits clearing)',
        (tester) async {
      _stubUpdateProfileSuccess();
      await _openScreen(tester);

      await _enterField(tester, _Field.bio, '');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateProfile(
            displayName: null,
            username: null,
            avatarUrl: null,
            bio: '',
          )).called(1);
      expect(find.text('Open Edit'), findsOneWidget);
    });

    testWidgets(
        'an emptied avatar URL is preserved (API cannot clear it) and no '
        'request is made when nothing changed', (tester) async {
      _stubUpdateProfileSuccess();
      await _openScreen(tester);

      await _enterField(tester, _Field.avatarUrl, '');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pumpAndSettle();

      // Emptied avatar URL = "no change" (the API has no clear path), and
      // with nothing else edited the save short-circuits without a request.
      _verifyNeverUpdateProfile();
      expect(find.text('Open Edit'), findsOneWidget);
    });
  });

  group('EditProfileScreen — server errors', () {
    testWidgets('places USERNAME_TAKEN on the username field and stays',
        (tester) async {
      _stubUpdateProfileFailure(const ApiException(
        message: 'Username is already taken',
        statusCode: 409,
        code: 'USERNAME_TAKEN',
      ));
      await _openScreen(tester);

      await _enterField(tester, _Field.username, 'takenname');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        _fieldWidget(tester, _Field.username).decoration!.errorText,
        'Username is already taken',
      );
      // Still on the edit screen — no pop on failure.
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('shows the username cooldown message with remaining time',
        (tester) async {
      _stubUpdateProfileFailure(const ApiException(
        message: 'You can change your username again in 24 hours',
        statusCode: 429,
        code: 'USERNAME_COOLDOWN',
      ));
      await _openScreen(tester);

      await _enterField(tester, _Field.username, 'newname');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('24 hours'), findsOneWidget);
      // Not attached to the username field — it is a timing restriction.
      expect(
        _fieldWidget(tester, _Field.username).decoration!.errorText,
        isNull,
      );
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('surfaces the server VALIDATION_ERROR detail message',
        (tester) async {
      _stubUpdateProfileFailure(const ApiException(
        message: 'Username must be at least 3 characters',
        statusCode: 400,
        code: 'VALIDATION_ERROR',
      ));
      await _openScreen(tester);

      await _enterField(tester, _Field.username, 'okname');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();

      // The backend's detail (already extracted by _ensureOk) is shown in
      // the general error area — never the bare "Validation error" label.
      expect(find.textContaining('Username must be'), findsOneWidget);
      expect(find.text('Validation error'), findsNothing);
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('shows a network failure message and stays', (tester) async {
      _stubUpdateProfileFailure(const ApiException(
        message: 'Unable to connect to server. Please try again.',
        code: 'CONNECTION_ERROR',
      ));
      await _openScreen(tester);

      await _enterField(tester, _Field.bio, 'Changed bio');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Unable to connect to server. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('shows the generic failure for unexpected server errors',
        (tester) async {
      _stubUpdateProfileFailure(const ApiException(
        message: 'Something went wrong. Please try again.',
        statusCode: 500,
        code: 'INTERNAL_ERROR',
      ));
      await _openScreen(tester);

      await _enterField(tester, _Field.bio, 'Changed bio');
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Save Changes'), findsOneWidget);
    });
  });

  group('EditProfileScreen — submission state', () {
    testWidgets('shows a loading state and prevents duplicate submissions',
        (tester) async {
      final gate = Completer<UserProfile>();
      when(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
          )).thenAnswer((_) => gate.future);

      await _openScreen(tester);
      await _enterField(tester, _Field.bio, 'Changed bio');
      await tester.pumpAndSettle();

      await _save(tester);
      await tester.pump();

      // In flight: spinner replaces the label, screen stays put.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Save Changes'), findsNothing);

      // Tapping the (disabled) button again must not issue a second request.
      await tester.tap(find.byType(FluxButton));
      await tester.pump();
      verify(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
          )).called(1);

      gate.complete(_baselineProfile());
      await tester.pumpAndSettle();
      expect(find.text('Open Edit'), findsOneWidget);
    });
  });

  group('EditProfileScreen — Task 03A structure', () {
    testWidgets('renders every requested section of the reference layout',
        (tester) async {
      await _openScreen(tester);

      // §3 header: back arrow on the left with the screen title.
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.text('Edit profile'), findsOneWidget);

      // §4 identity-editing section: picture and avatar illustration side
      // by side with the accent action underneath.
      expect(find.byType(FluxAvatar), findsNWidgets(2));
      expect(find.text('Edit picture or avatar'), findsOneWidget);

      // §5 main fields in the reference order — Pronouns sits between
      // Username and Bio; Avatar URL stays below Bio (existing
      // functionality the task preserves).
      double topOf(String label) => tester.getTopLeft(find.text(label)).dy;
      final name = topOf('Name');
      final username = topOf('Username');
      final pronouns = topOf('Pronouns');
      final bio = topOf('Bio');
      final avatarUrl = topOf('Avatar URL');
      expect(name, lessThan(username));
      expect(username, lessThan(pronouns));
      expect(pronouns, lessThan(bio));
      expect(bio, lessThan(avatarUrl));

      // §6 links row.
      expect(find.text('Links'), findsOneWidget);
      expect(find.text('Add link'), findsOneWidget);

      // §7 banners section with its two-level hierarchy.
      expect(find.text('Banners'), findsOneWidget);
      expect(find.text('Add music, profiles and more.'), findsOneWidget);
      expect(find.text('Add banners'), findsOneWidget);

      // §8 gender selector container with its dropdown indicator.
      expect(find.text('Gender'), findsOneWidget);
      expect(find.text('Prefer not to say'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

      // §9 reorder grid row with its subtle affordance.
      expect(find.text('Reorder grid'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);

      // §10 AI-generated profile section with its presentational switch.
      expect(find.text('AI-generated profile'), findsOneWidget);
      expect(find.textContaining('AI-generated person'), findsOneWidget);
      expect(find.text('Learn more'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);

      // The existing save action remains the final control.
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('back arrow returns to the previous screen', (tester) async {
      await _openScreen(tester);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('Open Edit'), findsOneWidget);
      expect(find.text('Edit profile'), findsNothing);
    });

    testWidgets('visual-only sections never reach the API', (tester) async {
      _stubUpdateProfileSuccess();
      await _openScreen(tester);

      // Poke every visual placeholder: toggle the switch and tap the
      // accent links and static rows.
      await tester.ensureVisible(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      for (final target in [
        'Edit picture or avatar',
        'Add link',
        'Add banners',
        'Learn more',
        'Reorder grid',
      ]) {
        await tester.ensureVisible(find.text(target));
        await tester.pumpAndSettle();
        await tester.tap(find.text(target));
        await tester.pumpAndSettle();
      }

      // None of pronouns/gender/links/banners/AI exists in the update
      // contract, so nothing may have been sent.
      _verifyNeverUpdateProfile();
      expect(find.text('Save Changes'), findsOneWidget);

      // A save with nothing changed still short-circuits: pops back
      // without a request.
      await _save(tester);
      await tester.pumpAndSettle();
      expect(find.text('Open Edit'), findsOneWidget);
    });

    testWidgets('no overflow on a 320dp screen with long values',
        (tester) async {
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2.0; // 320 x 640 logical
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _openScreen(
        tester,
        profile: UserProfile(
          id: 'user-1',
          email: 'test@flux.test',
          username: 'averyveryverylongusername',
          displayName: 'A Very Long Display Name That Keeps Going On',
          avatarUrl: 'https://example.com/a-very-long-avatar-file-name.png',
          bio: 'A deliberately long biography that wraps across several '
              'lines so the narrowest supported layout has to handle it '
              'gracefully without ever overflowing.',
          isVerified: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      );

      // Widget tests fail automatically on layout overflow exceptions.
      expect(tester.takeException(), isNull);

      // Drag through the entire page so every section is laid out.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2400),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Save Changes'), findsOneWidget);

      // And back to the top for the header.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 2400),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit profile'), findsOneWidget);
    });
  });
}
