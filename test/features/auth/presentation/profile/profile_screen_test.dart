import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/app/spacing.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/presentation/profile/edit_profile_screen.dart';
import 'package:flux/features/auth/presentation/profile/profile_placeholder_data.dart';
import 'package:flux/features/auth/presentation/profile/profile_screen.dart';
import 'package:flux/features/auth/presentation/profile/widgets/profile_suggested_section.dart';
import 'package:flux/features/auth/providers/auth_provider.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/auth_state.dart';
import 'package:flux/features/auth/providers/profile_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';
import 'package:flux/features/auth/services/profile_sharer.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Records Share Profile invocations instead of opening the native sheet.
class _FakeProfileSharer implements ProfileSharer {
  final List<({String displayName, String username, String profileUrl})>
      shares = [];
  Object? failure;

  @override
  Future<void> shareProfile({
    required String displayName,
    required String username,
    required String profileUrl,
  }) async {
    if (failure != null) throw failure!;
    shares.add((
      displayName: displayName,
      username: username,
      profileUrl: profileUrl,
    ));
  }
}

late MockAuthApiService mockApiService;
late MockAuthRepository mockRepository;

/// Authenticated session replacement — used for the cached-identity
/// fallback test (same wholesale replacement as the shell tests).
class _FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return const AuthState.authenticated(
      accessToken: 'test-token',
      userId: 'u1',
      email: 't@x.dev',
      username: 'tester',
      displayName: 'Tester',
    );
  }
}

/// Stand-in for the screens the profile screen links to (edit, change
/// password, friends): renders its label plus an explicit back action so
/// the return-to-profile leg is deterministic.
class _MarkerScreen extends StatelessWidget {
  final String label;

  const _MarkerScreen(this.label);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: Center(
        child: TextButton(
          onPressed: () => context.pop(),
          child: const Text('Go back'),
        ),
      ),
    );
  }
}

UserProfile _baselineProfile() => UserProfile(
      id: 'user-1',
      email: 'test@flux.test',
      username: 'testuser',
      displayName: 'Test User',
      avatarUrl: null,
      bio: 'Hello Flux',
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
      profileUrl: 'https://web.aurexflux.top/u/testuser',
    );

AuthStorage _authStorage() {
  final mock = MockFlutterSecureStorage();
  when(() => mock.read(key: any(named: 'key'))).thenAnswer((_) async => null);
  when(() => mock.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((_) async {});
  when(() => mock.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  when(() => mock.deleteAll()).thenAnswer((_) async {});
  return AuthStorage(SecureStorage(mock));
}

Widget _app({
  bool authenticatedAuthState = false,
  bool realEditScreen = false,
  ProfileSharer? sharer,
}) {
  final overrides = <Override>[
    authApiServiceProvider.overrideWithValue(mockApiService),
    authRepositoryProvider.overrideWithValue(mockRepository),
    authStorageProvider.overrideWithValue(_authStorage()),
    if (sharer != null) profileSharerProvider.overrideWithValue(sharer),
  ];
  if (authenticatedAuthState) {
    overrides.add(authStateProvider.overrideWith(_FakeAuthNotifier.new));
  }

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: '/profile',
        routes: [
          GoRoute(
            path: '/profile',
            name: 'profile',
            builder: (_, __) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/profile/edit',
            name: 'editProfile',
            builder: (_, __) => realEditScreen
                ? const EditProfileScreen()
                : const _MarkerScreen('Edit Profile Screen'),
          ),
          GoRoute(
            path: '/profile/change-password',
            name: 'changePassword',
            builder: (_, __) => const _MarkerScreen('Change Password Screen'),
          ),
          GoRoute(
            path: '/friends',
            name: 'friends',
            builder: (_, __) => const _MarkerScreen('Friends Screen'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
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
    when(() => mockApiService.getProfile())
        .thenAnswer((_) async => _baselineProfile());
  });

  group('ProfileScreen — structure', () {
    testWidgets('renders the complete profile structure for the loaded user',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // §3A header: username centred, create / connections / menu actions.
      expect(find.text('testuser'), findsOneWidget);
      expect(find.byIcon(Icons.add_box_outlined), findsOneWidget);
      expect(find.byIcon(Icons.group_outlined), findsOneWidget);
      expect(find.byIcon(Icons.menu), findsOneWidget);

      // §3B identity: display name + real counts. The backend's profile
      // response has no post/follow counts yet (Task 04), so the three
      // stats render as 0 instead of the old mock numbers.
      expect(find.text('Test User'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(3));
      expect(find.text('posts'), findsOneWidget);
      expect(find.text('followers'), findsOneWidget);
      expect(find.text('following'), findsOneWidget);

      // §3C bio.
      expect(find.text('Hello Flux'), findsOneWidget);

      // §3D highlights with Add + empty-state hint.
      expect(find.text('Add'), findsOneWidget);
      expect(find.textContaining('Your highlights will appear here'),
          findsOneWidget);

      // §3E action row (Task 03A): the Discover button was removed; the
      // suggested-accounts section keeps its own 'Discover people' header
      // further down the page.
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Share Profile'), findsOneWidget);
      expect(find.text('Discover'), findsNothing);

      // §3F suggestions (the horizontal rail builds lazily, so only the
      // visible cards are in the tree — the rail test below dismisses all
      // five).
      expect(find.text('Discover people'), findsOneWidget);
      expect(find.text('Maya Chen'), findsOneWidget);
      expect(find.text('Follow'), findsWidgets);

      // Account actions live behind the menu sheet, not on the screen.
      expect(find.text('Change Password'), findsNothing);
      expect(find.text('Delete Account'), findsNothing);
      expect(find.text('Log out'), findsNothing);

      // The removed intermediate options screen is gone.
      expect(find.text('Profile Settings'), findsNothing);

      // §3G/§3H live below the fold: scroll the content area into the
      // finder window, then assert tabs and the placeholder grid. (Both
      // build lazily at the initial scroll offset.)
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.grid_on), findsOneWidget);
      expect(find.byIcon(Icons.movie_outlined), findsOneWidget);
      expect(find.byIcon(Icons.account_box), findsOneWidget);
      final header = tester.widget<SliverPersistentHeader>(
        find.byType(SliverPersistentHeader),
      );
      expect(header.pinned, isTrue);

      // Grid spec: three columns, one placeholder tile per post — asserted
      // on the sliver itself (lazy building keeps the painted count
      // viewport-dependent).
      final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      expect(
        (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount,
        3,
      );
      expect(
        (grid.delegate as SliverChildBuilderDelegate).childCount,
        ProfilePlaceholderData.placeholderPostCount,
      );
      expect(find.byIcon(Icons.image_outlined), findsWidgets);
    });

    testWidgets(
        'shows the fallback state with retry when nothing is cached and the API fails',
        (tester) async {
      when(() => mockApiService.getProfile())
          .thenThrow(const ApiException(message: 'Server error'));

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.text('Server error'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Edit Profile'), findsNothing);

      // Retry keeps trying the same load.
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Server error'), findsOneWidget);
    });

    testWidgets(
        'cached AuthState identity renders the full structure with an inline retry when the load fails',
        (tester) async {
      when(() => mockApiService.getProfile())
          .thenThrow(const ApiException(message: 'Server error'));

      await tester.pumpWidget(_app(authenticatedAuthState: true));
      await tester.pumpAndSettle();

      // Identity resolved from the cached session.
      expect(find.text('tester'), findsOneWidget);
      expect(find.text('Tester'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);

      // Non-blocking failure surfaces as a small inline row.
      expect(find.text("Couldn't load profile details."), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('ProfileScreen — navigation', () {
    testWidgets(
        'Edit Profile opens the edit screen in one direct step; back returns to profile',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile Screen'), findsOneWidget);

      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();

      // Returning from a pushed route may restore a mid-page scroll
      // offset; bring the profile back to its top before asserting.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
      await tester.pumpAndSettle();

      expect(find.text('testuser'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets('header menu opens the account sheet with the existing actions',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await _openMenu(tester);

      expect(find.text('test@flux.test'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets(
        'Change Password opens from the menu sheet; back returns to profile',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await _openMenu(tester);
      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();

      expect(find.text('Change Password Screen'), findsOneWidget);
      expect(find.text('Delete Account'), findsNothing); // sheet closed

      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();

      // Back at the top of the profile (see the note in the edit test).
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
      await tester.pumpAndSettle();

      expect(find.text('testuser'), findsOneWidget);
    });

    testWidgets('connections action opens the friends screen', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.group_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Friends Screen'), findsOneWidget);
    });
  });

  group('ProfileScreen — account actions', () {
    testWidgets('delete account success closes the dialog and logs out',
        (tester) async {
      when(() => mockApiService.deleteAccount(any()))
          .thenAnswer((_) async {});

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await _openMenu(tester);
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      // Sheet closed, confirmation dialog open.
      expect(find.text('Log out'), findsNothing);
      expect(find.text('Delete Account'), findsOneWidget);
      expect(find.textContaining('This will deactivate your account'),
          findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      // Dialog closed by the success path; the existing logout ran.
      expect(find.textContaining('This will deactivate your account'),
          findsNothing);
      verify(() => mockRepository.logout()).called(1);
    });

    testWidgets('delete account failure keeps the dialog open with the error',
        (tester) async {
      when(() => mockApiService.deleteAccount(any())).thenThrow(
        const ApiException(
          message: 'Wrong password',
          statusCode: 400,
          code: 'INVALID_PASSWORD',
        ),
      );

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await _openMenu(tester);
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'WrongPassword1');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Password is incorrect'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      verifyNever(() => mockRepository.logout());
    });

    testWidgets('Log out signs the user out and closes the sheet',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await _openMenu(tester);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(find.text('Log out'), findsNothing);
      verify(() => mockRepository.logout()).called(1);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProfileScreen)),
      );
      expect(
        container.read(authStateProvider).value,
        isA<AuthStateUnauthenticated>(),
      );
    });
  });

  group('ProfileScreen — content tabs and suggestions', () {
    testWidgets('content tabs switch between grid and empty states',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // The grid builds lazily: bring it into the finder window first.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await tester.pumpAndSettle();

      // Posts grid by default.
      expect(find.byIcon(Icons.image_outlined), findsWidgets);

      await tester.ensureVisible(find.byIcon(Icons.movie_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.movie_outlined));
      await tester.pumpAndSettle();

      expect(find.text('No videos yet'), findsOneWidget);
      expect(find.byIcon(Icons.image_outlined), findsNothing);

      await tester.tap(find.byIcon(Icons.account_box));
      await tester.pumpAndSettle();

      expect(find.text('No tagged posts yet'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.grid_on));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.image_outlined), findsWidgets);
      expect(find.text('No videos yet'), findsNothing);
    });

    testWidgets('suggestions support dismiss and follow', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Discover people'));
      await tester.pumpAndSettle();

      // Dismiss the first card.
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      expect(find.text('Maya Chen'), findsNothing);
      expect(find.text('Follow'), findsNWidgets(4));

      // Follow the new first card (local state only).
      await tester.tap(find.text('Follow').first);
      await tester.pumpAndSettle();
      expect(find.text('Following'), findsOneWidget);
      expect(find.text('Follow'), findsNWidgets(3));
    });

    testWidgets('suggestions rail hides once every card is dismissed',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Discover people'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.close).first);
        await tester.pumpAndSettle();
      }

      expect(find.text('Discover people'), findsNothing);
      expect(find.text('Follow'), findsNothing);
    });
  });

  group('ProfileScreen — Task 03A refinements', () {
    testWidgets(
        'action row keeps only Edit Profile and Share Profile; the '
        'suggested-accounts section remains', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // The two remaining actions.
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Share Profile'), findsOneWidget);

      // The Discover action button is gone from the row (exact text — the
      // suggested section's 'Discover people' header is separate).
      expect(find.text('Discover'), findsNothing);

      // The suggested-accounts section is untouched and still rendered.
      expect(find.text('Discover people'), findsOneWidget);
      expect(find.text('Maya Chen'), findsOneWidget);
      expect(find.text('Follow'), findsWidgets);
    });

    testWidgets(
        'content tabs sit below a clear gap after the suggested rail',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // The separation lives at the end of the suggested section, after
      // the cards and before the pinned tabs sliver (Task 03A §1.2).
      final gap = find.descendant(
        of: find.byType(ProfileSuggestedSection),
        matching: find.byWidgetPredicate(
          (w) => w is SizedBox && w.height == Spacing.xl,
        ),
      );
      expect(gap, findsOneWidget);

      // The pinned tab header is unchanged (it only enters the finder
      // window once the scroll position reaches it).
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await tester.pumpAndSettle();
      final header = tester.widget<SliverPersistentHeader>(
        find.byType(SliverPersistentHeader),
      );
      expect(header.pinned, isTrue);
    });
  });

  group('ProfileScreen — real profile data (Task 04)', () {
    testWidgets(
        'a fresh session shows a loading presentation, not placeholder identity',
        (tester) async {
      final gate = Completer<UserProfile>();
      when(() => mockApiService.getProfile()).thenAnswer((_) => gate.future);

      await tester.pumpWidget(_app());
      // Bounded pumps: the loading view holds an infinite spinner, so
      // pumpAndSettle would never settle while it is on screen.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Loading: a stable spinner, no flashed identity and no error copy.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Profile unavailable'), findsNothing);
      expect(find.text('testuser'), findsNothing);
      expect(find.text('Test User'), findsNothing);

      // Resolving the load swaps to the real identity.
      gate.complete(_baselineProfile());
      await tester.pump(); // resolve the future
      await tester.pumpAndSettle(); // spinner unmounted, layout settles

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('testuser'), findsOneWidget);
      expect(find.text('Test User'), findsOneWidget);
    });

    testWidgets('missing bio and avatar fall back to the existing empty '
        'presentation without invented data', (tester) async {
      when(() => mockApiService.getProfile()).thenAnswer(
        (_) async => UserProfile(
          id: 'user-1',
          email: 'test@flux.test',
          username: 'testuser',
          displayName: null,
          avatarUrl: null,
          bio: null,
          isVerified: false,
          createdAt: DateTime(2026, 1, 1),
        ),
      );

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // No bio section content; display name falls back to the username.
      expect(find.text('Hello Flux'), findsNothing);
      expect(find.text('testuser'), findsWidgets);

      // The avatar renders the letter fallback (no crash, no fake image).
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'a failed refresh keeps the cached profile visible with an inline retry',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // First load succeeded — real identity on screen.
      expect(find.text('testuser'), findsOneWidget);

      // A later refresh fails (e.g. offline after mount).
      when(() => mockApiService.getProfile()).thenThrow(
        const ApiException(message: 'Server error'),
      );
      await ProviderScope.containerOf(
        tester.element(find.byType(ProfileScreen)),
      ).read(profileProvider.notifier).loadProfile();
      await tester.pumpAndSettle();

      // The cached profile survives the failure and the retry row shows.
      expect(find.text('testuser'), findsOneWidget);
      expect(find.text('Test User'), findsOneWidget);
      expect(find.text("Couldn't load profile details."), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets(
        'editing the profile propagates to the Profile screen on return',
        (tester) async {
      when(() => mockApiService.updateProfile(
            displayName: any(named: 'displayName'),
            username: any(named: 'username'),
            avatarUrl: any(named: 'avatarUrl'),
            bio: any(named: 'bio'),
            gender: any(named: 'gender'),
            aiGeneratedProfile: any(named: 'aiGeneratedProfile'),
          )).thenAnswer(
        (_) async => UserProfile(
          id: 'user-1',
          email: 'test@flux.test',
          username: 'testuser',
          displayName: 'Renamed User',
          avatarUrl: null,
          bio: 'Freshly edited bio',
          isVerified: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      );

      await tester.pumpWidget(_app(realEditScreen: true));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      // Real edit screen: change name + bio and save.
      await tester.enterText(
        find.byType(TextField).at(0),
        'Renamed User',
      );
      await tester.enterText(find.byType(TextField).at(2), 'Freshly edited bio');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Back on the profile: the updated values are displayed (Task 04
      // §6.2/§6.4) without needing a manual reload.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
      await tester.pumpAndSettle();

      expect(find.text('Renamed User'), findsOneWidget);
      expect(find.text('Freshly edited bio'), findsOneWidget);
      expect(find.text('Test User'), findsNothing);
    });
  });

  group('ProfileScreen — Share Profile (Task 05)', () {
    testWidgets('shares display name, username and the backend profile URL',
        (tester) async {
      final sharer = _FakeProfileSharer();
      await tester.pumpWidget(_app(sharer: sharer));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Share Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share Profile'));
      await tester.pumpAndSettle();

      expect(sharer.shares, hasLength(1));
      expect(sharer.shares.single.displayName, 'Test User');
      expect(sharer.shares.single.username, 'testuser');
      expect(
        sharer.shares.single.profileUrl,
        'https://web.aurexflux.top/u/testuser',
      );
    });

    testWidgets('falls back to the Flux deep link when no URL is cached',
        (tester) async {
      when(() => mockApiService.getProfile()).thenAnswer(
        (_) async => UserProfile(
          id: 'user-1',
          email: 'test@flux.test',
          username: 'testuser',
          displayName: 'Test User',
          avatarUrl: null,
          bio: null,
          isVerified: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      final sharer = _FakeProfileSharer();
      await tester.pumpWidget(_app(sharer: sharer));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Share Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share Profile'));
      await tester.pumpAndSettle();

      expect(
        sharer.shares.single.profileUrl,
        'flux://app/profile/testuser',
      );
    });

    testWidgets('a failed share sheet is reported without crashing',
        (tester) async {
      final sharer = _FakeProfileSharer()..failure = Exception('no sheet');
      await tester.pumpWidget(_app(sharer: sharer));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Share Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Could not open the share sheet.'), findsOneWidget);
      expect(find.text('Share Profile'), findsOneWidget);
    });
  });

  group('ProfileScreen — layout', () {
    testWidgets('no overflow on a 320dp screen with long identity content',
        (tester) async {
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2.0; // 320 x 640 logical
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      when(() => mockApiService.getProfile()).thenAnswer((_) async => UserProfile(
            id: 'user-1',
            email: 'test@flux.test',
            username: 'averyveryverylongusername',
            displayName: 'A Very Long Display Name That Keeps Going On',
            avatarUrl: null,
            bio: 'A deliberately long biography that wraps across several '
                'lines so the narrowest supported layout has to handle it '
                'gracefully without ever overflowing.',
            isVerified: true,
            createdAt: DateTime(2026, 1, 1),
          ));

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // Widget tests fail automatically on layout overflow exceptions;
      // reaching this point means the 320-wide layout is clean.
      expect(tester.takeException(), isNull);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('averyveryverylongusername'), findsOneWidget);
    });
  });
}
