import 'package:flutter/material.dart';
import '../../app/colors.dart';
import '../../app/spacing.dart';
import '../password_policy.dart';

/// Compact live checklist of the password policy. Renders one row per
/// requirement; a row brightens and gains a filled check once its rule is
/// satisfied by [password].
class FluxPasswordRequirements extends StatelessWidget {
  final String password;

  const FluxPasswordRequirements({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final requirements = PasswordPolicy.requirements(password);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (label, met) in requirements)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.xs),
            child: Row(
              children: [
                Icon(
                  met ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 14,
                  color: met ? FluxColors.success : FluxColors.textDisabled,
                ),
                const SizedBox(width: Spacing.sm),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: met
                        ? FluxColors.textPrimary
                        : FluxColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
