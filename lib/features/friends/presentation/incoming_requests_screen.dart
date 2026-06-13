import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/friend_providers.dart';
import '../services/friend_api_service.dart';
import '../../../core/network/api_exception.dart';

class IncomingRequestsScreen extends ConsumerWidget {
  const IncomingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(pendingRequestsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF5F5F5)),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Friend Requests',
          style: TextStyle(
            color: Color(0xFFF5F5F5),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF0095F6)),
            onPressed: () =>
                ref.invalidate(pendingRequestsProvider),
          ),
        ],
      ),
      body: requestsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFF0095F6)),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    color: Color(0xFFFF3040), size: 48),
                const SizedBox(height: 16),
                Text(
                  err is ApiException ? err.message : 'Failed to load requests',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFA8A8A8)),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(pendingRequestsProvider),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0095F6),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (requests) {
          if (requests.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person_add_disabled,
                      color: Color(0xFF5C5C5C), size: 48),
                  SizedBox(height: 16),
                  Text(
                    'No pending requests',
                    style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 16),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            itemCount: requests.length,
            separatorBuilder: (_, __) => const Divider(
              color: Color(0xFF1C1C1E),
              height: 1,
              indent: 72,
            ),
            itemBuilder: (context, index) {
              final request = requests[index];
              return _RequestTile(
                request: request,
                onAccept: () => _handleAccept(ref, request.id),
                onDecline: () => _handleDecline(ref, request.id),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _handleAccept(WidgetRef ref, String requestId) async {
  final actionId = 'accept_$requestId';
  ref.read(friendActionProvider(actionId).notifier).state =
      const FriendActionLoading();

  try {
    await ref.read(friendApiServiceProvider).acceptRequest(requestId);
    ref.read(friendActionProvider(actionId).notifier).state =
        const FriendActionSuccess();
    // Refresh the list
    ref.invalidate(pendingRequestsProvider);
  } catch (e) {
    final msg = e is ApiException ? e.message : 'Failed to accept';
    ref.read(friendActionProvider(actionId).notifier).state =
        FriendActionError(msg);
  }
}

Future<void> _handleDecline(WidgetRef ref, String requestId) async {
  final actionId = 'decline_$requestId';
  ref.read(friendActionProvider(actionId).notifier).state =
      const FriendActionLoading();

  try {
    await ref.read(friendApiServiceProvider).declineRequest(requestId);
    ref.read(friendActionProvider(actionId).notifier).state =
        const FriendActionSuccess();
    ref.invalidate(pendingRequestsProvider);
  } catch (e) {
    final msg = e is ApiException ? e.message : 'Failed to decline';
    ref.read(friendActionProvider(actionId).notifier).state =
        FriendActionError(msg);
  }
}

class _RequestTile extends ConsumerWidget {
  final PendingRequest request;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _RequestTile({
    required this.request,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actionState =
        ref.watch(friendActionProvider('accept_${request.id}'));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF0095F6),
            child: Text(
              (request.senderDisplayName ?? request.senderUsername)[0]
                  .toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Name and time
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.senderDisplayName ?? request.senderUsername,
                  style: const TextStyle(
                    color: Color(0xFFF5F5F5),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '@${request.senderUsername}',
                  style: const TextStyle(
                    color: Color(0xFFA8A8A8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Accept / Decline buttons
          if (actionState is FriendActionLoading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF0095F6),
              ),
            )
          else if (actionState is FriendActionSuccess)
            const Icon(Icons.check_circle, color: Color(0xFF0095F6), size: 24)
          else ...[
            _RoundButton(
              icon: Icons.check,
              color: const Color(0xFF0095F6),
              onPressed: onAccept,
            ),
            const SizedBox(width: 8),
            _RoundButton(
              icon: Icons.close,
              color: const Color(0xFF5C5C5C),
              onPressed: onDecline,
            ),
          ],
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _RoundButton({
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
