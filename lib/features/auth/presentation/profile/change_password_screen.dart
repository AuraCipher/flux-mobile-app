import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/profile_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/flux_button.dart';

class ChangePasswordScreen extends ConsumerWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: FluxColors.borderDark),
    );

    return AuthScaffold(
      title: 'Change Password',
      subtitle: 'Enter your current password and a new one',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: currentCtrl,
            obscureText: true,
            decoration: InputDecoration(
              hintText: ' Current password',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => notifier.clearError(),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: newCtrl,
            obscureText: true,
            decoration: InputDecoration(
              hintText: ' New password',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => notifier.clearError(),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: confirmCtrl,
            obscureText: true,
            decoration: InputDecoration(
              hintText: ' Confirm new password',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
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
            label: 'Update Password',
            isLoading: state.isUpdating,
            onTap: () async {
              if (currentCtrl.text.isEmpty || newCtrl.text.isEmpty) return;
              if (newCtrl.text != confirmCtrl.text) return;
              final error = await notifier.changePassword(
                currentCtrl.text,
                newCtrl.text,
              );
              if (error == null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password changed successfully')),
                );
                context.pop();
              }
            },
          ),
        ],
      ),
    );
  }
}
