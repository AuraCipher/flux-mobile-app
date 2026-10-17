import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flux/core/network/api_client.dart';
import 'package:flux/features/notifications/presentation/notifications_page.dart';

/// Scripted HTTP stub — deterministic fixtures, no network. Exercises the
/// real NotificationsNotifier (fetch / markRead / markAllRead / refresh).
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<String> calls = [];

  int callCount(String path) => calls.where((p) => p == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    calls.add(options.path);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body, int status) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

DateTime _minutesAgo(int m) => DateTime.now().subtract(Duration(minutes: m));
DateTime _hoursAgo(int h) => DateTime.now().subtract(Duration(hours: h));
DateTime _daysAgo(int d) => DateTime.now().subtract(Duration(days: d));

Map<String, dynamic> _notif({
  required String id,
  required String type,
  required String title,
  required String body,
  required bool isRead,
  required DateTime createdAt,
  String? referenceId,
}) {
  return {
    'id': id,
    'type': type,
    'title': title,
    'body': body,
    'is_read': isRead,
    'created_at': createdAt.toIso8601String(),
    if (referenceId != null) 'reference_id': referenceId,
  };
}

/// Fixtures cover every icon-bearing type plus read/unread variants.
/// CreatedAt values use wide margins so the page's truncating relative
/// formatter yields stable labels regardless of when the test runs.
final _fixture = [
  _notif(
    id: 'n1',
    type: 'friend_request',
    title: 'Friend request',
    body: 'John Doe sent you a friend request',
    isRead: false,
    createdAt: _minutesAgo(5),
  ),
  _notif(
    id: 'n2',
    type: 'message',
    title: 'New message',
    body: 'Alice: are you coming tonight?',
    isRead: false,
    createdAt: _minutesAgo(30),
    referenceId: 'c1',
  ),
  _notif(
    id: 'n3',
    type: 'group_invite',
    title: 'Group invite',
    body: 'You were invited to Weekend Plans',
    isRead: true,
    createdAt: _hoursAgo(2),
  ),
  _notif(
    id: 'n4',
    type: 'friend_accepted',
    title: 'Friend accepted',
    body: 'Bob accepted your friend request',
    isRead: true,
    createdAt: _hoursAgo(5),
  ),
  _notif(
    id: 'n5',
    type: 'group_kick',
    title: 'Removed from group',
    body: 'You were removed from Old Group',
    isRead: true,
    createdAt: _daysAgo(2),
  ),
];

/// Build the page over a scripted Dio. [failFirstGet] simulates a transient
/// API failure (covers error + retry); [empty] returns no notifications.
({Dio dio, _ScriptedAdapter adapter}) _buildEnv({
  bool failFirstGet = false,
  bool empty = false,
}) {
  var getCount = 0;
  final adapter = _ScriptedAdapter((options) async {
    if (options.path == '/api/notifications') {
      getCount++;
      if (failFirstGet && getCount == 1) {
        return _json({'error': 'Server error'}, 500);
      }
      if (empty) {
        return _json({'success': true, 'data': {'notifications': []}}, 200);
      }
      return _json({
        'success': true,
        'data': {'notifications': _fixture},
      }, 200);
    }
    if (options.path == '/api/notifications/read-all') {
      return _json({'success': true}, 200);
    }
    if (options.path.startsWith('/api/notifications/') &&
        options.path.endsWith('/read')) {
      return _json({'success': true}, 200);
    }
    return _json({'error': 'not found'}, 404);
  });
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.test',
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  dio.httpClientAdapter = adapter;
  return (dio: dio, adapter: adapter);
}

Widget _wrapWithRouter(Widget child) {
  return MaterialApp.router(
    routerConfig: GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
        GoRoute(
          path: '/notifications',
          name: 'notifications',
          builder: (_, __) => const NotificationsPage(),
        ),
        GoRoute(
          path: '/friend-requests',
          name: 'friendRequests',
          builder: (_, __) => const Scaffold(body: Text('Requests')),
        ),
        GoRoute(
          path: '/chat/:id',
          name: 'chat',
          builder: (_, __) => const Scaffold(body: Text('Chat')),
        ),
      ],
    ),
  );
}

Widget buildTestApp({bool failFirstGet = false, bool empty = false}) {
  final env = _buildEnv(failFirstGet: failFirstGet, empty: empty);
  return ProviderScope(
    overrides: [dioProvider.overrideWithValue(env.dio)],
    child: _wrapWithRouter(const NotificationsPage()),
  );
}

/// Pumps the app and pushes the notifications page, mirroring production
/// (the shell AppBar pushes it), so back-navigation has a stack to pop.
Future<void> pumpPage(
  WidgetTester tester, {
  bool failFirstGet = false,
  bool empty = false,
}) async {
  await tester.pumpWidget(buildTestApp(failFirstGet: failFirstGet, empty: empty));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.text('Home'))).pushNamed('notifications');
  await tester.pumpAndSettle();
}

/// Matches the page's relative-time format (e.g. '4m ago', '1h ago',
/// '1d ago'). Exact labels are avoided because the formatter truncates
/// elapsed time, so the rendered label depends on wall-clock position
/// within the current minute/hour/day.
final _timestampPattern = RegExp(
  r'^(just now|\d+m ago|\d+h ago|\d+d ago|[A-Z][a-z]{2} \d{1,2})$',
);

Finder _timestampFinder() => find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.data != null &&
          _timestampPattern.hasMatch(widget.data!),
    );

void main() {
  group('NotificationsPage', () {
    testWidgets('1. renders AppBar with title Notifications and back arrow',
        (tester) async {
      await pumpPage(tester);

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('2. renders Mark all read button in AppBar', (tester) async {
      await pumpPage(tester);

      expect(find.text('Mark all read'), findsOneWidget);
    });

    testWidgets('3. displays notification list with multiple items',
        (tester) async {
      await pumpPage(tester);

      expect(find.byType(ListView), findsOneWidget);
      // ListTile divider presence confirms multiple items
      expect(find.byType(Divider), findsAtLeast(1));
    });

    testWidgets('4. shows unread blue dot for unread notifications',
        (tester) async {
      await pumpPage(tester);

      final dots = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFF0095F6) &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dots, findsAtLeast(1));
    });

    testWidgets('5. renders person_add icon for friend_request notifications',
        (tester) async {
      await pumpPage(tester);

      expect(find.byIcon(Icons.person_add_outlined), findsOneWidget);
    });

    testWidgets('6. renders chat icon for message notifications',
        (tester) async {
      await pumpPage(tester);

      expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
    });

    testWidgets('7. renders title and body text for each notification',
        (tester) async {
      await pumpPage(tester);

      expect(find.text('John Doe sent you a friend request'), findsOneWidget);
      expect(find.text('Alice: are you coming tonight?'), findsOneWidget);
      expect(find.text('You were invited to Weekend Plans'), findsOneWidget);
      expect(find.text('Bob accepted your friend request'), findsOneWidget);
      expect(find.text('You were removed from Old Group'), findsOneWidget);
    });

    testWidgets('8. shows timestamp text for each notification',
        (tester) async {
      await pumpPage(tester);

      // One relative-time label per fixture item, in the page's format
      expect(_timestampFinder(), findsNWidgets(_fixture.length));
    });

    testWidgets('9. tapping back arrow pops the page without error',
        (tester) async {
      await pumpPage(tester);

      // Tap the back arrow — should pop the page cleanly
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Page is gone, previous route shown
      expect(find.byType(NotificationsPage), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('10. notification icons render with correct types',
        (tester) async {
      await pumpPage(tester);

      // One icon per fixture type, matching the page's icon mapping
      expect(find.byIcon(Icons.person_add_outlined), findsOneWidget); // friend_request
      expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget); // message
      expect(find.byIcon(Icons.group_add_outlined), findsOneWidget); // group_invite
      expect(find.byIcon(Icons.exit_to_app), findsOneWidget); // group_kick
    });

    testWidgets('11. mark all read clears unread dots and hides the button',
        (tester) async {
      final env = _buildEnv();
      await tester.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(env.dio)],
        child: _wrapWithRouter(const NotificationsPage()),
      ));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('Home'))).pushNamed('notifications');
      await tester.pumpAndSettle();

      expect(find.text('Mark all read'), findsOneWidget);

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();

      // Button only shows when unread items exist
      expect(find.text('Mark all read'), findsNothing);
      final dots = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFF0095F6) &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dots, findsNothing);
      expect(env.adapter.callCount('/api/notifications/read-all'), 1);
    });

    testWidgets('12. tapping a notification marks it read and navigates',
        (tester) async {
      final env = _buildEnv();
      await tester.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(env.dio)],
        child: _wrapWithRouter(const NotificationsPage()),
      ));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('Home'))).pushNamed('notifications');
      await tester.pumpAndSettle();

      // Message tile → markRead + open chat
      await tester.tap(find.text('Alice: are you coming tonight?'));
      await tester.pumpAndSettle();

      expect(find.text('Chat'), findsOneWidget);
      expect(
        env.adapter.callCount('/api/notifications/n2/read'),
        1,
      );
    });

    testWidgets('13. transient API failure shows retry and recovers',
        (tester) async {
      final env = _buildEnv(failFirstGet: true);
      await tester.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(env.dio)],
        child: _wrapWithRouter(const NotificationsPage()),
      ));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('Home'))).pushNamed('notifications');
      await tester.pumpAndSettle();

      // Error state with retry
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(env.adapter.callCount('/api/notifications'), 1);

      // Retry refetches and renders the list
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(env.adapter.callCount('/api/notifications'), 2);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);
    });

    testWidgets('14. empty state renders when no notifications exist',
        (tester) async {
      final env = _buildEnv(empty: true);
      await tester.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(env.dio)],
        child: _wrapWithRouter(const NotificationsPage()),
      ));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('Home'))).pushNamed('notifications');
      await tester.pumpAndSettle();

      expect(find.text('No notifications yet'), findsOneWidget);
      // No unread items → no Mark all read button
      expect(find.text('Mark all read'), findsNothing);
    });
  });
}
