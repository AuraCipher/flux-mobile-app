import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/flux_nav_style.dart';
import '../../../../../app/spacing.dart';

/// Edit Profile header (Task 03A §3): back arrow on the left with the
/// screen title beside it, replacing the auth-flow logo scaffold. Back
/// navigation pops straight back to the profile screen.
class EditProfileHeader extends StatelessWidget {
  final VoidCallback onBack;

  const EditProfileHeader({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: FluxNavStyle.topBarHeight,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back,
              color: FluxColors.textPrimary,
              size: 24,
            ),
            onPressed: onBack,
          ),
          const SizedBox(width: Spacing.sm),
          const Expanded(
            child: Text(
              'Edit profile',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: FluxColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: Spacing.screenPadding),
        ],
      ),
    );
  }
}
