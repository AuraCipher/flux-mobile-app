import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';

// ─── User search result ───────────────────────────────────────────────────────

class UserSearchResult {
  final String id;
  final String username;
  final String? displayName;
  final String? avatarUrl;

  const UserSearchResult({
    required this.id,
    required this.username,
    this.displayName,
    this.avatarUrl,
  });

  factory UserSearchResult.fromJson(Map<String, dynamic> j) {
    return UserSearchResult(
      id: j['id'] as String,
      username: j['username'] as String? ?? '',
      displayName: j['display_name'] as String? ?? j['displayName'] as String?,
      avatarUrl: j['avatar_url'] as String? ?? j['avatarUrl'] as String?,
    );
  }

  String get displayOrUsername => displayName ?? username;
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final _userSearchQueryProvider = StateProvider<String>((ref) => '');

final _userSearchResultsProvider =
    FutureProvider.family<List<UserSearchResult>, String>((ref, query) async {
  if (query.trim().length < 2) return [];
  final dio = ref.watch(dioProvider);
  final res = await dio.get('/api/users/search', queryParameters: {'q': query.trim()});
  final body = res.data as Map<String, dynamic>;
  if (body['success'] == true) {
    final list = body['data'] as List<dynamic>;
    return list.map((e) => UserSearchResult.fromJson(e as Map<String, dynamic>)).toList();
  }
  return [];
});

// ─── Screen ───────────────────────────────────────────────────────────────────

class GroupInviteScreen extends ConsumerStatefulWidget {
  final String groupId;
  final String groupName;
  /// IDs already in the group — filtered out from search results
  final Set<String> existingMemberIds;

  const GroupInviteScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.existingMemberIds,
  });

  @override
  ConsumerState<GroupInviteScreen> createState() => _GroupInviteScreenState();
}

class _GroupInviteScreenState extends ConsumerState<GroupInviteScreen> {
  final _searchCtrl = TextEditingController();
  final Set<String> _pendingInvites = {}; // userIds currently being invited
  final Set<String> _invited = {};        // successfully invited this session

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _invite(UserSearchResult user) async {
    if (_pendingInvites.contains(user.id) || _invited.contains(user.id)) return;
    setState(() => _pendingInvites.add(user.id));

    try {
      final dio = ref.read(dioProvider);
      final res = await dio.post(
        '/api/groups/${widget.groupId}/invite',
        data: {'userId': user.id},
      );
      final body = res.data as Map<String, dynamic>;
      if (body['success'] == true) {
        setState(() => _invited.add(user.id));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${user.displayOrUsername} invited!'),
              backgroundColor: const Color(0xFF00C48C),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        _showError(body['error'] as String? ?? 'Failed to invite');
      }
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['error'] as String? ?? 'Failed to invite';
      _showError(msg);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _pendingInvites.remove(user.id));
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFFFF3040),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(_userSearchQueryProvider);
    final resultsAsync = ref.watch(_userSearchResultsProvider(query));

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF5F5F5)),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Invite People',
              style: TextStyle(
                color: Color(0xFFF5F5F5),
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              widget.groupName,
              style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 12),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Search by username...',
                  hintStyle: TextStyle(color: Color(0xFF5C5C5C)),
                  prefixIcon: Icon(Icons.search, color: Color(0xFF5C5C5C), size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                ),
                onChanged: (v) {
                  ref.read(_userSearchQueryProvider.notifier).state = v;
                },
              ),
            ),
          ),

          // Results
          Expanded(
            child: _buildResults(query, resultsAsync),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    String query,
    AsyncValue<List<UserSearchResult>> resultsAsync,
  ) {
    if (query.trim().length < 2) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_search, color: Color(0xFF333333), size: 56),
            SizedBox(height: 12),
            Text(
              'Type at least 2 characters\nto search for users',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 14),
            ),
          ],
        ),
      );
    }

    return resultsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: Color(0xFF0095F6), strokeWidth: 2),
      ),
      error: (e, _) => Center(
        child: Text(e.toString(), style: const TextStyle(color: Color(0xFF5C5C5C))),
      ),
      data: (users) {
        // Filter out existing members
        final filtered = users
            .where((u) => !widget.existingMemberIds.contains(u.id))
            .toList();

        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_off, color: Color(0xFF333333), size: 48),
                const SizedBox(height: 12),
                Text(
                  query.trim().isEmpty ? '' : 'No users found for "$query"',
                  style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 14),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: filtered.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, color: Color(0xFF1C1C1C), indent: 72),
          itemBuilder: (context, i) {
            final user = filtered[i];
            final isInvited = _invited.contains(user.id);
            final isPending = _pendingInvites.contains(user.id);

            return ListTile(
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFF1A1A1A),
                backgroundImage:
                    user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
                child: user.avatarUrl == null
                    ? Text(
                        user.displayOrUsername[0].toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF0095F6),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      )
                    : null,
              ),
              title: Text(
                user.displayOrUsername,
                style: const TextStyle(
                  color: Color(0xFFF5F5F5),
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                ),
              ),
              subtitle: Text(
                '@${user.username}',
                style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 13),
              ),
              trailing: _InviteButton(
                isInvited: isInvited,
                isPending: isPending,
                onTap: () => _invite(user),
              ),
            );
          },
        );
      },
    );
  }
}

class _InviteButton extends StatelessWidget {
  final bool isInvited;
  final bool isPending;
  final VoidCallback onTap;

  const _InviteButton({
    required this.isInvited,
    required this.isPending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isPending) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Color(0xFF0095F6),
        ),
      );
    }
    if (isInvited) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF00C48C).withAlpha(20),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF00C48C).withAlpha(80)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check, color: Color(0xFF00C48C), size: 14),
            SizedBox(width: 4),
            Text(
              'Invited',
              style: TextStyle(
                color: Color(0xFF00C48C),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF0095F6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Invite',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
