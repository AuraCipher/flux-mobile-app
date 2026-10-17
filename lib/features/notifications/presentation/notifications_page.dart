import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';

// ─── Model ───────────────────────────────────────────────────────────────────

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final String? referenceId;
  final String? actorId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.referenceId,
    this.actorId,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) {
    return AppNotification(
      id: j['id'] as String,
      type: j['type'] as String? ?? '',
      title: j['title'] as String? ?? '',
      body: j['body'] as String? ?? '',
      isRead: j['is_read'] as bool? ?? false,
      createdAt: DateTime.tryParse(j['created_at'] as String? ?? '') ?? DateTime.now(),
      referenceId: j['reference_id'] as String?,
      actorId: j['actor_id'] as String?,
    );
  }

  IconData get icon {
    switch (type) {
      case 'friend_request': return Icons.person_add_outlined;
      case 'friend_accepted': return Icons.people_outline;
      case 'message': return Icons.chat_bubble_outline;
      case 'group_invite': return Icons.group_add_outlined;
      case 'group_kick': return Icons.exit_to_app;
      case 'group_role_change': return Icons.admin_panel_settings_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  Color get iconColor {
    switch (type) {
      case 'friend_request':
      case 'friend_accepted': return const Color(0xFF0095F6);
      case 'group_kick': return const Color(0xFFFF3040);
      case 'group_invite':
      case 'group_role_change': return const Color(0xFF833AB4);
      default: return const Color(0xFF5C5C5C);
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

class NotificationsNotifier extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() async {
    return _fetch();
  }

  Future<List<AppNotification>> _fetch() async {
    final dio = ref.read(dioProvider);
    final res = await dio.get('/api/notifications');
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>;
      final list = data['notifications'] as List<dynamic>;
      return list.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> markRead(String id) async {
    try {
      final dio = ref.read(dioProvider);
      await dio.patch('/api/notifications/$id/read');
      state.whenData((list) {
        state = AsyncData(list.map((n) {
          if (n.id != id) return n;
          return AppNotification(
            id: n.id, type: n.type, title: n.title, body: n.body,
            isRead: true, createdAt: n.createdAt,
            referenceId: n.referenceId, actorId: n.actorId,
          );
        }).toList());
      });
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    try {
      final dio = ref.read(dioProvider);
      await dio.post('/api/notifications/read-all');
      state.whenData((list) {
        state = AsyncData(list.map((n) => AppNotification(
          id: n.id, type: n.type, title: n.title, body: n.body,
          isRead: true, createdAt: n.createdAt,
          referenceId: n.referenceId, actorId: n.actorId,
        )).toList());
      });
    } catch (_) {}
  }
}

final notificationsProvider = AsyncNotifierProvider<NotificationsNotifier, List<AppNotification>>(
  NotificationsNotifier.new,
);

// Unread count provider for the badge in AppBar
final unreadNotifCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationsProvider).valueOrNull ?? [];
  return notifs.where((n) => !n.isRead).length;
});

// ─── Screen ───────────────────────────────────────────────────────────────────

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Notifications', style: TextStyle(color: Color(0xFFF5F5F5))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF5F5F5)),
          onPressed: () => context.pop(),
        ),
        actions: [
          notifsAsync.whenOrNull(
            data: (notifs) => notifs.any((n) => !n.isRead)
                ? TextButton(
                    onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
                    child: const Text(
                      'Mark all read',
                      style: TextStyle(color: Color(0xFF0095F6), fontSize: 13),
                    ),
                  )
                : null,
          ) ?? const SizedBox.shrink(),
        ],
      ),
      body: notifsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF0095F6))),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Color(0xFF5C5C5C), size: 48),
              const SizedBox(height: 12),
              const Text('Failed to load', style: TextStyle(color: Color(0xFF5C5C5C))),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => ref.read(notificationsProvider.notifier).refresh(),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF333333))),
                child: const Text('Retry', style: TextStyle(color: Color(0xFFF5F5F5))),
              ),
            ],
          ),
        ),
        data: (notifs) {
          if (notifs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, color: Color(0xFF5C5C5C), size: 64),
                  SizedBox(height: 16),
                  Text('No notifications yet', style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 16)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.read(notificationsProvider.notifier).refresh(),
            color: const Color(0xFF0095F6),
            backgroundColor: const Color(0xFF1A1A1A),
            child: ListView.separated(
              itemCount: notifs.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFF1C1C1C)),
              itemBuilder: (ctx, i) => _NotifTile(
                notif: notifs[i],
                onTap: () => _handleTap(context, ref, notifs[i]),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleTap(BuildContext context, WidgetRef ref, AppNotification notif) {
    ref.read(notificationsProvider.notifier).markRead(notif.id);
    switch (notif.type) {
      case 'friend_request':
        context.pushNamed('friendRequests');
        break;
      case 'friend_accepted':
        context.pushNamed('friendRequests');
        break;
      case 'message':
        if (notif.referenceId != null) {
          context.pushNamed('chat', pathParameters: {'id': notif.referenceId!});
        }
        break;
      case 'group_invite':
      case 'group_kick':
      case 'group_role_change':
        context.go('/shell'); // Go to conversations list
        break;
    }
  }
}

class _NotifTile extends StatelessWidget {
  final AppNotification notif;
  final VoidCallback onTap;

  const _NotifTile({required this.notif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: notif.isRead ? Colors.transparent : const Color(0xFF0095F6).withValues(alpha: 0.04),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: notif.iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(notif.icon, color: notif.iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          style: TextStyle(
                            color: const Color(0xFFF5F5F5),
                            fontWeight: notif.isRead ? FontWeight.w400 : FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!notif.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0095F6),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notif.body,
                    style: const TextStyle(color: Color(0xFFA8A8A8), fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(notif.createdAt),
                    style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 11),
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
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }
}
