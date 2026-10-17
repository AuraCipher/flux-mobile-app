import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../services/group_api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/auth_state.dart';
import '../../chat/providers/chat_providers.dart';

class GroupInfoScreen extends ConsumerWidget {
  final String groupId;

  const GroupInfoScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupAsync = ref.watch(groupDetailProvider(groupId));
    final authState = ref.watch(authStateProvider).valueOrNull;
    final myUserId = (authState as AuthStateAuthenticated?)?.userId ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Group Info', style: TextStyle(color: Color(0xFFF5F5F5))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF5F5F5)),
          onPressed: () => context.pop(),
        ),
        actions: [
          groupAsync.whenOrNull(
            data: (group) => group.canManage
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Invite people button
                      IconButton(
                        icon: const Icon(Icons.person_add_outlined, color: Color(0xFF0095F6)),
                        tooltip: 'Invite People',
                        onPressed: () => context.pushNamed(
                          'groupInvite',
                          pathParameters: {'id': groupId},
                          extra: {
                            'groupName': group.name,
                            'existingMemberIds':
                                group.members.map((m) => m.userId).toSet(),
                          },
                        ),
                      ),
                      // Edit button
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Color(0xFFF5F5F5)),
                        onPressed: () => _showEditGroupDialog(context, ref, group),
                      ),
                    ],
                  )
                : null,
          ) ??
              const SizedBox.shrink(),
        ],
      ),
      body: groupAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF0095F6))),
        error: (e, _) => Center(
          child: Text(e.toString(), style: const TextStyle(color: Color(0xFF5C5C5C))),
        ),
        data: (group) => SingleChildScrollView(
          child: Column(
            children: [
              // Group header
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: const Color(0xFF1A1A1A),
                      backgroundImage: group.avatarUrl != null
                          ? NetworkImage(group.avatarUrl!)
                          : null,
                      child: group.avatarUrl == null
                          ? const Icon(Icons.group, color: Color(0xFF5C5C5C), size: 40)
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      group.name,
                      style: const TextStyle(
                        color: Color(0xFFF5F5F5),
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (group.description != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        group.description!,
                        style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${group.members.length} members',
                        style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

              // Settings (owner/admin only)
              if (group.canManage) ...[
                const _SectionHeader('Settings'),
                _SettingsTile(
                  icon: Icons.message_outlined,
                  title: 'Message Mode',
                  subtitle: group.messageMode == 'everyone'
                      ? 'Everyone can send messages'
                      : 'Only admins can send messages',
                  trailing: Switch(
                    value: group.messageMode == 'admin_only',
                    onChanged: (_) => ref.read(groupDetailProvider(groupId).notifier).toggleMessageMode(),
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF0095F6),
                  ),
                ),
              ],

              // Members list
              _SectionHeader('Members (${group.members.length})'),
              ...group.members.map((member) => _MemberTile(
                    member: member,
                    isMe: member.userId == myUserId,
                    myRole: group.myRole,
                    isOwner: group.isOwner,
                    groupId: groupId,
                    conversationId: group.conversationId,
                    onKick: group.canManage && member.userId != myUserId
                        ? () => _confirmKick(context, ref, member)
                        : null,
                    onRoleChange: group.isOwner && member.userId != myUserId
                        ? () => _showRoleDialog(context, ref, member)
                        : null,
                  )),

              const SizedBox(height: 24),

              // Leave / Delete
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: group.isOwner
                    ? OutlinedButton.icon(
                        onPressed: () => _confirmDeleteGroup(context, ref, group),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFF3040)),
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.delete_outline, color: Color(0xFFFF3040)),
                        label: const Text('Delete Group',
                            style: TextStyle(color: Color(0xFFFF3040))),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => _confirmLeaveGroup(context, ref, group),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFF3040)),
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.exit_to_app, color: Color(0xFFFF3040)),
                        label: const Text('Leave Group',
                            style: TextStyle(color: Color(0xFFFF3040))),
                      ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditGroupDialog(BuildContext context, WidgetRef ref, GroupDetail group) {
    final nameCtrl = TextEditingController(text: group.name);
    final descCtrl = TextEditingController(text: group.description ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 20, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit Group', style: TextStyle(color: Color(0xFFF5F5F5), fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            _buildTextField(nameCtrl, 'Group name'),
            const SizedBox(height: 12),
            _buildTextField(descCtrl, 'Description (optional)'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await ref.read(groupApiServiceProvider).updateGroup(
                    groupId,
                    name: nameCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                  );
                  ref.invalidate(groupDetailProvider(groupId));
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0095F6)),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Color(0xFFF5F5F5)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF5C5C5C)),
        filled: true,
        fillColor: const Color(0xFF0D0D0D),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF333333)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF333333)),
        ),
      ),
    );
  }

  void _confirmKick(BuildContext context, WidgetRef ref, GroupMember member) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Remove Member', style: TextStyle(color: Color(0xFFF5F5F5))),
        content: Text(
          'Remove @${member.username} from the group?',
          style: const TextStyle(color: Color(0xFFA8A8A8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF5C5C5C))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(groupDetailProvider(groupId).notifier).kickMember(member.userId);
            },
            child: const Text('Remove', style: TextStyle(color: Color(0xFFFF3040))),
          ),
        ],
      ),
    );
  }

  void _showRoleDialog(BuildContext context, WidgetRef ref, GroupMember member) {
    final isAdmin = member.role == 'admin';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text('@${member.username}', style: const TextStyle(color: Color(0xFFF5F5F5))),
        content: Text(
          isAdmin ? 'Demote to member?' : 'Promote to admin?',
          style: const TextStyle(color: Color(0xFFA8A8A8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF5C5C5C))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(groupDetailProvider(groupId).notifier).changeMemberRole(
                    member.userId,
                    isAdmin ? 'member' : 'admin',
                  );
            },
            child: Text(isAdmin ? 'Demote' : 'Promote',
                style: const TextStyle(color: Color(0xFF0095F6))),
          ),
        ],
      ),
    );
  }

  void _confirmLeaveGroup(BuildContext context, WidgetRef ref, GroupDetail group) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Leave Group', style: TextStyle(color: Color(0xFFF5F5F5))),
        content: Text(
          'Leave "${group.name}"?',
          style: const TextStyle(color: Color(0xFFA8A8A8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF5C5C5C))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(groupApiServiceProvider).leaveGroup(groupId);
              ref.invalidate(conversationsProvider);
              if (context.mounted) context.go('/shell');
            },
            child: const Text('Leave', style: TextStyle(color: Color(0xFFFF3040))),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteGroup(BuildContext context, WidgetRef ref, GroupDetail group) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Delete Group', style: TextStyle(color: Color(0xFFFF3040))),
        content: Text(
          'Permanently delete "${group.name}"? This cannot be undone.',
          style: const TextStyle(color: Color(0xFFA8A8A8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF5C5C5C))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(groupApiServiceProvider).deleteGroup(groupId);
              ref.invalidate(conversationsProvider);
              if (context.mounted) context.go('/shell');
            },
            child: const Text('Delete', style: TextStyle(color: Color(0xFFFF3040))),
          ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final GroupMember member;
  final bool isMe;
  final String myRole;
  final bool isOwner;
  final String groupId;
  final String conversationId;
  final VoidCallback? onKick;
  final VoidCallback? onRoleChange;

  const _MemberTile({
    required this.member,
    required this.isMe,
    required this.myRole,
    required this.isOwner,
    required this.groupId,
    required this.conversationId,
    this.onKick,
    this.onRoleChange,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFF1A1A1A),
        backgroundImage: member.avatarUrl != null ? NetworkImage(member.avatarUrl!) : null,
        child: member.avatarUrl == null
            ? const Icon(Icons.person, color: Color(0xFF5C5C5C))
            : null,
      ),
      title: Row(
        children: [
          Text(
            member.displayOrUsername,
            style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 15),
          ),
          if (isMe)
            const Text(' (you)', style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 13)),
        ],
      ),
      subtitle: Text(
        '@${member.username}',
        style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (member.role == 'owner')
            const _RoleBadge(label: 'Owner', color: Color(0xFFFFD700))
          else if (member.role == 'admin')
            const _RoleBadge(label: 'Admin', color: Color(0xFF0095F6)),
          if (!isMe && (onKick != null || onRoleChange != null))
            PopupMenuButton<String>(
              color: const Color(0xFF1A1A1A),
              icon: const Icon(Icons.more_vert, color: Color(0xFF5C5C5C)),
              onSelected: (value) {
                if (value == 'kick' && onKick != null) onKick!();
                if (value == 'role' && onRoleChange != null) onRoleChange!();
              },
              itemBuilder: (_) => [
                if (onRoleChange != null)
                  PopupMenuItem(
                    value: 'role',
                    child: Text(
                      member.role == 'admin' ? 'Demote to Member' : 'Promote to Admin',
                      style: const TextStyle(color: Color(0xFFF5F5F5)),
                    ),
                  ),
                if (onKick != null)
                  const PopupMenuItem(
                    value: 'kick',
                    child: Text('Remove from Group',
                        style: TextStyle(color: Color(0xFFFF3040))),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _RoleBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF5C5C5C),
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF0095F6)),
      title: Text(title, style: const TextStyle(color: Color(0xFFF5F5F5))),
      subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 12)),
      trailing: trailing,
    );
  }
}
