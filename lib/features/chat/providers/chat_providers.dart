import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/chat_api_service.dart';
import '../../../core/ws/ws_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/auth_state.dart';

// ─── Conversations Provider ───────────────────────────────────────────────────

class ConversationsNotifier extends AsyncNotifier<List<ConversationPreview>> {
  StreamSubscription<WsEvent>? _wsSub;

  @override
  Future<List<ConversationPreview>> build() async {
    final authState = ref.watch(authStateProvider).valueOrNull;
    if (authState is! AuthStateAuthenticated) return [];

    final convos = await ref.read(chatApiServiceProvider).getConversations();

    _wsSub?.cancel();
    _wsSub = ref.read(wsEventsProvider).listen(_handleWsEvent);
    ref.onDispose(() => _wsSub?.cancel());

    return convos;
  }

  void _handleWsEvent(WsEvent event) {
    switch (event.type) {
      case 'NEW_MESSAGE':
        final convId = event.payload['conversation_id'] as String?;
        final content = event.payload['content'] as String?;
        final senderUsername = event.payload['sender_username'] as String?;
        if (convId == null) return;

        state.whenData((list) {
          final updated = list.map((c) {
            if (c.id != convId) return c;
            return ConversationPreview(
              id: c.id, type: c.type, groupId: c.groupId, groupName: c.groupName,
              groupAvatar: c.groupAvatar, dmUserId: c.dmUserId, dmUsername: c.dmUsername,
              dmDisplayName: c.dmDisplayName, dmAvatarUrl: c.dmAvatarUrl,
              lastMessageContent: content, lastMessageDeleted: false,
              lastMessageAt: DateTime.now(), lastMessageSender: senderUsername,
              unreadCount: c.unreadCount + 1,
            );
          }).toList();
          updated.sort((a, b) {
            final aTime = a.lastMessageAt ?? DateTime(2000);
            final bTime = b.lastMessageAt ?? DateTime(2000);
            return bTime.compareTo(aTime);
          });
          state = AsyncData(updated);
        });
        break;

      case 'GROUP_INVITE':
        refresh();
        break;

      case 'GROUP_DELETED':
        final convId = event.payload['conversationId'] as String?;
        if (convId == null) return;
        state.whenData((list) => state = AsyncData(list.where((c) => c.id != convId).toList()));
        break;

      case 'MEMBER_KICKED':
        final convId = event.payload['conversationId'] as String?;
        if (convId == null) return;
        state.whenData((list) => state = AsyncData(list.where((c) => c.id != convId).toList()));
        break;
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(chatApiServiceProvider).getConversations());
  }

  void markRead(String conversationId) {
    state.whenData((list) {
      state = AsyncData(list.map((c) {
        if (c.id != conversationId) return c;
        return ConversationPreview(
          id: c.id, type: c.type, groupId: c.groupId, groupName: c.groupName,
          groupAvatar: c.groupAvatar, dmUserId: c.dmUserId, dmUsername: c.dmUsername,
          dmDisplayName: c.dmDisplayName, dmAvatarUrl: c.dmAvatarUrl,
          lastMessageContent: c.lastMessageContent, lastMessageDeleted: c.lastMessageDeleted,
          lastMessageAt: c.lastMessageAt, lastMessageSender: c.lastMessageSender,
          unreadCount: 0,
        );
      }).toList());
    });
    ref.read(chatApiServiceProvider).markConversationRead(conversationId);
  }

  Future<String> getOrCreateDm(String friendId) async {
    final convId = await ref.read(chatApiServiceProvider).getOrCreateDm(friendId);
    await refresh();
    return convId;
  }
}

final conversationsProvider =
    AsyncNotifierProvider<ConversationsNotifier, List<ConversationPreview>>(
  ConversationsNotifier.new,
);

// ─── Messages Provider (per conversation) ────────────────────────────────────

class MessagesNotifier extends FamilyAsyncNotifier<List<Message>, String> {
  StreamSubscription<WsEvent>? _wsSub;
  String? _nextCursor;
  bool _hasMore = true;

  // In Riverpod 2, `arg` is the family parameter — accessible anywhere in the notifier
  String get _convId => arg;

  @override
  Future<List<Message>> build(String arg) async {
    final authState = ref.watch(authStateProvider).valueOrNull;
    if (authState is! AuthStateAuthenticated) return [];

    final result = await ref.read(chatApiServiceProvider).getMessages(arg);
    _nextCursor = result.nextCursor;
    _hasMore = result.hasMore;

    ref.read(wsProvider.notifier).send({
      'type': 'JOIN_CONVERSATION',
      'conversationId': arg,
    });

    _wsSub?.cancel();
    _wsSub = ref.read(wsEventsProvider).listen(_handleWsEvent);
    ref.onDispose(() {
      _wsSub?.cancel();
      ref.read(wsProvider.notifier).send({
        'type': 'LEAVE_CONVERSATION',
        'conversationId': _convId,
      });
    });

    return result.messages;
  }

  void _handleWsEvent(WsEvent event) {
    switch (event.type) {
      case 'NEW_MESSAGE':
        final msgConvId = event.payload['conversation_id'] as String?;
        if (msgConvId != _convId) return;
        final msg = Message.fromJson(event.payload);
        state.whenData((msgs) {
          if (msgs.any((m) => m.id == msg.id)) return;
          state = AsyncData([...msgs, msg]);
        });
        break;

      case 'MESSAGE_DELETED':
        final msgId = event.payload['messageId'] as String?;
        final msgConvId = event.payload['conversationId'] as String?;
        if (msgConvId != _convId || msgId == null) return;
        state.whenData((msgs) {
          state = AsyncData(msgs.map((m) {
            if (m.id != msgId) return m;
            return m.copyWith(isDeleted: true, content: '');
          }).toList());
        });
        break;
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || _nextCursor == null) return;
    final result = await ref.read(chatApiServiceProvider).getMessages(
          _convId,
          cursor: _nextCursor,
        );
    _nextCursor = result.nextCursor;
    _hasMore = result.hasMore;
    state.whenData((current) => state = AsyncData([...result.messages, ...current]));
  }

  Future<Message?> sendMessage(String content) async {
    try {
      final msg = await ref.read(chatApiServiceProvider).sendMessage(_convId, content);
      state.whenData((msgs) {
        if (!msgs.any((m) => m.id == msg.id)) state = AsyncData([...msgs, msg]);
      });
      return msg;
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteMessage(String messageId) async {
    await ref.read(chatApiServiceProvider).deleteMessage(messageId);
    state.whenData((msgs) {
      state = AsyncData(msgs.map((m) {
        if (m.id != messageId) return m;
        return m.copyWith(isDeleted: true, content: '');
      }).toList());
    });
  }

  bool get hasMore => _hasMore;
}

final messagesProvider =
    AsyncNotifierProviderFamily<MessagesNotifier, List<Message>, String>(
  MessagesNotifier.new,
);
