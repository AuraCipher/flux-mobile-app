import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/chat_providers.dart';
import '../services/chat_api_service.dart';
import 'widgets/message_bubble.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/auth_state.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  Map<String, dynamic>? _conversationInfo;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadConversationInfo();
    // Mark as read
    Future.microtask(() {
      ref.read(conversationsProvider.notifier).markRead(widget.conversationId);
    });
  }

  Future<void> _loadConversationInfo() async {
    try {
      final info = await ref
          .read(chatApiServiceProvider)
          .getConversation(widget.conversationId);
      if (mounted) setState(() => _conversationInfo = info);
    } catch (_) {}
  }

  void _onScroll() {
    // Load more when scrolled to top (oldest messages)
    if (_scrollController.position.pixels <=
        _scrollController.position.minScrollExtent + 100) {
      final notifier = ref.read(messagesProvider(widget.conversationId).notifier);
      if (notifier.hasMore) notifier.loadMore();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final content = _textController.text.trim();
    if (content.isEmpty || _sending) return;

    setState(() => _sending = true);
    _textController.clear();

    await ref
        .read(messagesProvider(widget.conversationId).notifier)
        .sendMessage(content);

    setState(() => _sending = false);

    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(messagesProvider(widget.conversationId));
    final authState = ref.watch(authStateProvider).valueOrNull;
    final myUserId = (authState as AuthStateAuthenticated?)?.userId ?? '';

    final isGroup = (_conversationInfo?['conversation'] as Map<String, dynamic>?)?['type'] == 'group';
    final groupInfo = _conversationInfo?['group'] as Map<String, dynamic>?;

    // For DM — get the other user from members
    String? otherUserName;
    if (!isGroup && _conversationInfo != null) {
      final members = _conversationInfo!['members'] as List<dynamic>? ?? [];
      final other = members.firstWhere(
        (m) => (m as Map)['user_id'] != myUserId,
        orElse: () => null,
      );
      if (other != null) {
        final m = other as Map<String, dynamic>;
        otherUserName = (m['display_name'] as String?) ?? (m['username'] as String?);
      }
    }

    final title = isGroup
        ? (groupInfo?['name'] as String? ?? 'Group Chat')
        : (otherUserName ?? '...');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF5F5F5)),
          onPressed: () => context.pop(),
        ),
        title: GestureDetector(
          onTap: isGroup && groupInfo != null
              ? () => context.pushNamed('groupInfo',
                  pathParameters: {'id': groupInfo['id'] as String})
              : null,
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF1A1A1A),
                child: Icon(
                  isGroup ? Icons.group : Icons.person,
                  color: const Color(0xFF5C5C5C),
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFFF5F5F5),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isGroup)
                      Text(
                        '${((_conversationInfo?['members'] as List?)?.length ?? 0)} members',
                        style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (isGroup && groupInfo != null)
            IconButton(
              icon: const Icon(Icons.info_outline, color: Color(0xFFF5F5F5)),
              onPressed: () => context.pushNamed('groupInfo',
                  pathParameters: {'id': groupInfo['id'] as String}),
            ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Color(0xFF0095F6)),
              ),
              error: (e, _) => Center(
                child: Text(e.toString(), style: const TextStyle(color: Color(0xFF5C5C5C))),
              ),
              data: (msgs) {
                if (msgs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No messages yet\nSay hello! 👋',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 15),
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) {
                    final msg = msgs[i];
                    final isMe = msg.senderId == myUserId;
                    final isConsecutive = i > 0 && msgs[i - 1].senderId == msg.senderId;

                    return MessageBubble(
                      message: msg,
                      isMe: isMe,
                      showSenderName: isGroup,
                      isConsecutive: isConsecutive,
                      onLongPress: isMe && !msg.isDeleted
                          ? () => _showDeleteDialog(msg.id)
                          : null,
                    );
                  },
                );
              },
            ),
          ),

          // Input bar
          _InputBar(
            controller: _textController,
            sending: _sending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(String messageId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF333333),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Color(0xFFFF3040)),
              title: const Text('Delete message',
                  style: TextStyle(color: Color(0xFFFF3040))),
              onTap: () {
                Navigator.pop(ctx);
                ref
                    .read(messagesProvider(widget.conversationId).notifier)
                    .deleteMessage(messageId);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close, color: Color(0xFF5C5C5C)),
              title: const Text('Cancel', style: TextStyle(color: Color(0xFF5C5C5C))),
              onTap: () => Navigator.pop(ctx),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        8,
        12,
        MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0D0D),
        border: Border(top: BorderSide(color: Color(0xFF1C1C1C))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: controller,
                style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Message...',
                  hintStyle: TextStyle(color: Color(0xFF5C5C5C)),
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                maxLines: 4,
                minLines: 1,
                textInputAction: TextInputAction.newline,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            child: sending
                ? const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF0095F6),
                    ),
                  )
                : GestureDetector(
                    onTap: onSend,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0095F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
