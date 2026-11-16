import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';

/// Shared empty-state presentation for the profile content area (Task 03
/// §3H) — icon, title and one-line explanation, centred in the remaining
/// scroll space. Used by the Videos and Tagged tabs today, and by the
/// Posts grid when it has nothing to show.
class ProfileEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const ProfileEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: FluxColors.surface,
              border: Border.all(color: FluxColors.borderDark),
            ),
            child: Icon(icon, size: 30, color: FluxColors.textSecondary),
          ),
          const SizedBox(height: Spacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: FluxColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
