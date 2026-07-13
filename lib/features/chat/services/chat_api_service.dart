import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

// ─── Models ──────────────────────────────────────────────────────────────────

class ConversationPreview {
  final String id;
  final String type; // 'dm' | 'group'
  final String? groupId;
  final String? groupName;
  final String? groupAvatar;
  final String? dmUserId;
  final String? dmUsername;
  final String? dmDisplayName;
  final String? dmAvatarUrl;
  final String? lastMessageContent;
  final bool? lastMessageDeleted;
  final DateTime? lastMessageAt;
  final String? lastMessageSender;
  final int unreadCount;

  const ConversationPreview({
    required this.id,
    required this.type,
    this.groupId,
    this.groupName,
    this.groupAvatar,
    this.dmUserId,
    this.dmUsername,
    this.dmDisplayName,
    this.dmAvatarUrl,
    this.lastMessageContent,
    this.lastMessageDeleted,
    this.lastMessageAt,
    this.lastMessageSender,
    required this.unreadCount,
  });

  factory ConversationPreview.fromJson(Map<String, dynamic> j) {
    return ConversationPreview(
      id: j['conversation_id'] as String,
      type: j['type'] as String? ?? 'dm',
      groupId: j['group_id'] as String?,
      groupName: j['group_name'] as String?,
      groupAvatar: j['group_avatar'] as String?,
      dmUserId: j['dm_user_id'] as String?,
      dmUsername: j['dm_username'] as String?,
      dmDisplayName: j['dm_display_name'] as String?,
      dmAvatarUrl: j['dm_avatar_url'] as String?,
      lastMessageContent: j['last_message_content'] as String?,
      lastMessageDeleted: j['last_message_deleted'] as bool?,
      lastMessageAt: j['last_message_at'] != null
          ? DateTime.tryParse(j['last_message_at'] as String)
          : null,
      lastMessageSender: j['last_message_sender'] as String?,
      unreadCount: (j['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  String get displayName {
    if (type == 'group') return groupName ?? 'Group';
    return dmDisplayName ?? dmUsername ?? 'Unknown';
  }

  String? get avatarUrl => type == 'group' ? groupAvatar : dmAvatarUrl;

  String get lastMessagePreview {
    if (lastMessageContent == null) return 'No messages yet';
    if (lastMessageDeleted == true) return '🗑 Message deleted';
    if (type == 'group' && lastMessageSender != null) {
      return '$lastMessageSender: $lastMessageContent';
    }
    return lastMessageContent!;
  }
}

class Message {
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final String type; // 'text' | 'image' | 'system'
  final bool isDeleted;
  final DateTime createdAt;
  final String? senderUsername;
  final String? senderDisplayName;
  final String? senderAvatarUrl;
  final List<String> readBy;

  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.isDeleted,
    required this.createdAt,
    this.senderUsername,
    this.senderDisplayName,
    this.senderAvatarUrl,
    required this.readBy,
  });

  factory Message.fromJson(Map<String, dynamic> j) {
    return Message(
      id: j['id'] as String,
      conversationId: j['conversation_id'] as String,
      senderId: j['sender_id'] as String,
      content: j['content'] as String? ?? '',
      type: j['type'] as String? ?? 'text',
      isDeleted: j['is_deleted'] as bool? ?? false,
      createdAt: DateTime.tryParse(j['created_at'] as String? ?? '') ?? DateTime.now(),
      senderUsername: j['sender_username'] as String?,
      senderDisplayName: j['sender_display_name'] as String?,
      senderAvatarUrl: j['sender_avatar_url'] as String?,
      readBy: (j['read_by'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  Message copyWith({bool? isDeleted, String? content}) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      content: content ?? this.content,
      type: type,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
      senderUsername: senderUsername,
      senderDisplayName: senderDisplayName,
      senderAvatarUrl: senderAvatarUrl,
      readBy: readBy,
    );
  }
}

// ─── Service ─────────────────────────────────────────────────────────────────

class ChatApiService {
  final Dio _dio;

  ChatApiService(this._dio);

  Future<String> getOrCreateDm(String friendId) async {
    final res = await _dio.post('/api/conversations/dm', data: {'friendId': friendId});
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      return (body['data'] as Map<String, dynamic>)['conversationId'] as String;
    }
    throw ApiException(message: body['error'] as String? ?? 'Failed', statusCode: res.statusCode ?? 500);
  }

  Future<List<ConversationPreview>> getConversations() async {
    final res = await _dio.get('/api/conversations');
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      final list = body['data'] as List<dynamic>;
      return list.map((e) => ConversationPreview.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw ApiException(message: 'Failed to load conversations', statusCode: res.statusCode ?? 500);
  }

  Future<Map<String, dynamic>> getConversation(String conversationId) async {
    final res = await _dio.get('/api/conversations/$conversationId');
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) return body['data'] as Map<String, dynamic>;
    throw ApiException(message: 'Failed to load conversation', statusCode: res.statusCode ?? 500);
  }

  Future<({List<Message> messages, String? nextCursor, bool hasMore})> getMessages(
    String conversationId, {
    String? cursor,
    int limit = 50,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (cursor != null) params['cursor'] = cursor;

    final res = await _dio.get(
      '/api/conversations/$conversationId/messages',
      queryParameters: params,
    );
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>;
      final msgs = (data['messages'] as List<dynamic>)
          .map((e) => Message.fromJson(e as Map<String, dynamic>))
          .toList();
      return (
        messages: msgs,
        nextCursor: data['nextCursor'] as String?,
        hasMore: data['hasMore'] as bool? ?? false,
      );
    }
    throw ApiException(message: 'Failed to load messages', statusCode: res.statusCode ?? 500);
  }

  Future<Message> sendMessage(String conversationId, String content, {String type = 'text'}) async {
    final res = await _dio.post(
      '/api/conversations/$conversationId/messages',
      data: {'content': content, 'type': type},
    );
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      return Message.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ApiException(message: body['error'] as String? ?? 'Failed to send', statusCode: res.statusCode ?? 500);
  }

  Future<void> deleteMessage(String messageId) async {
    final res = await _dio.delete('/api/messages/$messageId');
    final body = res.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(message: body['error'] as String? ?? 'Failed to delete', statusCode: res.statusCode ?? 500);
    }
  }

  Future<void> markConversationRead(String conversationId) async {
    try {
      await _dio.patch('/api/conversations/$conversationId/read');
    } catch (_) {}
  }
}

final chatApiServiceProvider = Provider<ChatApiService>((ref) {
  return ChatApiService(ref.watch(dioProvider));
});
