import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../providers/profile_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/flux_button.dart';
import '../../../../shared/widgets/flux_password_requirements.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  late final TextEditingController _currentCtrl;
  late final TextEditingController _newCtrl;
  late final TextEditingController _confirmCtrl;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _currentCtrl = TextEditingController();
    _newCtrl = TextEditingController();
    _confirmCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final current = _currentCtrl.text;
    final newPassword = _newCtrl.text;
    final confirm = _confirmCtrl.text;

    final validationError = _validate(
      current: current,
      newPassword: newPassword,
      confirm: confirm,
    );
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    String? error;
    try {
      error = await ref
          .read(profileProvider.notifier)
          .changePassword(current, newPassword);
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }

    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
    if (error == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed successfully')),
      );
      context.pop();
    }
  }

  String? _validate({
    required String current,
    required String newPassword,
    required String confirm,
  }) {
    if (current.isEmpty) return 'Current password is required';
    if (newPassword.isEmpty) return 'Password is required';
    if (confirm.isEmpty) return 'Please confirm your password';
    if (newPassword != confirm) return 'Passwords do not match';
    if (newPassword.length < 8) return 'At least 8 characters';
    if (!newPassword.contains(RegExp(r'[A-Z]'))) return 'Must contain uppercase';
    if (!newPassword.contains(RegExp(r'[a-z]'))) return 'Must contain lowercase';
    if (!newPassword.contains(RegExp(r'[0-9]'))) return 'Must contain digit';
    if (!newPassword.contains(RegExp(r'[^a-zA-Z0-9]'))) {
      return 'Must contain a special character';
    }
    return null;
  }

  void _onFieldChanged() {
    ref.read(profileProvider.notifier).clearError();
    if (_error != null) {
      setState(() => _error = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);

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
            controller: _currentCtrl,
            obscureText: true,
            decoration: InputDecoration(
              hintText: ' Current password',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _onFieldChanged(),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: _newCtrl,
            obscureText: true,
            decoration: InputDecoration(
              hintText: ' New password',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _onFieldChanged(),
          ),
          const SizedBox(height: Spacing.sm),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _newCtrl,
            builder: (context, value, _) =>
                FluxPasswordRequirements(password: value.text),
          ),
          const SizedBox(height: Spacing.md),
          TextField(
            controller: _confirmCtrl,
            obscureText: true,
            decoration: InputDecoration(
              hintText: ' Confirm new password',
              filled: true, fillColor: FluxColors.card,
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
            textInputAction: TextInputAction.done,
            onChanged: (_) => _onFieldChanged(),
          ),
          const SizedBox(height: Spacing.xl),

          if (_error != null || state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _error ?? state.error!,
                style: const TextStyle(
                    color: FluxColors.error, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),

          FluxButton(
            label: 'Update Password',
            isLoading: state.isUpdating || _submitting,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}
