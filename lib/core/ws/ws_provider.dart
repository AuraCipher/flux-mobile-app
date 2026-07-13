import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../core/storage/auth_storage.dart';

// ─── WS Event ───────────────────────────────────────────────────────────────

class WsEvent {
  final String type;
  final Map<String, dynamic> payload;

  const WsEvent({required this.type, required this.payload});

  factory WsEvent.fromJson(Map<String, dynamic> json) {
    return WsEvent(
      type: json['type'] as String? ?? '',
      payload: (json['payload'] as Map<String, dynamic>?) ?? {},
    );
  }
}

// ─── WS State ───────────────────────────────────────────────────────────────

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
  int _reconnectAttempts = 0;
  bool _disposed = false;

  // Broadcast stream that other providers can listen to
  final _eventController = StreamController<WsEvent>.broadcast();
  Stream<WsEvent> get events => _eventController.stream;

  static const _wsUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'ws://10.0.2.2:3000',
  );

  @override
  WsState build() {
    ref.onDispose(() {
      _disposed = true;
      _disconnect();
      _eventController.close();
    });
    return const WsState();
  }

  Future<void> connect() async {
    if (_disposed) return;
    if (state.status == WsStatus.connected || state.status == WsStatus.connecting) return;

    state = const WsState(status: WsStatus.connecting);

    try {
      final storage = ref.read(authStorageProvider);
      final token = await storage.accessToken;

      if (token == null) {
        state = const WsState(status: WsStatus.disconnected, error: 'No auth token');
        return;
      }

      final uri = Uri.parse('$_wsUrl?token=$token');
      _channel = WebSocketChannel.connect(uri);

      // Wait for connection (timeout after 10s)
      await _channel!.ready.timeout(const Duration(seconds: 10));

      state = const WsState(status: WsStatus.connected);
      _reconnectAttempts = 0;

      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );

      debugPrint('[WS] Connected');
    } catch (e) {
      debugPrint('[WS] Connection failed: $e');
      state = WsState(status: WsStatus.disconnected, error: e.toString());
      _scheduleReconnect();
    }
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectAttempts = 0;
    _disconnect();
  }

  void send(Map<String, dynamic> data) {
    if (state.status == WsStatus.connected && _channel != null) {
      _channel!.sink.add(jsonEncode(data));
    }
  }

  void _onMessage(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      final event = WsEvent.fromJson(data);
      if (event.type == 'PONG' || event.type == 'CONNECTED') return;
      _eventController.add(event);
    } catch (e) {
      debugPrint('[WS] Parse error: $e');
    }
  }

  void _onError(dynamic error) {
    debugPrint('[WS] Error: $error');
    state = WsState(status: WsStatus.disconnected, error: error.toString());
    _scheduleReconnect();
  }

  void _onDone() {
    debugPrint('[WS] Disconnected');
    if (!_disposed) {
      state = const WsState(status: WsStatus.disconnected);
      _scheduleReconnect();
    }
  }

  void _disconnect() {
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    _subscription = null;
    if (!_disposed) state = const WsState(status: WsStatus.disconnected);
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    // Exponential backoff: 2s, 4s, 8s, max 30s
    final delay = Duration(seconds: (_reconnectAttempts < 5)
        ? (2 << _reconnectAttempts).clamp(2, 30)
        : 30);
    _reconnectAttempts++;
    debugPrint('[WS] Reconnecting in ${delay.inSeconds}s (attempt $_reconnectAttempts)');
    _reconnectTimer = Timer(delay, connect);
  }
}

final wsProvider = NotifierProvider<WsNotifier, WsState>(WsNotifier.new);

// Convenience provider to access the event stream
final wsEventsProvider = Provider<Stream<WsEvent>>((ref) {
  return ref.watch(wsProvider.notifier).events;
});
