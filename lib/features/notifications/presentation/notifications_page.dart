import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple notification type for display.
class _Notification {
  final String title;
  final String subtitle;
  final String time;
  final IconData icon;
  final Color iconColor;
  final bool isUnread;

  const _Notification({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.icon,
    required this.iconColor,
    this.isUnread = true,
  });
}

/// Mock notifications for UI preview.
final _mockNotifications = [
  const _Notification(
    title: 'hassan started following you',
    subtitle: '',
    time: '2m',
    icon: Icons.person_add,
    iconColor: Color(0xFF0095F6),
  ),
  const _Notification(
    title: 'sarah_ahmed',
    subtitle: 'liked your message: "😂 fr"',
    time: '15m',
    icon: Icons.favorite,
    iconColor: Colors.redAccent,
  ),
  const _Notification(
    title: 'New message from ali_khan',
    subtitle: 'bro you coming tonight?',
    time: '1h',
    icon: Icons.chat_bubble_outline,
    iconColor: Color(0xFF0095F6),
    isUnread: true,
  ),
  const _Notification(
    title: 'zain_raza',
    subtitle: 'replied to your story',
    time: '2h',
    icon: Icons.reply,
    iconColor: Color(0xFF0095F6),
  ),
  const _Notification(
    title: 'Weekly Recap',
    subtitle: '45 new messages, 12 new followers this week',
    time: '1d',
    icon: Icons.trending_up,
    iconColor: Colors.greenAccent,
    isUnread: false,
  ),
  const _Notification(
    title: 'fatima_22 mentioned you',
    subtitle: 'in group "Project Discussion"',
    time: '2d',
    icon: Icons.alternate_email,
    iconColor: Color(0xFF0095F6),
    isUnread: false,
  ),
  const _Notification(
    title: 'usman_99',
    subtitle: 'accepted your friend request',
    time: '3d',
    icon: Icons.person_add,
    iconColor: Colors.greenAccent,
    isUnread: false,
  ),
];

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF5F5F5)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Activity',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFFF5F5F5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              // Future: mark all as read
            },
            child: const Text(
              'Mark all read',
              style: TextStyle(
                color: Color(0xFF0095F6),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: _mockNotifications.length,
        separatorBuilder: (_, __) => const Divider(
          color: Color(0xFF1C1C1E),
          height: 1,
          indent: 72,
        ),
        itemBuilder: (context, index) {
          final notif = _mockNotifications[index];
          return _NotificationTile(notification: notif);
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final _Notification notification;

  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon circle
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: notification.iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              notification.icon,
              color: notification.iconColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Text content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFFF5F5F5),
                      height: 1.3,
                    ),
                    children: [
                      TextSpan(
                        text: notification.title,
                        style: TextStyle(
                          fontWeight:
                              notification.isUnread ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      if (notification.subtitle.isNotEmpty)
                        TextSpan(
                          text: '\n${notification.subtitle}',
                          style: const TextStyle(
                            color: Color(0xFFA8A8A8),
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.time,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFA8A8A8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Unread dot
          if (notification.isUnread)
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF0095F6),
                shape: BoxShape.circle,
              ),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}
