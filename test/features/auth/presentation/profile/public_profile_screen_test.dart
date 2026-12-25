import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/features/auth/presentation/profile/public_profile_screen.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

late MockAuthApiService mockApiService;

PublicProfile _publicProfile() => PublicProfile(
      username: 'testuser',
      displayName: 'Test User',
      avatarUrl: null,
      bio: 'Hello from the public profile',
      isVerified: true,
      links: [
        ProfileLink(
          id: 'link-1',
          title: 'My website',
          url: 'https://example.com',
        ),
      ],
      banners: [
        ProfileBanner(
          id: 'banner-1',
          kind: 'music',
          title: 'My playlist',
          url: 'https://music.example.com',
        ),
      ],
    );

Widget _app() {
  return ProviderScope(
    overrides: [
      authApiServiceProvider.overrideWithValue(mockApiService),
    ],
    child: const MaterialApp(
      home: PublicProfileScreen(username: 'testuser'),
    ),
  );
}

void main() {
  setUp(() {
    mockApiService = MockAuthApiService();
  });

  testWidgets('renders only the public fields, links and banners',
      (tester) async {
    when(() => mockApiService.getPublicProfile('testuser'))
        .thenAnswer((_) async => _publicProfile());

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('@testuser'), findsOneWidget);
    expect(find.text('Hello from the public profile'), findsOneWidget);
    expect(find.byIcon(Icons.verified), findsOneWidget);

    // Curated links and banners.
    expect(find.text('My website'), findsOneWidget);
    expect(find.text('https://example.com'), findsOneWidget);
    expect(find.text('MUSIC'), findsOneWidget);
    expect(find.text('My playlist'), findsOneWidget);

    // No account actions or private data on a public profile.
    expect(find.text('Edit Profile'), findsNothing);
    expect(find.text('Share Profile'), findsNothing);
    expect(find.textContaining('@flux.test'), findsNothing);
  });

  testWidgets('shows a loading state while the profile is fetched',
      (tester) async {
    final gate = Completer<PublicProfile>();
    when(() => mockApiService.getPublicProfile('testuser'))
        .thenAnswer((_) => gate.future);

    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gate.complete(_publicProfile());
    await tester.pumpAndSettle();

    expect(find.text('Test User'), findsOneWidget);
  });

  testWidgets('shows a friendly not-found state for an unknown username',
      (tester) async {
    when(() => mockApiService.getPublicProfile('testuser')).thenThrow(
      const ApiException(
        message: 'Profile not found',
        statusCode: 404,
        code: 'PROFILE_NOT_FOUND',
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('This profile could not be found.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Retry refetches the profile', (tester) async {
    var calls = 0;
    when(() => mockApiService.getPublicProfile('testuser')).thenAnswer((_) {
      calls++;
      if (calls == 1) {
        throw const ApiException(message: 'Server error', statusCode: 500);
      }
      return Future.value(_publicProfile());
    });

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Test User'), findsOneWidget);
  });
}
