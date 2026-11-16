import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';

/// Shared visual frame for every rounded, outlined form container on the
/// Edit Profile screen (Task 03A §5): a muted label inside the top of the
/// box with the value underneath, comfortable internal padding and one
/// consistent radius. Functional [TextField]s render inside the same frame
/// as the visual-only rows (Pronouns, Gender), so the whole form reads as
/// one family.
///
/// Validation errors stay on the TextField's own decoration (the Task-02
/// contract), so they render directly under the value inside the frame.
class EditProfileFieldFrame extends StatelessWidget {
  final String label;
  final Widget child;

  const EditProfileFieldFrame({
    super.key,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        Spacing.sm + 2,
        Spacing.md,
        Spacing.md,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radius.card),
        border: Border.all(color: FluxColors.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: FluxColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          child,
        ],
      ),
    );
  }
}

/// Accent text action shared by the Edit Profile screen's visual
/// placeholders ('Edit picture or avatar', 'Add link', 'Add banners',
/// 'Learn more'). Presentational only — taps are inert until the features
/// ship, matching the codebase's placeholder idiom (no fake behaviour).
class EditProfileAccentLink extends StatelessWidget {
  final String label;

  const EditProfileAccentLink(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Placeholder action — feature ships in its own task.
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Text(
          label,
          style: const TextStyle(
            color: FluxColors.accent,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
