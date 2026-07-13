import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/ws/ws_provider.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/auth/providers/auth_state.dart';

// ─── Banner model ─────────────────────────────────────────────────────────────

class InAppBanner {
  final String id;
  final String title;
  final String body;
  final IconData icon;
  final Color color;
  final String? routeName;
  final Map<String, String>? routeParams;

  const InAppBanner({
    required this.id,
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
    this.routeName,
    this.routeParams,
  });
}

// ─── Banner notifier ──────────────────────────────────────────────────────────

class BannerNotifier extends Notifier<List<InAppBanner>> {
  StreamSubscription<WsEvent>? _sub;

  @override
  List<InAppBanner> build() {
    final authState = ref.watch(authStateProvider).valueOrNull;
    if (authState is AuthStateAuthenticated) {
      _sub?.cancel();
      _sub = ref.read(wsEventsProvider).listen(_onWsEvent);
    } else {
      _sub?.cancel();
    }
    ref.onDispose(() => _sub?.cancel());
    return [];
  }

  void _onWsEvent(WsEvent event) {
    switch (event.type) {
      case 'NEW_MESSAGE':
        // Only show banner if we're NOT currently in that conversation
        final convId = event.payload['conversation_id'] as String?;
        final senderName = event.payload['sender_display_name'] as String?
            ?? event.payload['sender_username'] as String?
            ?? 'Someone';
        final content = event.payload['content'] as String? ?? '';
        final isGroup = event.payload['group_name'] != null;
        final groupName = event.payload['group_name'] as String?;

        if (convId == null) return;
        _show(InAppBanner(
          id: 'msg_$convId',
          title: isGroup ? '${groupName ?? 'Group'} · $senderName' : senderName,
          body: content.length > 60 ? '${content.substring(0, 57)}...' : content,
          icon: Icons.chat_bubble_rounded,
          color: const Color(0xFF0095F6),
          routeName: 'chat',
          routeParams: {'id': convId},
        ));
        break;

      case 'FRIEND_REQUEST':
        final username = event.payload['fromUsername'] as String? ?? 'Someone';
        _show(InAppBanner(
          id: 'fr_${event.payload['requestId'] ?? DateTime.now().millisecondsSinceEpoch}',
          title: 'Friend Request',
          body: '$username wants to connect',
          icon: Icons.person_add_rounded,
          color: const Color(0xFF833AB4),
          routeName: 'friendRequests',
        ));
        break;

      case 'FRIEND_ACCEPTED':
        final username = event.payload['username'] as String? ?? 'Someone';
        _show(InAppBanner(
          id: 'fa_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Friend Request Accepted',
          body: '$username accepted your request',
          icon: Icons.people_rounded,
          color: const Color(0xFF00C48C),
          routeName: 'friendRequests',
        ));
        break;

      case 'GROUP_INVITE':
        final groupName = event.payload['groupName'] as String? ?? 'a group';
        final convId = event.payload['conversationId'] as String?;
        _show(InAppBanner(
          id: 'gi_${convId ?? DateTime.now().millisecondsSinceEpoch}',
          title: 'Group Invite',
          body: 'You were added to $groupName',
          icon: Icons.group_add_rounded,
          color: const Color(0xFFFF6B35),
          routeName: convId != null ? 'chat' : null,
          routeParams: convId != null ? {'id': convId} : null,
        ));
        break;

      case 'MEMBER_KICKED':
        _show(InAppBanner(
          id: 'kicked_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Removed from Group',
          body: 'You were removed from a group',
          icon: Icons.exit_to_app_rounded,
          color: const Color(0xFFFF3040),
        ));
        break;

      case 'GROUP_ROLE_CHANGED':
        final newRole = event.payload['newRole'] as String? ?? 'member';
        final groupName = event.payload['groupName'] as String? ?? 'a group';
        _show(InAppBanner(
          id: 'role_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Role Updated',
          body: 'You are now ${newRole == 'admin' ? 'an admin' : 'a member'} in $groupName',
          icon: Icons.admin_panel_settings_rounded,
          color: const Color(0xFF0095F6),
        ));
        break;
    }
  }

  void _show(InAppBanner banner) {
    // Replace existing same-id banner (dedup rapid messages in same conv)
    state = [
      ...state.where((b) => b.id != banner.id),
      banner,
    ];
    // Auto-dismiss after 4 seconds
    Timer(const Duration(seconds: 4), () => dismiss(banner.id));
  }

  void dismiss(String id) {
    state = state.where((b) => b.id != id).toList();
  }

  void dismissAll() {
    state = [];
  }
}

final bannerProvider = NotifierProvider<BannerNotifier, List<InAppBanner>>(
  BannerNotifier.new,
);

// ─── Overlay widget ───────────────────────────────────────────────────────────

/// Wrap your root scaffold/body with this to get Instagram-style banners
class InAppBannerOverlay extends ConsumerWidget {
  final Widget child;

  const InAppBannerOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(bannerProvider);

    return Stack(
      children: [
        child,
        // Banners stack from top, newest on top
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 12,
          right: 12,
          child: Column(
            children: banners.reversed
                .take(3) // Max 3 visible at once
                .map((b) => _BannerCard(banner: b))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _BannerCard extends ConsumerStatefulWidget {
  final InAppBanner banner;

  const _BannerCard({required this.banner});

  @override
  ConsumerState<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends ConsumerState<_BannerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 320),
      vsync: this,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    await _ctrl.reverse();
    ref.read(bannerProvider.notifier).dismiss(widget.banner.id);
  }

  void _tap() {
    _dismiss();
    final b = widget.banner;
    if (b.routeName != null) {
      final params = b.routeParams ?? {};
      context.pushNamed(b.routeName!, pathParameters: params);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: GestureDetector(
            onTap: _tap,
            onHorizontalDragEnd: (d) {
              if (d.primaryVelocity != null && d.primaryVelocity!.abs() > 200) {
                _dismiss();
              }
            },
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.banner.color.withAlpha(60),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(120),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.banner.color.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.banner.icon,
                      color: widget.banner.color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.banner.title,
                          style: const TextStyle(
                            color: Color(0xFFF5F5F5),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.banner.body.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.banner.body,
                            style: const TextStyle(
                              color: Color(0xFFA8A8A8),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _dismiss,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.close, color: Color(0xFF5C5C5C), size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
