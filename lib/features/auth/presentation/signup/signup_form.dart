import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/signup_provider.dart';
import '../../../../shared/widgets/flux_text_field.dart';
import '../../../../shared/widgets/flux_password_requirements.dart';
import '../widgets/flux_button.dart';

class SignupForm extends ConsumerWidget {
  const SignupForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(signupProvider);
    final notifier = ref.read(signupProvider.notifier);
    final theme = Theme.of(context);

    return Form(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Email field
          FluxTextField(
            hint: ' Email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !state.isSubmitting,
            errorText: state.emailTouched ? state.emailError : null,
            onChanged: notifier.onEmailChanged,
          ),
          const SizedBox(height: Spacing.lg),

          // Username field
          FluxTextField(
            hint: ' Username',
            textInputAction: TextInputAction.next,
            enabled: !state.isSubmitting,
            errorText: state.usernameTouched ? state.usernameError : null,
            onChanged: notifier.onUsernameChanged,
          ),
          const SizedBox(height: Spacing.lg),

          // Password field (matches login form style)
          FluxTextField(
            hint: ' Password',
            obscureText: true,
            textInputAction: TextInputAction.next,
            enabled: !state.isSubmitting,
            errorText: state.passwordTouched ? state.passwordError : null,
            onChanged: notifier.onPasswordChanged,
          ),
          const SizedBox(height: Spacing.sm),
          FluxPasswordRequirements(password: state.password),
          const SizedBox(height: Spacing.md),

          // Confirm-password field
          FluxTextField(
            hint: ' Confirm password',
            obscureText: true,
            textInputAction: TextInputAction.done,
            enabled: !state.isSubmitting,
            errorText: state.confirmTouched ? state.confirmError : null,
            onChanged: notifier.onConfirmChanged,
          ),
          const SizedBox(height: Spacing.md),

          // Thin divider line
          const Divider(thickness: 0.5, color: FluxColors.borderDark),
          const SizedBox(height: Spacing.xl),

          // General error banner
          if (state.generalError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.generalError!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Submit button
          FluxButton(
            label: 'Create Account',
            isLoading: state.isSubmitting,
            enabled: state.isFormValid && !state.isSubmitting,
            onTap: () async {
              final success = await notifier.submit();
              if (success && context.mounted) {
                context.pushNamed('verifyPrompt', extra: state.email);
                notifier.reset();
              }
            },
          ),
        ],
      ),
    );
  }
}
