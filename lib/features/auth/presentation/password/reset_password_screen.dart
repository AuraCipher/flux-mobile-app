import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/password_reset_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../../../../shared/widgets/flux_text_field.dart';
import '../../../../shared/widgets/flux_password_requirements.dart';
import '../widgets/flux_button.dart';

class ResetPasswordScreen extends ConsumerWidget {
  const ResetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(passwordResetProvider);
    final notifier = ref.read(passwordResetProvider.notifier);

    if (state.step == PasswordResetStep.success) {
      return _SuccessView(onLogin: () {
        notifier.reset();
        context.goNamed('login');
      });
    }

    return AuthScaffold(
      title: 'Set New Password',
      subtitle: 'Enter the reset token from your email and choose a new password',
      bottomWidget: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextButton(
          onPressed: () => notifier.goBackToEmail(),
          child: const Text('Request new link'),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FluxTextField(
            hint: ' Reset token',
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            enabled: !state.isSubmitting,
            errorText: state.tokenTouched ? state.tokenError : null,
            onChanged: notifier.onTokenChanged,
          ),
          const SizedBox(height: Spacing.lg),

          FluxTextField(
            hint: ' New password',
            obscureText: true,
            textInputAction: TextInputAction.next,
            enabled: !state.isSubmitting,
            errorText: state.passwordTouched ? state.passwordError : null,
            onChanged: notifier.onPasswordChanged,
          ),
          const SizedBox(height: Spacing.sm),
          FluxPasswordRequirements(password: state.password),
          const SizedBox(height: Spacing.md),

          FluxTextField(
            hint: ' Confirm password',
            obscureText: true,
            textInputAction: TextInputAction.done,
            enabled: !state.isSubmitting,
            errorText: state.confirmTouched ? state.confirmError : null,
            onChanged: notifier.onConfirmChanged,
          ),
          const SizedBox(height: Spacing.xl),

          if (state.generalError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                color: FluxColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: FluxColors.error.withValues(alpha: 0.3),
                ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: FluxColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.generalError!,
                        style: const TextStyle(color: FluxColors.error, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          FluxButton(
            label: 'Reset Password',
            isLoading: state.isSubmitting,
            enabled: state.isFormValid && !state.isSubmitting,
            onTap: () => notifier.submitReset(),
          ),
        ],
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final VoidCallback onLogin;
  const _SuccessView({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Password Reset',
      subtitle: 'Your password has been changed successfully',
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 80,
            color: FluxColors.accent,
          ),
          const SizedBox(height: Spacing.xl),
          const Text(
            'Password reset successful!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          const Text(
            'You can now log in with your new password.',
            textAlign: TextAlign.center,
            style: TextStyle(color: FluxColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: Spacing.xl),
          FluxButton(
            label: 'Log in',
            onTap: onLogin,
          ),
        ],
      ),
    );
  }
}
