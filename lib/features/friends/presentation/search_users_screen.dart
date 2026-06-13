import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/friend_providers.dart';
import '../services/friend_api_service.dart';
import '../../../core/network/api_exception.dart';

class SearchUsersScreen extends ConsumerStatefulWidget {
  const SearchUsersScreen({super.key});

  @override
  ConsumerState<SearchUsersScreen> createState() => _SearchUsersScreenState();
}

class _SearchUsersScreenState extends ConsumerState<SearchUsersScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _sendRequest(String receiverId) async {
    final actionId = 'send_$receiverId';
    ref.read(friendActionProvider(actionId).notifier).state =
        const FriendActionLoading();

    try {
      await ref.read(friendApiServiceProvider).sendRequest(receiverId);
      ref.read(friendActionProvider(actionId).notifier).state =
          const FriendActionSuccess();
    } catch (e) {
      final msg = e is ApiException ? e.message : 'Failed to send request';
      ref.read(friendActionProvider(actionId).notifier).state =
          FriendActionError(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text;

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
          'Search Users',
          style: TextStyle(
            color: Color(0xFFF5F5F5),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search by username...',
                hintStyle: const TextStyle(color: Color(0xFF5C5C5C)),
                prefixIcon:
                    const Icon(Icons.search, color: Color(0xFF5C5C5C)),
                filled: true,
                fillColor: const Color(0xFF1C1C1E),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              ),
              style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 16),
              onChanged: (_) => setState(() {}),
            ),
          ),

          // Results or status
          Expanded(
            child: query.trim().isEmpty
                ? const Center(
                    child: Text(
                      'Type a username to search',
                      style: TextStyle(color: Color(0xFF5C5C5C)),
                    ),
                  )
                : ref.watch(searchResultsProvider(query)).when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF0095F6)),
                      ),
                      error: (err, _) => Center(
                        child: Text(
                          err is ApiException
                              ? err.message
                              : 'Search failed',
                          style: const TextStyle(color: Color(0xFFFF3040)),
                        ),
                      ),
                      data: (results) {
                        if (results.isEmpty) {
                          return const Center(
                            child: Text(
                              'No users found',
                              style: TextStyle(color: Color(0xFF5C5C5C)),
                            ),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.only(top: 8),
                          itemCount: results.length,
                          separatorBuilder: (_, __) => const Divider(
                            color: Color(0xFF1C1C1E),
                            height: 1,
                            indent: 72,
                          ),
                          itemBuilder: (context, index) {
                            final user = results[index];
                            return _UserResultTile(
                              user: user,
                              onSendRequest: () => _sendRequest(user.id),
                            );
                          },
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

class _UserResultTile extends ConsumerWidget {
  final SearchUserResult user;
  final VoidCallback onSendRequest;

  const _UserResultTile({
    required this.user,
    required this.onSendRequest,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actionState = ref.watch(friendActionProvider('send_${user.id}'));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Avatar circle
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFF0095F6),
            child: Text(
              (user.displayName ?? user.username)[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName ?? user.username,
                  style: const TextStyle(
                    color: Color(0xFFF5F5F5),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '@${user.username}',
                  style: const TextStyle(
                    color: Color(0xFFA8A8A8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Action button
          _ActionButton(
            state: actionState,
            onPressed: onSendRequest,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final FriendActionState state;
  final VoidCallback onPressed;

  const _ActionButton({required this.state, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      FriendActionIdle() => GestureDetector(
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF0095F6)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Add Friend',
              style: TextStyle(
                color: Color(0xFF0095F6),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      FriendActionLoading() => const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF0095F6),
          ),
        ),
      FriendActionSuccess() => const Icon(
          Icons.check,
          color: Color(0xFF0095F6),
          size: 22,
        ),
      FriendActionError(:final message) => Tooltip(
          message: message,
          child: GestureDetector(
            onTap: onPressed,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFFF3040)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(
                  color: Color(0xFFFF3040),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
    };
  }
}
