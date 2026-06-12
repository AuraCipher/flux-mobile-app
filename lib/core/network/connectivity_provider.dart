import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Network connectivity status for the app layer.
///
/// Streams changes as the device goes online/offline.
/// Used by the offline banner and the auth interceptor
/// to avoid logging the user out on network hiccups.
enum ConnectivityStatus { online, offline }

/// Stream of connectivity changes (subscribes to platform updates).
final connectivityProvider = StreamProvider<ConnectivityStatus>((ref) {
  final connectivity = Connectivity();

  // connectivity_plus returns List<ConnectivityResult> from onConnectivityChanged
  return connectivity.onConnectivityChanged.map((result) {
    final isOnline = result.any((r) => r != ConnectivityResult.none);
    return isOnline ? ConnectivityStatus.online : ConnectivityStatus.offline;
  });
});

/// One-shot initial connectivity check (fires before the stream emits).
final initialConnectivityProvider = FutureProvider<ConnectivityStatus>((ref) async {
  final connectivity = Connectivity();
  final result = await connectivity.checkConnectivity();
  final isOnline = result.any((r) => r != ConnectivityResult.none);
  return isOnline ? ConnectivityStatus.online : ConnectivityStatus.offline;
});
