import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/core/ws/ws_provider.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// A channel whose readiness never completes: the production connect() stays
/// suspended at the readiness timeout. No socket, no network.
class _HangingChannel extends Fake implements WebSocketChannel {
  final Completer<void> _ready = Completer<void>();

  @override
  Future get ready => _ready.future;

  @override
  WebSocketSink get sink => _NoopSink();
}

class _NoopSink extends Fake implements WebSocketSink {
  @override
  Future close([int? closeCode, String? closeReason]) async {}
}

/// Routes channel creation to a pre-built channel so the production
/// connect()/dispose() lifecycle runs end to end over a fake transport.
class _StubWsNotifier extends WsNotifier {
  _StubWsNotifier(this.channel);

  final WebSocketChannel channel;

  @override
  WebSocketChannel createChannel(Uri uri) => channel;
}

void main() {
  testWidgets(
      'disposing during a pending connect cancels the readiness timeout '
      'and writes no further state',
      (tester) async {
    final backing = <String, String?>{
      'auth_access_token': 'stub-access-token',
    };
    final storage = MockFlutterSecureStorage();
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((i) async => backing[i.namedArguments[#key] as String]);
    when(() => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        )).thenAnswer((_) async {});
    when(() => storage.delete(key: any(named: 'key')))
        .thenAnswer((_) async {});

    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        wsProvider.overrideWith(() => _StubWsNotifier(_HangingChannel())),
      ],
    );

    final states = <WsStatus>[];
    container.listen(
      wsProvider,
      (_, next) => states.add(next.status),
      fireImmediately: true,
    );

    // Start a real connect(); it must suspend at the readiness await.
    final pending = container.read(wsProvider.notifier).connect();
    // Drain the async chain (token read → channel create → ready await).
    for (var i = 0; i < 10; i++) {
      await tester.pump();
    }

    expect(states, [WsStatus.disconnected, WsStatus.connecting],
        reason: 'connect() should be suspended at the readiness timeout');

    // Dispose the notifier while the connection attempt is still pending.
    container.dispose();

    // Nothing may change state after disposal — no 'connected', no
    // reconnect-scheduled writes, no deferred timeout effects.
    expect(states, [WsStatus.disconnected, WsStatus.connecting]);

    // Still inside the 10s timeout window: no state change may occur even
    // though time advances.
    await tester.pump(const Duration(seconds: 5));
    expect(states, [WsStatus.disconnected, WsStatus.connecting]);

    // Test ends here with leak detection active: the pending-timer invariant
    // fails the test if the readiness-timeout Timer survived disposal.
    // The suspended `pending` future is intentionally not awaited — with the
    // timeout cancelled it never completes, which is the safe terminal state.
    expect(pending, isA<Future<void>>());
  });
}
