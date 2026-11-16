import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/app/flux_bottom_nav_bar.dart';
import 'package:flux/app/flux_nav_style.dart';
import 'package:flux/app/flux_top_bar.dart';
import 'package:flux/app/main_shell.dart';
import 'package:flux/core/network/api_client.dart';
import 'package:flux/core/network/connectivity_provider.dart';
import 'package:flux/core/ws/ws_provider.dart';
import 'package:flux/features/auth/providers/auth_provider.dart';
import 'package:flux/features/auth/providers/auth_state.dart';
import 'package:flux/features/chat/providers/chat_providers.dart';
import 'package:flux/features/home/tabs/ax_tab.dart';
import 'package:flux/features/home/tabs/home_tab.dart';
import 'package:flux/features/home/tabs/message_tab.dart';
import 'package:flux/features/home/tabs/profile_tab.dart';
import 'package:flux/features/home/tabs/search_tab.dart';

/// Authenticated session for the shell tests — no storage, no platform
/// channels: the real AuthNotifier is replaced wholesale.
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

/// Deterministic HTTP stub covering every GET the shell fires on build:
/// notifications (success wrapper + notifications list), conversations
/// (success wrapper + list), friend requests (direct list). Everything
/// resolves empty so each tab shows its empty state.
class _ScriptedAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('/api/notifications')) {
      return _json({
        'success': true,
        'data': {'notifications': <dynamic>[]},
      });
    }
    return _json({'success': true, 'data': <dynamic>[]});
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}

Dio _stubbedDio() {
  return Dio(BaseOptions(baseUrl: 'http://localhost:5000'))
    ..httpClientAdapter = _ScriptedAdapter();
}

Future<void> _pumpShell(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith(_FakeAuthNotifier.new),
        dioProvider.overrideWithValue(_stubbedDio()),
        wsEventsProvider.overrideWithValue(const Stream.empty()),
        connectivityProvider.overrideWith(
          (ref) => Stream.value(ConnectivityStatus.online),
        ),
        initialConnectivityProvider.overrideWith(
          (ref) => ConnectivityStatus.online,
        ),
      ],
      child: const MaterialApp(home: MainShell()),
    ),
  );
  await tester.pumpAndSettle();
  // Drain dio's timer-dispatched request pipeline: every request stage
  // (and any provider rebuild riverpod schedules between frames) runs on a
  // zero-duration timer, and pumpAndSettle only pumps while a frame is
  // pending — a settle pass alone can leave the last request's dispatch
  // timer unfired in the fake async zone. Elapsing real time once fires
  // every due timer, then settle the resulting frames.
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

IndexedStack _shellStack(WidgetTester tester) =>
    tester.widget<IndexedStack>(find.byType(IndexedStack));

/// Taps the Nth bar cell (InkWell order == destination order).
Future<void> _tapDestination(WidgetTester tester, int index) async {
  final cells = find.descendant(
    of: find.byType(FluxBottomNavBar),
    matching: find.byType(InkWell),
  );
  await tester.tap(cells.at(index));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('authenticated shell lands on Home (Coming Soon) by default',
      (tester) async {
    await _pumpShell(tester);

    final stack = _shellStack(tester);
    expect(stack.index, 0);
    expect(stack.children, hasLength(5));
    expect(stack.children[0], isA<HomeTab>());

    // Coming Soon body.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Something new is coming to Flux.'), findsOneWidget);
    expect(find.text('COMING SOON'), findsOneWidget);

    // Home is the selected bar item (filled pair icon shown).
    expect(find.byIcon(Icons.home), findsOneWidget);
  });

  testWidgets('tab order is Home, Ax, Messages, Search, Profile; AI Magic gone',
      (tester) async {
    await _pumpShell(tester);

    final stack = _shellStack(tester);
    expect(stack.children[0], isA<HomeTab>());
    expect(stack.children[1], isA<AxTab>());
    expect(stack.children[2], isA<MessageTab>());
    expect(stack.children[3], isA<SearchTab>());
    expect(stack.children[4], isA<ProfileTab>());
    expect(find.byIcon(Icons.auto_awesome), findsNothing);
  });

  testWidgets('selecting Robot opens the Ax screen', (tester) async {
    await _pumpShell(tester);
    await _tapDestination(tester, 1);

    final stack = _shellStack(tester);
    expect(stack.index, 1);
    expect(stack.children[1], isA<AxTab>());
    expect(find.byIcon(Icons.smart_toy), findsOneWidget); // selected in bar
  });

  testWidgets('selecting Message opens the conversations screen through the real provider',
      (tester) async {
    await _pumpShell(tester);
    await _tapDestination(tester, 2);

    final stack = _shellStack(tester);
    expect(stack.index, 2);
    expect(stack.children[2], isA<MessageTab>());

    // The existing chat pipeline ran against the (stubbed) API: empty list.
    final container =
        ProviderScope.containerOf(tester.element(find.byType(MainShell)));
    expect(container.read(conversationsProvider).value, isEmpty);

    // Centre button selected: accent fill.
    final circle = tester.widget<Container>(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect((circle.decoration! as BoxDecoration).color, FluxColors.accent);
  });

  testWidgets('Search and Profile still open their correct screens', (tester) async {
    await _pumpShell(tester);

    await _tapDestination(tester, 3);
    var stack = _shellStack(tester);
    expect(stack.index, 3);
    expect(stack.children[3], isA<SearchTab>());
    expect(find.byType(TextField), findsWidgets); // search input present

    await _tapDestination(tester, 4);
    stack = _shellStack(tester);
    expect(stack.index, 4);
    expect(stack.children[4], isA<ProfileTab>());
    // The complete profile page renders directly (no intermediate
    // options screen): its own header shows the username, the global
    // wordmark bar is replaced, and the Edit Profile action is present.
    expect(find.text('tester'), findsOneWidget); // cached authenticated user
    expect(find.byType(FluxTopBar), findsNothing);
    expect(find.text('Edit Profile'), findsOneWidget);
  });

  testWidgets('flat Instagram-style header and floating dock wrap correctly',
      (tester) async {
    await _pumpShell(tester);

    // Top bar present with wordmark and heart action, Instagram-flat layout
    // (wordmark left, action right).
    expect(find.byType(FluxTopBar), findsOneWidget);
    expect(find.text('flux'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(tester.getTopLeft(find.text('flux')).dx, closeTo(16, 4));

    // Header sits below a top-only safe area.
    final topSafe = tester.widget<SafeArea>(
      find.ancestor(of: find.byType(FluxTopBar), matching: find.byType(SafeArea)),
    );
    expect(topSafe.top, isTrue);
    expect(topSafe.bottom, isFalse);

    // Dock floats inside a bottom-only safe area, with screen margins.
    final dockSafe = tester.widget<SafeArea>(
      find.ancestor(of: find.byType(FluxBottomNavBar), matching: find.byType(SafeArea)),
    );
    expect(dockSafe.top, isFalse);
    expect(
      tester
          .widgetList<Padding>(
            find.ancestor(of: find.byType(FluxBottomNavBar), matching: find.byType(Padding)),
          )
          .map((p) => p.padding),
      contains(const EdgeInsets.fromLTRB(
        FluxNavStyle.barMargin,
        4,
        FluxNavStyle.barMargin,
        FluxNavStyle.dockBottomMargin,
      )),
    );
  });

  testWidgets('no overflow on a narrow screen; all five destinations visible',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2.0; // 360 x 740 logical
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpShell(tester);

    // Five destinations render inside the 360-wide surface; widget tests fail
    // automatically on layout overflow exceptions, so reaching here means the
    // top bar, content tabs and dock all fit.
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.smart_toy_outlined), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
    expect(tester.getTopLeft(find.text('flux')).dx, closeTo(16, 4)); // left wordmark
    expect(tester.getBottomRight(find.byType(FluxBottomNavBar)).dx, lessThanOrEqualTo(360));
  });
}
