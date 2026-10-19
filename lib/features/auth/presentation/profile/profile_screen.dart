import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/profile_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/flux_button.dart';
import '../../../../shared/widgets/flux_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Load profile on mount
    Future.microtask(() => ref.read(profileProvider.notifier).loadProfile());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);

    if (state.isLoading) {
      return const AuthScaffold(
        title: 'Profile',
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null && state.profile == null) {
      return AuthScaffold(
        title: 'Profile',
        child: Column(
          children: [
            Text(state.error!, textAlign: TextAlign.center,
                style: const TextStyle(color: FluxColors.error)),
            const SizedBox(height: Spacing.md),
            FluxButton(
              label: 'Retry',
              onTap: () => notifier.loadProfile(),
            ),
          ],
        ),
      );
    }

    final profile = state.profile!;

    return AuthScaffold(
      title: 'Profile',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          FluxAvatar(
            imageUrl: profile.avatarUrl,
            fallbackLetter: profile.username,
            size: 88,
            isGradient: false,
            showRing: false,
            fallbackColor: FluxColors.accent,
            fallbackTextColor: FluxColors.white,
          ),
          const SizedBox(height: Spacing.md),
          Text(
            profile.displayName ?? profile.username,
            style: const TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '@${profile.username}',
            style: const TextStyle(
              color: FluxColors.textSecondary,
              fontSize: 14,
            ),
          ),
          if (profile.bio != null && profile.bio!.isNotEmpty) ...[
            const SizedBox(height: Spacing.sm),
            Text(
              profile.bio!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: FluxColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            profile.email,
            style: const TextStyle(
              color: FluxColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(thickness: 0.5, color: FluxColors.borderDark),

          // Actions
          _ActionRow(
            icon: Icons.edit_outlined,
            label: 'Edit Profile',
            onTap: () => context.pushNamed('editProfile'),
          ),
          _ActionRow(
            icon: Icons.lock_outline,
            label: 'Change Password',
            onTap: () => context.pushNamed('changePassword'),
          ),
          _ActionRow(
            icon: Icons.people_outline,
            label: 'Friends',
            onTap: () => context.pushNamed('friends'),
          ),
          _ActionRow(
            icon: Icons.delete_outline,
            label: 'Delete Account',
            isDestructive: true,
            onTap: () => _showDeleteDialog(context, ref),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => const ProviderScope(
        overrides: [],
        child: _DeleteAccountDialog(),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? FluxColors.error : FluxColors.textPrimary;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      trailing: const Icon(Icons.chevron_right, color: FluxColors.textSecondary),
      onTap: onTap,
    );
  }
}

class _DeleteAccountDialog extends ConsumerWidget {
  const _DeleteAccountDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    final state = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);

    return AlertDialog(
      title: const Text('Delete Account'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This will deactivate your account. You have 7 days to recover it.\n\nEnter your password to confirm:',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            obscureText: true,
            decoration: InputDecoration(
              hintText: 'Password',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          if (state.error != null) ...[
            const SizedBox(height: 8),
            Text(state.error!, style: const TextStyle(color: FluxColors.error, fontSize: 13)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: state.isUpdating
              ? null
              : () async {
                  final error = await notifier.deleteAccount(controller.text);
                  if (error == null && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
          style: FilledButton.styleFrom(backgroundColor: FluxColors.error),
          child: state.isUpdating
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Delete'),
        ),
      ],
    );
  }
}
