import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/login_provider.dart';
import '../widgets/auth_scaffold.dart';
import 'login_form.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  @override
  void initState() {
    super.initState();
    // Every entry starts a fresh form. The provider is a global singleton —
    // without this, an error banner (and old field values) from a previous
    // failed attempt reappears when returning to this screen, e.g. right
    // after tapping "I've verified my email" on the verification prompt.
    //
    // initState runs while the widget tree is building, and Riverpod forbids
    // modifying providers during that phase (crashes on logout → login mount).
    // Schedule the reset for after the current build finishes instead.
    Future.microtask(() {
      if (!mounted) return;
      ref.read(loginProvider.notifier).reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Log in to your account',
      bottomWidget: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text("Don't have an account?"),
          TextButton(
            onPressed: () => context.goNamed('signup'),
            child: const Text('Create Account'),
          ),
        ],
      ),
      child: const LoginForm(),
    );
  }
}
