import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flux/features/friends/presentation/search_users_screen.dart';
import 'package:flux/features/friends/presentation/friends_list_screen.dart';
import 'package:flux/features/friends/presentation/incoming_requests_screen.dart';
import 'package:flux/features/friends/services/friend_api_service.dart';
import 'package:flux/features/friends/providers/friend_providers.dart';

class MockFriendApiService extends Mock implements FriendApiService {}

Widget createTestApp({required Widget child}) {
  return ProviderScope(child: MaterialApp(home: child));
}

void main() {
  late MockFriendApiService mockApi;

  setUp(() {
    mockApi = MockFriendApiService();
  });

  // ─── SEARCH USERS (embedded in tab) ───
  group('SearchUsersScreen', () {
    testWidgets('1. renders search input field', (tester) async {
      await tester.pumpWidget(createTestApp(
        child: const SearchUsersScreen(embeddedInTab: true),
      ));

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Type a username to search'), findsOneWidget);
    });

    testWidgets('2. shows empty state when no query', (tester) async {
      await tester.pumpWidget(createTestApp(
        child: const SearchUsersScreen(embeddedInTab: true),
      ));

      expect(find.text('Type a username to search'), findsOneWidget);
    });

    testWidgets('3. shows loading indicator when searching', (tester) async {
      // Create a provider that never completes (stuck loading)
      final delayedProvider = FutureProvider.autoDispose.family<List<SearchUserResult>, String>(
        (ref, query) => Completer<List<SearchUserResult>>().future,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            searchResultsProvider.overrideWithProvider(delayedProvider.call),
          ],
          child: const MaterialApp(
            home: SearchUsersScreen(embeddedInTab: true),
          ),
        ),
      );

      // Type a query to trigger search
      await tester.enterText(find.byType(TextField), 'test');
      // Advance past the 350ms debounce so the query actually fires
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('4. renders result list with avatar and name', (tester) async {
      final results = [
        const SearchUserResult(
          id: '1', username: 'john', displayName: 'John Doe',
        ),
        const SearchUserResult(
          id: '2', username: 'jane', displayName: 'Jane Doe',
        ),
      ];

      when(() => mockApi.searchUsers('john')).thenAnswer((_) async => results);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(
            home: SearchUsersScreen(embeddedInTab: true),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'john');
      // Advance past the 350ms debounce so the query actually fires
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('@john'), findsOneWidget);
      expect(find.text('Jane Doe'), findsOneWidget);
    });

    testWidgets('5. shows Add friend button on results', (tester) async {
      when(() => mockApi.searchUsers('john')).thenAnswer(
        (_) async => [const SearchUserResult(id: '1', username: 'john', displayName: 'John')],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(
            home: SearchUsersScreen(embeddedInTab: true),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'john');
      // Advance past the 350ms debounce so the query actually fires
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('Add friend'), findsOneWidget);
    });
  });

  // ─── FRIENDS LIST ───
  group('FriendsListScreen', () {
    testWidgets('6. shows empty state when no friends', (tester) async {
      when(() => mockApi.getFriends()).thenAnswer((_) async => []);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(home: FriendsListScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No friends yet'), findsOneWidget);
      expect(find.text('Search for people to add!'), findsOneWidget);
    });

    testWidgets('7. renders friends list with avatars', (tester) async {
      when(() => mockApi.getFriends()).thenAnswer(
        (_) async => [
          FriendResult(id: 'f1', friendId: 'u1', username: 'alice', displayName: 'Alice', since: DateTime.now()),
          FriendResult(id: 'f2', friendId: 'u2', username: 'bob', displayName: 'Bob', since: DateTime.now()),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(home: FriendsListScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
    });

    testWidgets('8. shows search and add icons in app bar', (tester) async {
      when(() => mockApi.getFriends()).thenAnswer((_) async => []);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(home: FriendsListScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.person_add), findsOneWidget);
    });
  });

  // ─── INCOMING REQUESTS ───
  group('IncomingRequestsScreen', () {
    testWidgets('9. shows empty state when no requests', (tester) async {
      when(() => mockApi.getPendingRequests()).thenAnswer((_) async => []);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(home: IncomingRequestsScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No pending requests'), findsOneWidget);
    });

    testWidgets('10. renders accept and decline buttons', (tester) async {
      when(() => mockApi.getPendingRequests()).thenAnswer(
        (_) async => [
          PendingRequest(
            id: 'r1',
            senderId: 'u1',
            senderUsername: 'charlie',
            senderDisplayName: 'Charlie',
            createdAt: DateTime.now(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendApiServiceProvider.overrideWithValue(mockApi),
          ],
          child: const MaterialApp(home: IncomingRequestsScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Charlie'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
    });
  });
}
