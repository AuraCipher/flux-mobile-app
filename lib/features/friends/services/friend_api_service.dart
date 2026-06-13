import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

/// A search result user from GET /api/users/search
class SearchUserResult {
  final String id;
  final String username;
  final String? displayName;
  final String? avatarUrl;

  const SearchUserResult({
    required this.id,
    required this.username,
    this.displayName,
    this.avatarUrl,
  });

  factory SearchUserResult.fromJson(Map<String, dynamic> json) {
    return SearchUserResult(
      id: json['id'] as String,
      username: json['username'] as String,
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

/// A pending friend request from GET /api/friends/requests/pending
class PendingRequest {
  final String id;
  final String senderId;
  final String senderUsername;
  final String? senderDisplayName;
  final String? senderAvatarUrl;
  final DateTime createdAt;

  const PendingRequest({
    required this.id,
    required this.senderId,
    required this.senderUsername,
    this.senderDisplayName,
    this.senderAvatarUrl,
    required this.createdAt,
  });

  factory PendingRequest.fromJson(Map<String, dynamic> json) {
    return PendingRequest(
      id: json['id'] as String,
      senderId: json['senderId'] as String,
      senderUsername: json['senderUsername'] as String,
      senderDisplayName: json['senderDisplayName'] as String?,
      senderAvatarUrl: json['senderAvatarUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

/// A confirmed friend from GET /api/friends
class FriendResult {
  final String id;
  final String? friendId;
  final String? username;
  final String? displayName;
  final String? avatarUrl;
  final DateTime since;

  const FriendResult({
    required this.id,
    this.friendId,
    this.username,
    this.displayName,
    this.avatarUrl,
    required this.since,
  });

  factory FriendResult.fromJson(Map<String, dynamic> json) {
    final friend = json['friend'] as Map<String, dynamic>?;
    return FriendResult(
      id: json['id'] as String,
      friendId: friend?['id'] as String?,
      username: friend?['username'] as String?,
      displayName: friend?['displayName'] as String?,
      avatarUrl: friend?['avatarUrl'] as String?,
      since: DateTime.parse(json['since'] as String),
    );
  }
}

class FriendApiService {
  final Dio _dio;

  FriendApiService(this._dio);

  /// Search users by username prefix
  Future<List<SearchUserResult>> searchUsers(String query) async {
    try {
      final response = await _dio.get(
        '/api/users/search',
        queryParameters: {'q': query},
      );
      final data = response.data['data'] as List<dynamic>;
      return data
          .map((e) => SearchUserResult.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Search failed');
    }
  }

  /// Send a friend request to a user
  Future<void> sendRequest(String receiverId) async {
    try {
      await _dio.post('/api/friends/requests/send', data: {
        'receiverId': receiverId,
      });
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to send request');
    }
  }

  /// List incoming pending friend requests
  Future<List<PendingRequest>> getPendingRequests() async {
    try {
      final response = await _dio.get('/api/friends/requests/pending');
      final data = response.data['data'] as List<dynamic>;
      return data
          .map((e) => PendingRequest.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to load requests');
    }
  }

  /// Accept an incoming friend request
  Future<void> acceptRequest(String requestId) async {
    try {
      await _dio.post('/api/friends/requests/$requestId/accept');
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to accept request');
    }
  }

  /// Decline an incoming friend request
  Future<void> declineRequest(String requestId) async {
    try {
      await _dio.post('/api/friends/requests/$requestId/decline');
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to decline request');
    }
  }

  /// Cancel a sent friend request
  Future<void> cancelRequest(String requestId) async {
    try {
      await _dio.post('/api/friends/requests/$requestId/cancel');
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to cancel request');
    }
  }

  /// List confirmed friends
  Future<List<FriendResult>> getFriends() async {
    try {
      final response = await _dio.get('/api/friends');
      final data = response.data['data'] as List<dynamic>;
      return data
          .map((e) => FriendResult.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to load friends');
    }
  }

  /// Unfriend a user
  Future<void> unfriend(String friendId) async {
    try {
      await _dio.delete('/api/friends/$friendId');
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to unfriend');
    }
  }

  /// Block a user
  Future<void> blockUser(String userId) async {
    try {
      await _dio.post('/api/friends/block', data: {'userId': userId});
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to block user');
    }
  }

  /// Unblock a user
  Future<void> unblockUser(String userId) async {
    try {
      await _dio.post('/api/friends/unblock', data: {'userId': userId});
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to unblock user');
    }
  }
}

final friendApiServiceProvider = Provider<FriendApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return FriendApiService(dio);
});
