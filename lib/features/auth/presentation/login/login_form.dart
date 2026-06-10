import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/login_provider.dart';
import '../widgets/flux_text_field.dart';
import '../widgets/flux_button.dart';

class LoginForm extends ConsumerWidget {
  const LoginForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state    = ref.watch(loginProvider);
    final notifier = ref.read(loginProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Username field
        FluxTextField(
          hint: ' Username',
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          enabled: !state.isSubmitting,
          errorText: state.loginTouched ? state.loginError : null,
          onChanged: notifier.onLoginChanged,
          autofocus: true,
        ),
        const SizedBox(height: Spacing.lg),

        // Password field
        FluxTextField(
          hint: ' Password',
          obscureText: true,
          textInputAction: TextInputAction.done,
          enabled: !state.isSubmitting,
          errorText: state.passwordTouched ? state.passwordError : null,
          onChanged: notifier.onPasswordChanged,
          onSubmitted: (_) => _submit(notifier, state, context),
        ),
        const SizedBox(height: Spacing.xl),

        // Error banner
        if (state.generalError != null) ...[
          _ErrorBanner(message: state.generalError!),
          const SizedBox(height: Spacing.md),
        ],

        // Sign in button — Instagram blue filled
        FluxButton(
          label: 'Log in',
          isLoading: state.isSubmitting,
          enabled: state.isFormValid && !state.isSubmitting,
          onTap: () => _submit(notifier, state, context),
        ),
        // TODO: Uncomment when forgot-password screen is built (Phase 16)
        // const SizedBox(height: Spacing.md),
        // Center(
        //   child: TextButton(
        //     onPressed: () {
        //       HapticFeedback.lightImpact();
        //       context.goNamed('forgotPassword');
        //     },
        //     child: const Text(
        //       'Forgot password?',
        //       style: TextStyle(
        //         color: FluxColors.textSecondary,
        //         fontSize: 13,
        //         fontWeight: FontWeight.w400,
        //       ),
        //     ),
        //   ),
        // ),
      ],
    );
  }

  void _submit(notifier, state, BuildContext context) {
    if (state.isFormValid && !state.isSubmitting) {
      HapticFeedback.lightImpact();
      notifier.submit();
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FluxColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: FluxColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: FluxColors.error, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: FluxColors.error,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}