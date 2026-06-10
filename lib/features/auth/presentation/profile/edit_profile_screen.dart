import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/profile_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/flux_button.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);
    final profile = state.profile;

    if (profile == null) {
      return const AuthScaffold(
        title: 'Edit Profile',
        child: Center(child: Text('No profile data')),
      );
    }

    final displayNameCtrl = TextEditingController(text: profile.displayName ?? '');
    final usernameCtrl = TextEditingController(text: profile.username);
    final bioCtrl = TextEditingController(text: profile.bio ?? '');
    final avatarCtrl = TextEditingController(text: profile.avatarUrl ?? '');

    final inputBorder = OutlineInputBorder(borderRadius: BorderRadius.circular(6));

    return AuthScaffold(
      title: 'Edit Profile',
      subtitle: 'Update your profile information',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: displayNameCtrl,
            decoration: InputDecoration(
              hintText: ' Display name',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder.copyWith(borderSide: const BorderSide(color: FluxColors.borderDark)),
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => notifier.clearError(),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: usernameCtrl,
            decoration: InputDecoration(
              hintText: ' Username',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder.copyWith(borderSide: const BorderSide(color: FluxColors.borderDark)),
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => notifier.clearError(),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: bioCtrl,
            decoration: InputDecoration(
              hintText: ' Bio',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder.copyWith(borderSide: const BorderSide(color: FluxColors.borderDark)),
            ),
            textInputAction: TextInputAction.next,
            maxLines: 3,
            onChanged: (_) => notifier.clearError(),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: avatarCtrl,
            decoration: InputDecoration(
              hintText: ' Avatar URL',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder.copyWith(borderSide: const BorderSide(color: FluxColors.borderDark)),
            ),
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onChanged: (_) => notifier.clearError(),
          ),
          const SizedBox(height: Spacing.xl),

          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(state.error!,
                  style: const TextStyle(color: FluxColors.error, fontSize: 13),
                  textAlign: TextAlign.center),
            ),

          FluxButton(
            label: 'Save Changes',
            isLoading: state.isUpdating,
            onTap: () async {
              final ok = await notifier.updateProfile(
                displayName: displayNameCtrl.text,
                username: usernameCtrl.text,
                bio: bioCtrl.text,
                avatarUrl: avatarCtrl.text,
              );
              if (ok && context.mounted) context.pop();
            },
          ),
        ],
      ),
    );
  }
}
