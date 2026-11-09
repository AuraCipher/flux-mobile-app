import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/signup_provider.dart';

/// Post-signup prompt: the verification link lives in the user's inbox.
/// Shows where it was sent, a spam-folder hint, a resend action with a
/// 60s cooldown, and a hand-off to login once the link has been tapped.
class VerificationPromptScreen extends ConsumerStatefulWidget {
  const VerificationPromptScreen({super.key});

  @override
  ConsumerState<VerificationPromptScreen> createState() =>
      _VerificationPromptScreenState();
}

class _VerificationPromptScreenState
    extends ConsumerState<VerificationPromptScreen> {
  static const _cooldownSeconds = 60;

  Timer? _cooldownTimer;
  int _secondsLeft = _cooldownSeconds;
  bool _resentSuccessfully = false;

  @override
  void initState() {
    super.initState();
    _scheduleTimer();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _scheduleTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft = _secondsLeft - 1);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _startCooldown() {
    setState(() => _secondsLeft = _cooldownSeconds);
    _scheduleTimer();
  }

  Future<void> _resend(String email) async {
    await ref.read(signupProvider.notifier).resendVerification(email);
    if (!mounted) return;
    // The notifier maps failures to generalError; only celebrate success.
    final failed = ref.read(signupProvider).generalError != null;
    if (failed) return;
    _startCooldown();
    setState(() => _resentSuccessfully = true);
  }

  @override
  Widget build(BuildContext context) {
    final email = GoRouterState.of(context).extra as String? ?? '';
    final state = ref.watch(signupProvider);
    final theme = Theme.of(context);
    final canResend = _secondsLeft <= 0 && !state.isSubmitting && email.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.xxl,
            vertical: Spacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: Spacing.huge),

              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: FluxColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: FluxColors.borderDark),
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_outlined,
                    size: 28,
                    color: FluxColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: Spacing.xl),

              Text(
                'Check your email',
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: Spacing.sm),
              if (email.isNotEmpty)
                Text.rich(
                  TextSpan(
                    text: 'We sent a verification link to\n',
                    style: theme.textTheme.bodyLarge,
                    children: [
                      TextSpan(
                        text: email,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: FluxColors.white,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                )
              else
                Text(
                  'We sent a verification link to your inbox.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              const SizedBox(height: Spacing.xs),
              Text(
                'Tap the link to activate your account.\nIt expires in 24 hours and works once.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),

              const SizedBox(height: Spacing.xl),

              Container(
                padding: const EdgeInsets.all(Spacing.base),
                decoration: BoxDecoration(
                  color: FluxColors.surface,
                  borderRadius: BorderRadius.circular(Radius.card),
                  border: Border.all(
                    color: FluxColors.borderDark,
                    width: Spacing.hairline,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.folder_special_outlined,
                      size: 16,
                      color: FluxColors.textSecondary,
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: Text(
                        "Don't see it? Check your spam or junk folder.",
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.xl),

              if (state.generalError != null) ...[
                Text(
                  state.generalError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: FluxColors.error),
                ),
                const SizedBox(height: Spacing.base),
              ] else if (_resentSuccessfully) ...[
                Text(
                  'Email sent again — check your inbox.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: FluxColors.success),
                ),
                const SizedBox(height: Spacing.base),
              ],

              FilledButton(
                onPressed: () => context.goNamed('login'),
                child: const Text("I've verified my email"),
              ),
              const SizedBox(height: Spacing.xs),

              TextButton(
                onPressed: canResend ? () => _resend(email) : null,
                child: Text(
                  switch ((
                    state.isSubmitting,
                    _secondsLeft > 0,
                  )) {
                    (true, _) => 'Sending…',
                    (_, true) => 'Resend email in ${_secondsLeft}s',
                    (_, false) => "Didn't get it? Resend email",
                  },
                  style: const TextStyle(fontSize: 13),
                ),
              ),

              const SizedBox(height: Spacing.huge),

              TextButton(
                onPressed: () => context.goNamed('login'),
                style: TextButton.styleFrom(
                  foregroundColor: FluxColors.textSecondary,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Text('Back to Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
