import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../widgets/auth_scaffold.dart';
import 'signup_form.dart';

class SignupScreen extends ConsumerWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuthScaffold(
      title: 'Create Account',
      subtitle: 'Join Flux and start chatting',
      bottomWidget: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Already have an account? '),
          TextButton(
            onPressed: () => context.goNamed('login'),
            child: const Text('Log In'),
          ),
        ],
      ),
      child: const SignupForm(),
    );
  }
}
