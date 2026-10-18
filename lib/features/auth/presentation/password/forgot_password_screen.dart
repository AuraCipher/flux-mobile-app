import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/password_reset_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../../../../shared/widgets/flux_text_field.dart';
import '../widgets/flux_button.dart';

class ForgotPasswordScreen extends ConsumerWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(passwordResetProvider);
    final notifier = ref.read(passwordResetProvider.notifier);

    return AuthScaffold(
      title: 'Reset Password',
      subtitle: state.step == PasswordResetStep.sent
          ? 'Check your email'
          : 'Enter your email to receive a reset link',
      bottomWidget: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextButton(
          onPressed: () => context.goNamed('login'),
          child: const Text('Back to Login'),
        ),
      ),
      child: state.step == PasswordResetStep.sent
          ? _SentState(email: state.email)
          : _EmailForm(state: state, notifier: notifier),
    );
  }
}

class _EmailForm extends StatelessWidget {
  final PasswordResetState state;
  final PasswordResetNotifier notifier;

  const _EmailForm({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FluxTextField(
          hint: ' Email',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          enabled: !state.isSubmitting,
          errorText: state.emailTouched ? state.emailError : null,
          onChanged: notifier.onEmailChanged,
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
          label: 'Send Reset Link',
          isLoading: state.isSubmitting,
          enabled: state.email.isNotEmpty &&
              !state.isSubmitting &&
              state.emailError == null,
          onTap: () => notifier.submitEmail(),
        ),
      ],
    );
  }
}

class _SentState extends StatelessWidget {
  final String email;

  const _SentState({required this.email});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.mark_email_unread_outlined,
          size: 64,
          color: FluxColors.accent,
        ),
        const SizedBox(height: Spacing.xl),
        const Text(
          'Email sent!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: FluxColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Spacing.sm),
        const Text(
          'If an account exists for',
          textAlign: TextAlign.center,
          style: TextStyle(color: FluxColors.textSecondary, fontSize: 14),
        ),
        Text(
          email,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: FluxColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Spacing.sm),
        const Text(
          'you will receive a password reset link shortly.',
          textAlign: TextAlign.center,
          style: TextStyle(color: FluxColors.textSecondary, fontSize: 14),
        ),
      ],
    );
  }
}
