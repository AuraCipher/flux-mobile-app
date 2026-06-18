import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/colors.dart';
import '../../../app/spacing.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/auth_state.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final user = authState.valueOrNull is AuthStateAuthenticated
        ? (authState.valueOrNull as AuthStateAuthenticated)
        : null;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.account_circle_outlined, size: 80, color: FluxColors.accent),
          const SizedBox(height: Spacing.md),
          Text(
            user.displayName ?? user.username,
            style: const TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '@${user.username}',
            style: const TextStyle(color: FluxColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            user.email,
            style: const TextStyle(color: FluxColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: Spacing.xl),
          GestureDetector(
            onTap: () => context.pushNamed('profile'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1C),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: FluxColors.borderDark),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_outlined, color: FluxColors.accent, size: 20),
                  SizedBox(width: 8),
                  Text('Profile Settings', style: TextStyle(color: FluxColors.accent, fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => ref.read(authStateProvider.notifier).logout(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1C),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: FluxColors.borderDark),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout, color: FluxColors.error, size: 20),
                  SizedBox(width: 8),
                  Text('Log out', style: TextStyle(color: FluxColors.error, fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
