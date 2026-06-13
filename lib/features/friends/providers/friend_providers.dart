import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/friend_api_service.dart';

/// Auto-dispose search results — clear when screen exits
final searchResultsProvider =
    FutureProvider.autoDispose.family<List<SearchUserResult>, String>(
  (ref, query) async {
    if (query.trim().isEmpty) return [];
    final service = ref.watch(friendApiServiceProvider);
    return service.searchUsers(query);
  },
);

/// Pending incoming friend requests — refreshed each time screen opens
final pendingRequestsProvider =
    FutureProvider.autoDispose<List<PendingRequest>>((ref) async {
  final service = ref.watch(friendApiServiceProvider);
  return service.getPendingRequests();
});

/// Confirmed friends list — refreshed on each screen open
final friendsListProvider =
    FutureProvider.autoDispose<List<FriendResult>>((ref) async {
  final service = ref.watch(friendApiServiceProvider);
  return service.getFriends();
});

/// Action state for sending/accepting/declining requests
final friendActionProvider =
    StateProvider.family<FriendActionState, String>(
  (ref, actionId) => const FriendActionState.idle(),
);

@immutable
sealed class FriendActionState {
  const FriendActionState();
  const factory FriendActionState.idle() = FriendActionIdle;
  const factory FriendActionState.loading() = FriendActionLoading;
  const factory FriendActionState.success() = FriendActionSuccess;
  const factory FriendActionState.error(String message) = FriendActionError;
}

class FriendActionIdle extends FriendActionState {
  const FriendActionIdle();
}

class FriendActionLoading extends FriendActionState {
  const FriendActionLoading();
}

class FriendActionSuccess extends FriendActionState {
  const FriendActionSuccess();
}

class FriendActionError extends FriendActionState {
  final String message;
  const FriendActionError(this.message);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendActionError &&
          runtimeType == other.runtimeType &&
          message == other.message;

  @override
  int get hashCode => message.hashCode;
}
