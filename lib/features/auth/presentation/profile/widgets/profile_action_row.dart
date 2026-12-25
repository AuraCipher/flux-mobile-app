import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';

/// Primary action row (Task 03A §1): Edit Profile — Share Profile. Edit
/// Profile opens the existing Edit Profile screen in one direct step.
/// Share Profile (Task 05) invokes the native share sheet with the profile
/// link. (The Discover button was removed in Task 03A; the suggested-
/// accounts section is untouched and still lives further down the page.)
class ProfileActionRow extends StatelessWidget {
  final VoidCallback onEditProfile;
  final VoidCallback onShareProfile;

  const ProfileActionRow({
    super.key,
    required this.onEditProfile,
    required this.onShareProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenPadding,
        Spacing.lg,
        Spacing.screenPadding,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              label: 'Edit Profile',
              onTap: onEditProfile,
              highlighted: true,
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: _ActionButton(
              label: 'Share Profile',
              onTap: onShareProfile,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool highlighted;

  const _ActionButton({
    required this.label,
    this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Spacing.touchTarget - 4,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radius.button),
          ),
          backgroundColor: FluxColors.card,
          side: BorderSide(
            color: highlighted ? FluxColors.accent : FluxColors.borderDark,
            width: highlighted ? 1.2 : 1,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: highlighted ? FluxColors.accent : FluxColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
