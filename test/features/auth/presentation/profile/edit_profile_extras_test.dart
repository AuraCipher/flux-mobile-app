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
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/profile_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

late MockAuthApiService mockApiService;
late MockAuthRepository mockRepository;

UserProfile _profile({
  String? gender,
  bool aiGeneratedProfile = false,
  List<ProfileLink> links = const [],
  List<ProfileBanner> banners = const [],
}) =>
    UserProfile(
      id: 'user-1',
      email: 'test@flux.test',
      username: 'testuser',
      displayName: 'Test User',
      avatarUrl: 'https://example.com/old.png',
      bio: 'Hello Flux',
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
      gender: gender,
      aiGeneratedProfile: aiGeneratedProfile,
      links: links,
      banners: banners,
      profileUrl: 'https://web.aurexflux.top/u/testuser',
    );

void _stubUpdateEcho() {
  when(() => mockApiService.updateProfile(
        displayName: any(named: 'displayName'),
        username: any(named: 'username'),
        avatarUrl: any(named: 'avatarUrl'),
        bio: any(named: 'bio'),
        gender: any(named: 'gender'),
        aiGeneratedProfile: any(named: 'aiGeneratedProfile'),
      )).thenAnswer((invocation) async {
    return _profile(
      gender: invocation.namedArguments[#gender] as String?,
      aiGeneratedProfile:
          invocation.namedArguments[#aiGeneratedProfile] as bool? ?? false,
    );
  });
}

void _verifyNeverUpdateProfile() => verifyNever(() => mockApiService
    .updateProfile(
      displayName: any(named: 'displayName'),
      username: any(named: 'username'),
      avatarUrl: any(named: 'avatarUrl'),
      bio: any(named: 'bio'),
      gender: any(named: 'gender'),
      aiGeneratedProfile: any(named: 'aiGeneratedProfile'),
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

Future<void> _openScreen(WidgetTester tester, {UserProfile? profile}) async {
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
      .thenAnswer((_) async => profile ?? _profile());
  await container.read(profileProvider.notifier).loadProfile();

  await tester.tap(find.text('Open Edit'));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _dialogTextField(int index) => find
    .descendant(of: find.byType(AlertDialog), matching: find.byType(TextField))
    .at(index);

Finder _dialogSave() =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text('Save'));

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

  group('EditProfileScreen — gender', () {
    testWidgets('shows the neutral placeholder when nothing was chosen',
        (tester) async {
      await _openScreen(tester);

      expect(find.text('Prefer not to say'), findsOneWidget);
    });

    testWidgets('persists a selection immediately and reflects it',
        (tester) async {
      _stubUpdateEcho();
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Prefer not to say'));
      expect(find.text('Female'), findsOneWidget);

      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateProfile(
            displayName: null,
            username: null,
            avatarUrl: null,
            bio: null,
            gender: 'female',
            aiGeneratedProfile: null,
          )).called(1);
      expect(find.text('Female'), findsOneWidget);
      expect(find.text('Prefer not to say'), findsNothing);
    });

    testWidgets('shows the persisted selection on load', (tester) async {
      await _openScreen(tester, profile: _profile(gender: 'non_binary'));

      expect(find.text('Non-binary'), findsOneWidget);
    });

    testWidgets('re-selecting the current option makes no request',
        (tester) async {
      await _openScreen(tester, profile: _profile(gender: 'male'));

      await _tapVisible(tester, find.text('Male'));
      await tester.tap(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Male'),
        ),
      );
      await tester.pumpAndSettle();

      _verifyNeverUpdateProfile();
    });

    testWidgets('a failed save keeps the previous value and reports it',
        (tester) async {
      when(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
            gender: any(named: 'gender'),
            aiGeneratedProfile: any(named: 'aiGeneratedProfile'),
          )).thenThrow(const ApiException(
        message: 'Server unavailable',
        statusCode: 500,
      ));
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Prefer not to say'));
      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not update gender. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Prefer not to say'), findsOneWidget);
    });
  });

  group('EditProfileScreen — AI-generated profile label', () {
    testWidgets('loads the persisted switch value', (tester) async {
      await _openScreen(tester, profile: _profile(aiGeneratedProfile: true));

      final toggle = tester.widget<Switch>(find.byType(Switch));
      expect(toggle.value, isTrue);
    });

    testWidgets('toggling saves immediately', (tester) async {
      _stubUpdateEcho();
      await _openScreen(tester);

      final switchFinder = find.byType(Switch);
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateProfile(
            displayName: null,
            username: null,
            avatarUrl: null,
            bio: null,
            gender: null,
            aiGeneratedProfile: true,
          )).called(1);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('a failed toggle keeps the previous value and reports it',
        (tester) async {
      when(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
            gender: any(named: 'gender'),
            aiGeneratedProfile: any(named: 'aiGeneratedProfile'),
          )).thenThrow(const ApiException(
        message: 'Server unavailable',
        statusCode: 500,
      ));
      await _openScreen(tester);

      final switchFinder = find.byType(Switch);
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(
        find.text('Could not update this setting. Please try again.'),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });
  });

  group('EditProfileScreen — links', () {
    testWidgets('adds a link and shows it in the list', (tester) async {
      when(() => mockApiService.createLink(
            title: any(named: 'title'),
            url: any(named: 'url'),
          )).thenAnswer((_) async => ProfileLink(
            id: 'link-1',
            title: 'My site',
            url: 'https://example.com',
          ));
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Add link'));
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.enterText(_dialogTextField(0), 'My site');
      await tester.enterText(_dialogTextField(1), 'https://example.com');
      await tester.tap(_dialogSave());
      await tester.pumpAndSettle();

      verify(() => mockApiService.createLink(
            title: 'My site',
            url: 'https://example.com',
          )).called(1);
      expect(find.text('My site'), findsOneWidget);
      expect(find.text('No links added yet.'), findsNothing);
    });

    testWidgets('rejects an empty title and a javascript: URL', (tester) async {
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Add link'));
      await tester.enterText(_dialogTextField(1), 'javascript:alert(1)');
      await tester.tap(_dialogSave());
      await tester.pumpAndSettle();

      expect(find.text('Title is required'), findsOneWidget);
      expect(
        find.text('Only HTTP and HTTPS URLs are supported'),
        findsOneWidget,
      );
      verifyNever(() => mockApiService.createLink(
            title: any(named: 'title'),
            url: any(named: 'url'),
          ));
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('edits an existing link', (tester) async {
      when(() => mockApiService.updateLink(
            any(),
            title: any(named: 'title'),
            url: any(named: 'url'),
          )).thenAnswer((_) async => ProfileLink(
            id: 'link-1',
            title: 'New title',
            url: 'https://old.example.com',
          ));
      await _openScreen(
        tester,
        profile: _profile(links: [
          ProfileLink(
            id: 'link-1',
            title: 'Old title',
            url: 'https://old.example.com',
          ),
        ]),
      );

      await _tapVisible(tester, find.byTooltip('Edit'));
      await tester.enterText(_dialogTextField(0), 'New title');
      await tester.tap(_dialogSave());
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateLink(
            'link-1',
            title: 'New title',
            url: 'https://old.example.com',
          )).called(1);
      expect(find.text('New title'), findsOneWidget);
      expect(find.text('Old title'), findsNothing);
    });

    testWidgets('removes a link', (tester) async {
      when(() => mockApiService.deleteLink(any()))
          .thenAnswer((_) async => ());
      await _openScreen(
        tester,
        profile: _profile(links: [
          ProfileLink(
            id: 'link-1',
            title: 'Old title',
            url: 'https://old.example.com',
          ),
        ]),
      );

      await _tapVisible(tester, find.byTooltip('Remove'));

      verify(() => mockApiService.deleteLink('link-1')).called(1);
      expect(find.text('Old title'), findsNothing);
      expect(find.text('No links added yet.'), findsOneWidget);
    });

    testWidgets('a failed removal keeps the link and reports it',
        (tester) async {
      when(() => mockApiService.deleteLink(any())).thenThrow(
        const ApiException(message: 'Server unavailable', statusCode: 500),
      );
      await _openScreen(
        tester,
        profile: _profile(links: [
          ProfileLink(
            id: 'link-1',
            title: 'Old title',
            url: 'https://old.example.com',
          ),
        ]),
      );

      await _tapVisible(tester, find.byTooltip('Remove'));

      expect(
        find.text('Could not remove link. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Old title'), findsOneWidget);
    });
  });

  group('EditProfileScreen — banners', () {
    testWidgets('adds a banner with the chosen kind', (tester) async {
      when(() => mockApiService.createBanner(
            kind: any(named: 'kind'),
            title: any(named: 'title'),
            url: any(named: 'url'),
          )).thenAnswer((_) async => ProfileBanner(
            id: 'banner-1',
            kind: 'profile',
            title: 'My other profile',
            url: 'https://example.com/me',
          ));
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Add banners'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Profile'));
      await tester.pumpAndSettle();
      await tester.enterText(_dialogTextField(0), 'My other profile');
      await tester.enterText(_dialogTextField(1), 'https://example.com/me');
      await tester.tap(_dialogSave());
      await tester.pumpAndSettle();

      verify(() => mockApiService.createBanner(
            kind: 'profile',
            title: 'My other profile',
            url: 'https://example.com/me',
          )).called(1);
      expect(find.text('My other profile'), findsOneWidget);
    });

    testWidgets('edits and removes an existing banner', (tester) async {
      when(() => mockApiService.updateBanner(
            any(),
            kind: any(named: 'kind'),
            title: any(named: 'title'),
            url: any(named: 'url'),
          )).thenAnswer((_) async => ProfileBanner(
            id: 'banner-1',
            kind: 'other',
            title: 'Updated banner',
            url: 'https://music.example.com',
          ));
      when(() => mockApiService.deleteBanner(any()))
          .thenAnswer((_) async => ());
      await _openScreen(
        tester,
        profile: _profile(banners: [
          ProfileBanner(
            id: 'banner-1',
            kind: 'music',
            title: 'Playlist',
            url: 'https://music.example.com',
          ),
        ]),
      );

      await _tapVisible(tester, find.byTooltip('Edit'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Other'));
      await tester.pumpAndSettle();
      await tester.enterText(_dialogTextField(0), 'Updated banner');
      await tester.tap(_dialogSave());
      await tester.pumpAndSettle();

      verify(() => mockApiService.updateBanner(
            'banner-1',
            kind: 'other',
            title: 'Updated banner',
            url: 'https://music.example.com',
          )).called(1);
      expect(find.text('Updated banner'), findsOneWidget);

      await _tapVisible(tester, find.byTooltip('Remove'));
      verify(() => mockApiService.deleteBanner('banner-1')).called(1);
      expect(find.text('Updated banner'), findsNothing);
      expect(find.text('No banners added yet.'), findsOneWidget);
    });

    testWidgets('rejects an unsupported URL before any request',
        (tester) async {
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Add banners'));
      await tester.enterText(_dialogTextField(0), 'Banner');
      await tester.enterText(_dialogTextField(1), 'ftp://example.com');
      await tester.tap(_dialogSave());
      await tester.pumpAndSettle();

      expect(
        find.text('Only HTTP and HTTPS URLs are supported'),
        findsOneWidget,
      );
      verifyNever(() => mockApiService.createBanner(
            kind: any(named: 'kind'),
            title: any(named: 'title'),
            url: any(named: 'url'),
          ));
    });
  });

  group('EditProfileScreen — reorder grid', () {
    testWidgets('stays visible but has no tap behaviour', (tester) async {
      await _openScreen(tester);

      await _tapVisible(tester, find.text('Reorder grid'));

      // Nothing opens and nothing is saved.
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Switch), findsOneWidget);
      _verifyNeverUpdateProfile();
    });
  });
}
