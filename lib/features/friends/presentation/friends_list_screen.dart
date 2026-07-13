import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/friend_providers.dart';
import '../services/friend_api_service.dart';
import '../../../core/network/api_exception.dart';
import '../../chat/providers/chat_providers.dart';

class FriendsListScreen extends ConsumerWidget {
  final bool embeddedInTab;

  const FriendsListScreen({super.key, this.embeddedInTab = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendsAsync = ref.watch(friendsListProvider);

    if (embeddedInTab) {
      return _buildBody(friendsAsync, ref, context);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Friends',
          style: TextStyle(
            color: Color(0xFFF5F5F5),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Color(0xFF0095F6)),
            onPressed: () => context.pushNamed('searchUsers'),
          ),
          IconButton(
            icon: const Icon(Icons.person_add, color: Color(0xFF0095F6)),
            onPressed: () => context.pushNamed('friendRequests'),
          ),
        ],
      ),
      body: _buildBody(friendsAsync, ref, context),
    );
  }

  Widget _buildBody(
    AsyncValue<List<FriendResult>> friendsAsync,
    WidgetRef ref,
    BuildContext context,
  ) {
    return friendsAsync.when(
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
                err is ApiException
                    ? err.message
                    : 'Failed to load friends',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFA8A8A8)),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(friendsListProvider),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0095F6),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (friends) {
        if (friends.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.people_outline,
                    color: Color(0xFF5C5C5C), size: 48),
                SizedBox(height: 16),
                Text(
                  'No friends yet',
                  style:
                      TextStyle(color: Color(0xFF5C5C5C), fontSize: 16),
                ),
                SizedBox(height: 8),
                Text(
                  'Search for people to add!',
                  style:
                      TextStyle(color: Color(0xFF5C5C5C), fontSize: 13),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: const Color(0xFF0095F6),
          onRefresh: () async {
            ref.invalidate(friendsListProvider);
          },
          child: ListView.separated(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            itemCount: friends.length,
            separatorBuilder: (_, __) => const Divider(
              color: Color(0xFF1C1C1E),
              height: 1,
              indent: 72,
            ),
            itemBuilder: (context, index) {
              final friend = friends[index];
              return _FriendTile(
                friend: friend,
                onTap: () => _showFriendOptions(
                  context, ref, friend),
              );
            },
          ),
        );
      },
    );
  }
}

void _showFriendOptions(
    BuildContext context, WidgetRef ref, FriendResult friend) {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF1C1C1E),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF5C5C5C),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Friend info header
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: const Color(0xFF0095F6),
                  child: Text(
                    (friend.displayName ?? friend.username ?? '?')[0]
                        .toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  friend.displayName ?? friend.username ?? 'Unknown',
                  style: const TextStyle(
                    color: Color(0xFFF5F5F5),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (friend.username != null)
                  Text(
                    '@${friend.username}',
                    style: const TextStyle(
                      color: Color(0xFFA8A8A8),
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
        const Divider(color: Color(0xFF2C2C2E), height: 1),
          // Message option
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline, color: Color(0xFF0095F6)),
            title: const Text('Send Message', style: TextStyle(color: Color(0xFFF5F5F5))),
            onTap: () async {
              Navigator.pop(ctx);
              try {
                final convId = await ref
                    .read(conversationsProvider.notifier)
                    .getOrCreateDm(friend.id);
                if (context.mounted) {
                  context.pushNamed('chat', pathParameters: {'id': convId});
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e is ApiException ? e.message : 'Failed to open chat'),
                      backgroundColor: const Color(0xFFFF3040),
                    ),
                  );
                }
              }
            },
          ),
          const Divider(color: Color(0xFF2C2C2E), height: 1),
          // Unfriend option
          ListTile(
            leading: const Icon(Icons.person_remove, color: Color(0xFFFF3040)),
            title: const Text(
              'Unfriend',
              style: TextStyle(color: Color(0xFFFF3040)),
            ),
            onTap: () {
              Navigator.pop(ctx);
              _confirmUnfriend(context, ref, friend);
            },
          ),
          // Block option
          ListTile(
            leading: const Icon(Icons.block, color: Color(0xFFA8A8A8)),
            title: const Text(
              'Block',
              style: TextStyle(color: Color(0xFFA8A8A8)),
            ),
            onTap: () {
              Navigator.pop(ctx);
              _confirmBlock(context, ref, friend);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

void _confirmUnfriend(
    BuildContext context, WidgetRef ref, FriendResult friend) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1C1C1E),
      title: const Text(
        'Unfriend?',
        style: TextStyle(color: Color(0xFFF5F5F5)),
      ),
      content: Text(
        'Remove ${friend.displayName ?? friend.username ?? 'this user'} from your friends?',
        style: const TextStyle(color: Color(0xFFA8A8A8)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel',
              style: TextStyle(color: Color(0xFFA8A8A8))),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            try {
              await ref.read(friendApiServiceProvider).unfriend(friend.id);
              ref.invalidate(friendsListProvider);
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      e is ApiException
                          ? e.message
                          : 'Failed to unfriend',
                    ),
                    backgroundColor: const Color(0xFFFF3040),
                  ),
                );
              }
            }
          },
          child: const Text('Unfriend',
              style: TextStyle(color: Color(0xFFFF3040))),
        ),
      ],
    ),
  );
}

void _confirmBlock(
    BuildContext context, WidgetRef ref, FriendResult friend) {
  if (friend.friendId == null) return;

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1C1C1E),
      title: Text(
        'Block ${friend.displayName ?? friend.username ?? 'this user'}?',
        style: const TextStyle(color: Color(0xFFF5F5F5)),
      ),
      content: const Text(
        "They won't be able to send you friend requests or messages.",
        style: TextStyle(color: Color(0xFFA8A8A8)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel',
              style: TextStyle(color: Color(0xFFA8A8A8))),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            try {
              await ref.read(friendApiServiceProvider).blockUser(friend.friendId!);
              ref.invalidate(friendsListProvider);
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      e is ApiException
                          ? e.message
                          : 'Failed to block user',
                    ),
                    backgroundColor: const Color(0xFFFF3040),
                  ),
                );
              }
            }
          },
          child: const Text('Block',
              style: TextStyle(color: Color(0xFFA8A8A8))),
        ),
      ],
    ),
  );
}

class _FriendTile extends StatelessWidget {
  final FriendResult friend;
  final VoidCallback onTap;

  const _FriendTile({required this.friend, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: const Color(0xFF0095F6),
        child: Text(
          (friend.displayName ?? friend.username ?? '?')[0].toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      title: Text(
        friend.displayName ?? friend.username ?? 'Unknown',
        style: const TextStyle(
          color: Color(0xFFF5F5F5),
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        friend.username ?? '',
        style: const TextStyle(color: Color(0xFFA8A8A8), fontSize: 12),
      ),
      trailing: const Icon(Icons.more_horiz, color: Color(0xFF5C5C5C)),
      onTap: onTap,
    );
  }
}

// ─── FriendPickerList ─────────────────────────────────────────────────────────
// Used by CreateGroupScreen to let user pick friends to add to a group

class FriendPickerList extends ConsumerWidget {
  final Set<String> selectedIds;
  final void Function(String id, String name) onToggle;

  const FriendPickerList({
    super.key,
    required this.selectedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendsAsync = ref.watch(friendsListProvider);

    return friendsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF0095F6))),
      error: (e, _) => Center(
        child: Text(e.toString(), style: const TextStyle(color: Color(0xFF5C5C5C))),
      ),
      data: (friends) {
        if (friends.isEmpty) {
          return const Center(
            child: Text(
              'No friends to add yet',
              style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 14),
            ),
          );
        }
        return ListView.separated(
          itemCount: friends.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, color: Color(0xFF1C1C1C), indent: 72),
          itemBuilder: (context, i) {
            final f = friends[i];
            final isSelected = selectedIds.contains(f.id);
            final name = f.displayName ?? f.username ?? 'Unknown';
            return ListTile(
              leading: CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFF0095F6),
                child: Text(
                  name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              title: Text(name, style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 15)),
              subtitle: Text('@${f.username ?? ''}',
                  style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 12)),
              trailing: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF0095F6) : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? const Color(0xFF0095F6) : const Color(0xFF333333),
                    width: 2,
                  ),
                  shape: BoxShape.circle,
                ),
                child: isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
              onTap: () => onToggle(f.id, name),
            );
          },
        );
      },
    );
  }
}
