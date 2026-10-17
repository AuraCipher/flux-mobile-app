import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/chat_providers.dart';
import '../services/chat_api_service.dart';

class ConversationsListScreen extends ConsumerWidget {
  const ConversationsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convosAsync = ref.watch(conversationsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: convosAsync.when(
        loading: () => const _ConvosSkeleton(),
        error: (e, _) => _ErrorState(message: e.toString(), onRetry: () => ref.invalidate(conversationsProvider)),
        data: (convos) {
          if (convos.isEmpty) {
            return _EmptyState(
              onStartChat: () => context.pushNamed('searchUsers').then((_) {
                ref.invalidate(conversationsProvider);
              }),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.read(conversationsProvider.notifier).refresh(),
            color: const Color(0xFF0095F6),
            backgroundColor: const Color(0xFF1A1A1A),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: convos.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                color: Color(0xFF1C1C1C),
                indent: 76,
              ),
              itemBuilder: (context, i) => _ConvoTile(convo: convos[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.pushNamed('searchUsers').then((_) {
          ref.invalidate(conversationsProvider);
        }),
        backgroundColor: const Color(0xFF0095F6),
        mini: true,
        child: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
      ),
    );
  }
}

class _ConvoTile extends ConsumerWidget {
  final ConversationPreview convo;

  const _ConvoTile({required this.convo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGroup = convo.type == 'group';
    final timeStr = convo.lastMessageAt != null
        ? _formatTime(convo.lastMessageAt!)
        : '';

    return InkWell(
      onTap: () {
        ref.read(conversationsProvider.notifier).markRead(convo.id);
        if (isGroup && convo.groupId != null) {
          context.pushNamed('chat', pathParameters: {'id': convo.id});
        } else {
          context.pushNamed('chat', pathParameters: {'id': convo.id});
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF1A1A1A),
                  backgroundImage: convo.avatarUrl != null
                      ? NetworkImage(convo.avatarUrl!)
                      : null,
                  child: convo.avatarUrl == null
                      ? Icon(
                          isGroup ? Icons.group : Icons.person,
                          color: const Color(0xFF5C5C5C),
                          size: 24,
                        )
                      : null,
                ),
                if (isGroup)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Color(0xFF0095F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.group, size: 10, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          convo.displayName,
                          style: TextStyle(
                            color: const Color(0xFFF5F5F5),
                            fontWeight: convo.unreadCount > 0
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        timeStr,
                        style: TextStyle(
                          color: convo.unreadCount > 0
                              ? const Color(0xFF0095F6)
                              : const Color(0xFF5C5C5C),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          convo.lastMessagePreview,
                          style: TextStyle(
                            color: convo.unreadCount > 0
                                ? const Color(0xFFA8A8A8)
                                : const Color(0xFF5C5C5C),
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (convo.unreadCount > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0095F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            convo.unreadCount > 99 ? '99+' : '${convo.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return DateFormat('h:mm a').format(dt);
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MM/dd').format(dt);
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onStartChat;

  const _EmptyState({required this.onStartChat});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0095F6), Color(0xFF833AB4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 20),
          const Text(
            'No conversations yet',
            style: TextStyle(
              color: Color(0xFFF5F5F5),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Find friends and start chatting',
            style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 14),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onStartChat,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0095F6),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.search, size: 18),
            label: const Text('Find Friends', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
  }
}

class _ConvosSkeleton extends StatelessWidget {
  const _ConvosSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: 8,
      separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF1C1C1C), indent: 76),
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: double.infinity,
                    margin: const EdgeInsets.only(right: 60),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 12,
                    width: 200,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFF5C5C5C), size: 48),
          const SizedBox(height: 12),
          const Text(
            'Something went wrong',
            style: TextStyle(color: Color(0xFFF5F5F5), fontSize: 16),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF333333)),
            ),
            child: const Text('Retry', style: TextStyle(color: Color(0xFFF5F5F5))),
          ),
        ],
      ),
    );
  }
}
