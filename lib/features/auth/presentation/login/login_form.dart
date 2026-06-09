import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/login_provider.dart';
import '../widgets/password_field.dart';

class LoginForm extends ConsumerWidget {
  const LoginForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(loginProvider);
    final notifier = ref.read(loginProvider.notifier);
    final theme = Theme.of(context);

    return Form(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Login field (email or username)
          TextField(
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enabled: !state.isSubmitting,
            decoration: InputDecoration(
              labelText: 'Email or username',
              hintText: 'you@example.com',
              prefixIcon: const Icon(Icons.person_outline),
              errorText: state.loginTouched ? state.loginError : null,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: notifier.onLoginChanged,
          ),
          const SizedBox(height: 16),

          // Password field
          PasswordField(
            label: 'Password',
            errorText: state.passwordTouched ? state.passwordError : null,
            onChanged: notifier.onPasswordChanged,
          ),
          const SizedBox(height: 4),

          // Forgot password
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.goNamed('forgotPassword'),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: 8),

          // Remember Me
          CheckboxListTile(
            value: state.rememberMe,
            onChanged: state.isSubmitting
                ? null
                : (value) => notifier.onRememberMeChanged(value ?? false),
            title: const Text('Remember me'),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
          const SizedBox(height: 16),

          // General error banner
          if (state.generalError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: state.verificationRequired
                      ? theme.colorScheme.secondaryContainer
                      : theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.verificationRequired
                              ? Icons.info_outline
                              : Icons.error_outline,
                          color: state.verificationRequired
                              ? theme.colorScheme.onSecondaryContainer
                              : theme.colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.generalError!,
                            style: TextStyle(
                              color: state.verificationRequired
                                  ? theme.colorScheme.onSecondaryContainer
                                  : theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (state.verificationRequired) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => context.pushNamed(
                          'verifyPrompt',
                          extra: state.login,
                        ),
                        child: const Text('Resend verification email'),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // Submit button
          FilledButton(
            onPressed: state.isFormValid && !state.isSubmitting
                ? () async {
                    final success = await notifier.submit();
                    if (success && context.mounted) {
                      notifier.reset();
                    }
                  }
                : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: state.isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Log In', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
