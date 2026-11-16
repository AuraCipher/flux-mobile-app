import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import '../../../../../shared/widgets/flux_avatar.dart';
import 'edit_profile_field_frame.dart';

/// Identity-editing section at the top of the Edit Profile form (Task 03A
/// §4): the current profile picture next to the second circular avatar
/// illustration, with the accent 'Edit picture or avatar' action below.
///
/// The picture uses cached profile information when available. The
/// picture/avatar controls are placeholders in this task — no uploading,
/// avatar generation, gallery access or new permissions.
class EditProfileAvatarSection extends StatelessWidget {
  final String? avatarUrl;
  final String username;

  const EditProfileAvatarSection({
    super.key,
    required this.avatarUrl,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Current profile picture — cached avatar when available,
            // letter fallback otherwise.
            FluxAvatar(
              imageUrl: avatarUrl,
              fallbackLetter: username,
              size: 88,
              isGradient: true,
              showRing: true,
            ),
            const SizedBox(width: Spacing.lg),
            // Second circular avatar illustration — visual only.
            const FluxAvatar(
              fallbackIcon: Icons.auto_awesome,
              size: 88,
              isGradient: false,
              showRing: false,
              fallbackColor: FluxColors.surfaceVariant,
            ),
          ],
        ),
        const EditProfileAccentLink('Edit picture or avatar'),
      ],
    );
  }
}
