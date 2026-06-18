import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/friend_providers.dart';
import '../services/friend_api_service.dart';
import '../../../core/network/api_exception.dart';

class SearchUsersScreen extends ConsumerStatefulWidget {
  final bool embeddedInTab;

  const SearchUsersScreen({super.key, this.embeddedInTab = false});

  @override
  ConsumerState<SearchUsersScreen> createState() => _SearchUsersScreenState();
}

class _SearchUsersScreenState extends ConsumerState<SearchUsersScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _handleUserAction(SearchUserResult user) async {
    final actionId = 'action_${user.id}';
    ref.read(friendActionProvider(actionId).notifier).state =
        const FriendActionLoading();

    try {
      if (user.requestStatus == 'received' && user.pendingRequestId != null) {
        await ref.read(friendApiServiceProvider).acceptRequest(user.pendingRequestId!);
      } else {
        await ref.read(friendApiServiceProvider).sendRequest(user.id);
      }
      ref.read(friendActionProvider(actionId).notifier).state =
          const FriendActionSuccess();
    } catch (e) {
      final msg = e is ApiException ? e.message : 'Action failed';
      ref.read(friendActionProvider(actionId).notifier).state =
          FriendActionError(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _debouncedQuery;

    // Content: search bar + results
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            controller: _searchController,
            autofocus: !widget.embeddedInTab,
            decoration: InputDecoration(
              hintText: 'Search by username...',
              hintStyle: const TextStyle(color: Color(0xFF5C5C5C)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF5C5C5C)),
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
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 350), () {
                if (mounted) {
                  setState(() => _debouncedQuery = value);
                }
              });
            },
          ),
        ),
        Expanded(child: _buildResults(query)),
      ],
    );

    if (widget.embeddedInTab) {
      return Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: content,
      );
    }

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
      body: content,
    );
  }

  Widget _buildResults(String query) {
    if (query.trim().isEmpty) {
      return const Center(
        child: Text(
          'Type a username to search',
          style: TextStyle(color: Color(0xFF5C5C5C)),
        ),
      );
    }

    return ref.watch(searchResultsProvider(query)).when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: Color(0xFF0095F6)),
      ),
      error: (err, _) => Center(
        child: Text(
          err is ApiException ? err.message : 'Search failed',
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
              onAction: () => _handleUserAction(user),
            );
          },
        );
      },
    );
  }
}

class _UserResultTile extends ConsumerWidget {
  final SearchUserResult user;
  final VoidCallback onAction;

  const _UserResultTile({
    required this.user,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actionState = ref.watch(friendActionProvider('action_${user.id}'));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22, backgroundColor: const Color(0xFF0095F6),
            child: Text(
              (user.displayName ?? user.username)[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.displayName ?? user.username,
                  style: const TextStyle(color: Color(0xFFF5F5F5), fontWeight: FontWeight.w600, fontSize: 14)),
                Text('@${user.username}',
                  style: const TextStyle(color: Color(0xFFA8A8A8), fontSize: 12)),
              ],
            ),
          ),
          _SearchActionButton(
            state: actionState,
            requestStatus: user.requestStatus,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _SearchActionButton extends StatelessWidget {
  final FriendActionState state;
  final String? requestStatus;
  final VoidCallback onPressed;

  const _SearchActionButton({
    required this.state,
    required this.requestStatus,
    required this.onPressed,
  });

  String get _label {
    if (requestStatus == 'sent') return 'Pending';
    if (requestStatus == 'received') return 'Follow back';
    return 'Add friend';
  }

  Color get _color {
    if (requestStatus == 'sent') return const Color(0xFFA8A8A8);
    if (requestStatus == 'received') return const Color(0xFF0095F6);
    return const Color(0xFF0095F6);
  }

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      FriendActionIdle() => GestureDetector(
          onTap: requestStatus == 'sent' ? null : onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: _color),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(_label,
              style: TextStyle(color: _color, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ),
      FriendActionLoading() => const SizedBox(
          width: 20, height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0095F6)),
        ),
      FriendActionSuccess() => const Icon(Icons.check, color: Color(0xFF0095F6), size: 22),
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
              child: const Text('Retry',
                style: TextStyle(color: Color(0xFFFF3040), fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
    };
  }
}
