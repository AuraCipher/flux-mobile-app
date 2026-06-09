/// Ensures only one token refresh operation runs at a time.
/// Concurrent callers wait for the active refresh and then retry.
class RefreshLock {
  Future<void>? _currentRefresh;

  /// Executes [fn] exclusively. If another refresh is in progress,
  /// waits for it to complete before allowing [fn] to run.
  Future<T> synchronized<T>(Future<T> Function() fn) async {
    while (_currentRefresh != null) {
      await _currentRefresh;
    }

    final future = fn();
    _currentRefresh = future;
    try {
      return await future;
    } finally {
      _currentRefresh = null;
    }
  }

  /// Whether a refresh is currently in progress.
  bool get isLocked => _currentRefresh != null;
}
