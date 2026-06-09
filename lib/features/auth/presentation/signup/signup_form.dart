import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/signup_provider.dart';
import '../widgets/password_field.dart';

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
          TextField(
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enabled: !state.isSubmitting,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'you@example.com',
              prefixIcon: const Icon(Icons.email_outlined),
              errorText: state.emailTouched ? state.emailError : null,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: notifier.onEmailChanged,
          ),
          const SizedBox(height: 16),

          // Username field
          TextField(
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enabled: !state.isSubmitting,
            decoration: InputDecoration(
              labelText: 'Username',
              hintText: 'yourname',
              prefixIcon: const Icon(Icons.person_outline),
              errorText: state.usernameTouched ? state.usernameError : null,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: notifier.onUsernameChanged,
          ),
          const SizedBox(height: 16),

          // Password field
          PasswordField(
            label: 'Password',
            hint: 'Min. 8 characters',
            errorText: state.passwordTouched ? state.passwordError : null,
            onChanged: notifier.onPasswordChanged,
          ),
          const SizedBox(height: 8),

          // Password strength hints
          _PasswordHint(
            label: 'At least 8 characters',
            satisfied: state.password.length >= 8,
          ),
          _PasswordHint(
            label: 'One uppercase letter',
            satisfied: state.password.contains(RegExp(r'[A-Z]')),
          ),
          _PasswordHint(
            label: 'One lowercase letter',
            satisfied: state.password.contains(RegExp(r'[a-z]')),
          ),
          _PasswordHint(
            label: 'One digit',
            satisfied: state.password.contains(RegExp(r'[0-9]')),
          ),
          const SizedBox(height: 24),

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
          FilledButton(
            onPressed: state.isFormValid && !state.isSubmitting
                ? () async {
                    final success = await notifier.submit();
                    if (success && context.mounted) {
                      context.pushNamed('verifyPrompt', extra: state.email);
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
                : const Text('Create Account', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

class _PasswordHint extends StatelessWidget {
  final String label;
  final bool satisfied;

  const _PasswordHint({required this.label, required this.satisfied});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            satisfied
                ? Icons.check_circle
                : Icons.circle_outlined,
            size: 14,
            color: satisfied ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: satisfied ? Colors.green : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
