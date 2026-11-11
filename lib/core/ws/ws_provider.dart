import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../core/storage/auth_storage.dart';
import '../../features/auth/providers/auth_repository.dart';

// ─── WS Event ────────────────────────────────────────────────────────────────

class WsEvent {
  final String type;
  final Map<String, dynamic> payload;

  const WsEvent({required this.type, required this.payload});

  factory WsEvent.fromJson(Map<String, dynamic> json) {
    return WsEvent(
      type: json['type'] as String? ?? '',
      payload: (json['payload'] as Map<String, dynamic>?) ?? json,
    );
  }
}

// ─── WS State ────────────────────────────────────────────────────────────────

enum WsStatus { disconnected, connecting, connected }

class WsState {
  final WsStatus status;
  final String? error;

  const WsState({this.status = WsStatus.disconnected, this.error});
}

// ─── WS Provider ─────────────────────────────────────────────────────────────

class WsNotifier extends Notifier<WsState> {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  Timer? _connectTimeout;
  int _reconnectAttempts = 0;
  bool _disposed = false;
  bool _intentionalDisconnect = false;

  // Whether we should re-auth vs just reconnect on next attempt
  bool _needsReauth = false;

  // Broadcast stream other providers can listen to
  final _eventController = StreamController<WsEvent>.broadcast();
  Stream<WsEvent> get events => _eventController.stream;

  /// WebSocket endpoint. The backend serves HTTP and WebSocket on the SAME
  /// port (index.ts mounts the WS server on the shared http server), so the
  /// URL derives from API_BASE_URL by default — one --dart-define drives
  /// both: http://…:5000 → ws://…:5000, https://… → wss://….
  /// WS_URL overrides for non-standard deployments.
  static String get _wsUrl {
    const explicit = String.fromEnvironment('WS_URL');
    if (explicit.isNotEmpty) return explicit;
    const api = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://192.168.0.107:5000',
    );
    return api.replaceFirst(RegExp('^http'), 'ws');
  }

  @override
  WsState build() {
    ref.onDispose(() {
      _disposed = true;
      _intentionalDisconnect = true;
      _closeChannel();
      _pingTimer?.cancel();
      _reconnectTimer?.cancel();
      _connectTimeout?.cancel();
      _eventController.close();
    });
    return const WsState();
  }

  Future<void> connect() async {
    if (_disposed) return;
    if (state.status == WsStatus.connected || state.status == WsStatus.connecting) return;

    state = const WsState(status: WsStatus.connecting);
    _intentionalDisconnect = false;

    try {
      final storage = ref.read(authStorageProvider);
      String? token = await storage.accessToken;

      // If we need to re-auth (e.g. previous WS got 4401), refresh first
      if (_needsReauth || token == null) {
        token = await _refreshToken();
        _needsReauth = false;
      }

      if (token == null) {
        state = const WsState(status: WsStatus.disconnected, error: 'No auth token');
        return;
      }

      final uri = Uri.parse('$_wsUrl?token=$token');
      _channel = createChannel(uri);

      await _readyWithTimeout(_channel!);
      if (_disposed) return;

      state = const WsState(status: WsStatus.connected);
      _reconnectAttempts = 0;

      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );

      _startPing();
      debugPrint('[WS] Connected');
    } catch (e) {
      if (_disposed) return;
      debugPrint('[WS] Connection failed: $e');
      state = WsState(status: WsStatus.disconnected, error: e.toString());
      if (!_intentionalDisconnect) _scheduleReconnect();
    }
  }

  /// Awaits channel readiness with a 10s timeout. The timeout [Timer] is
  /// owned by the notifier (unlike `Future.timeout`) so it is cancelled
  /// when the provider is disposed mid-connect.
  Future<void> _readyWithTimeout(WebSocketChannel channel) async {
    final ready = Completer<void>();
    _connectTimeout = Timer(const Duration(seconds: 10), () {
      if (!ready.isCompleted) {
        ready.completeError(
          TimeoutException('WebSocket connection timed out', const Duration(seconds: 10)),
        );
      }
    });
    unawaited(channel.ready.then((_) {
      if (!ready.isCompleted) ready.complete();
    }).catchError((Object e) {
      if (!ready.isCompleted) ready.completeError(e);
    }));
    try {
      await ready.future;
    } finally {
      _connectTimeout?.cancel();
      _connectTimeout = null;
    }
  }

  void disconnect() {
    _intentionalDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectAttempts = 0;
    _pingTimer?.cancel();
    _closeChannel();
  }

  void send(Map<String, dynamic> data) {
    if (state.status == WsStatus.connected && _channel != null) {
      _channel!.sink.add(jsonEncode(data));
    }
  }

  /// Opens the channel for [uri]. Overridable in tests to inject fakes.
  WebSocketChannel createChannel(Uri uri) => WebSocketChannel.connect(uri);

  // ─── Internal ────────────────────────────────────────────────────────────

  void _onMessage(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = data['type'] as String? ?? '';

      // Server-side token-expired close signal
      if (type == 'AUTH_EXPIRED') {
        debugPrint('[WS] Token expired — will re-auth on reconnect');
        _needsReauth = true;
        _closeChannel();
        _scheduleReconnect();
        return;
      }

      if (type == 'PONG' || type == 'CONNECTED') return;

      final event = WsEvent.fromJson(data);
      _eventController.add(event);
    } catch (e) {
      debugPrint('[WS] Parse error: $e');
    }
  }

  void _onError(dynamic error) {
    debugPrint('[WS] Error: $error');
    state = WsState(status: WsStatus.disconnected, error: error.toString());
    _pingTimer?.cancel();
    if (!_intentionalDisconnect) _scheduleReconnect();
  }

  void _onDone() {
    debugPrint('[WS] Connection closed (closeCode: ${_channel?.closeCode})');
    _pingTimer?.cancel();
    if (_disposed || _intentionalDisconnect) return;

    final closeCode = _channel?.closeCode;

    // 4401 = custom code we emit on the server when JWT is expired/invalid
    if (closeCode == 4401) {
      debugPrint('[WS] 4401 — will refresh token before reconnecting');
      _needsReauth = true;
    }

    state = const WsState(status: WsStatus.disconnected);
    _scheduleReconnect();
  }

  void _closeChannel() {
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    _subscription = null;
    if (!_disposed) state = const WsState(status: WsStatus.disconnected);
  }

  void _scheduleReconnect() {
    if (_disposed || _intentionalDisconnect) return;
    _reconnectTimer?.cancel();
    // Exponential backoff: 2s → 4s → 8s → 16s → 30s max
    final secs = (_reconnectAttempts < 5)
        ? (2 << _reconnectAttempts).clamp(2, 30)
        : 30;
    _reconnectAttempts++;
    debugPrint('[WS] Reconnecting in ${secs}s (attempt $_reconnectAttempts, needsReauth: $_needsReauth)');
    _reconnectTimer = Timer(Duration(seconds: secs), connect);
  }

  /// Ping every 25s to keep connection alive through NAT/proxies
  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      send({'type': 'PING'});
    });
  }

  /// Attempt to refresh the JWT using the stored refresh token.
  /// Returns the new access token, or null if refresh failed.
  Future<String?> _refreshToken() async {
    try {
      debugPrint('[WS] Refreshing token for re-auth...');
      final repo = ref.read(authRepositoryProvider);
      // Single-flight shared refresh — rotated tokens are persisted by the
      // repository, once, even if the HTTP interceptor refreshes in parallel.
      final result = await repo.refresh();
      debugPrint('[WS] Token refreshed successfully');
      return result.accessToken;
    } catch (e) {
      debugPrint('[WS] Token refresh failed: $e');
      return null;
    }
  }
}

final wsProvider = NotifierProvider<WsNotifier, WsState>(WsNotifier.new);

// Convenience stream provider for WS events
final wsEventsProvider = Provider<Stream<WsEvent>>((ref) {
  return ref.watch(wsProvider.notifier).events;
});
