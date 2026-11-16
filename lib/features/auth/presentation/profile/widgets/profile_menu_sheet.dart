import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import '../../../../../shared/widgets/flux_avatar.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/auth_state.dart';
import '../../../providers/profile_provider.dart';

/// Opens the profile action sheet — the home for the account actions that
/// used to live on the removed intermediate profile screens (Task 03 §3A
/// "menu" action). Only composition changed; the actions themselves are
/// the existing ones:
///   • Change Password → the existing change-password screen
///   • Delete Account  → the existing confirmation dialog + provider flow
///   • Log out         → the existing AuthNotifier.logout()
void showProfileMenuSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: FluxColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radius.modal),
    ),
    builder: (_) => const ProfileMenuSheet(),
  );
}

class ProfileMenuSheet extends ConsumerWidget {
  const ProfileMenuSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider).valueOrNull;
    final authenticated = auth is AuthStateAuthenticated ? auth : null;
    final profile = ref.watch(profileProvider).profile;
    final displayName =
        profile?.displayName ?? authenticated?.displayName ?? '—';
    final username = profile?.username ?? authenticated?.username ?? '—';
    final email = profile?.email ?? authenticated?.email ?? '';
    final avatarUrl = profile?.avatarUrl ?? authenticated?.avatarUrl;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: Spacing.sm),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: FluxColors.borderDark,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.screenPadding,
            ),
            child: Row(
              children: [
                FluxAvatar(
                  imageUrl: avatarUrl,
                  fallbackLetter: username,
                  size: 44,
                  isGradient: false,
                  showRing: false,
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: FluxColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        email.isEmpty ? '@$username' : email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: FluxColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.sm),
          const Divider(
            height: 1,
            thickness: 0.5,
            color: FluxColors.borderDark,
          ),
          _MenuAction(
            icon: Icons.lock_outline,
            label: 'Change Password',
            onTap: () {
              Navigator.of(context).pop();
              context.pushNamed('changePassword');
            },
          ),
          _MenuAction(
            icon: Icons.delete_outline,
            label: 'Delete Account',
            isDestructive: true,
            onTap: () {
              Navigator.of(context).pop();
              _showDeleteDialog(context);
            },
          ),
          _MenuAction(
            icon: Icons.logout,
            label: 'Log out',
            isDestructive: true,
            onTap: () {
              Navigator.of(context).pop();
              ref.read(authStateProvider.notifier).logout();
            },
          ),
          const SizedBox(height: Spacing.sm),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const DeleteAccountDialog(),
    );
  }
}

class _MenuAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDestructive;
  final VoidCallback onTap;

  const _MenuAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? FluxColors.error : FluxColors.textPrimary;
    return ListTile(
      leading: Icon(icon, color: color, size: 24),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

/// Account-deletion confirmation — unchanged from the previous profile
/// screen (same provider flow, same 7-day recovery note).
class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    // deleteAccount reports failures through its return value (it also
    // signs the user out on success), so surface it here.
    final error = await ref
        .read(profileProvider.notifier)
        .deleteAccount(_passwordController.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _submitting = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: FluxColors.surface,
      title: const Text(
        'Delete Account',
        style: TextStyle(color: FluxColors.textPrimary, fontSize: 18),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This will deactivate your account. You have 7 days to recover it.\n\nEnter your password to confirm:',
            style: TextStyle(
              fontSize: 14,
              color: FluxColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: Spacing.md),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(
              hintText: 'Password',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radius.input),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: Spacing.sm),
            Text(
              _error!,
              style: const TextStyle(color: FluxColors.error, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: FluxColors.textSecondary),
          ),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: FluxColors.error),
          child: _submitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: FluxColors.white,
                  ),
                )
              : const Text('Delete'),
        ),
      ],
    );
  }
}
