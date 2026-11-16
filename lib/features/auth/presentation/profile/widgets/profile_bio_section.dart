import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';

/// Bio block (Task 03 §3C) — bio text under the identity row. The layout
/// leaves room for the upcoming website/link row and additional profile
/// information: those render only when a data source exists, so today the
/// section shows just the bio (and nothing when it is empty).
class ProfileBioSection extends StatelessWidget {
  final String? bio;

  const ProfileBioSection({super.key, required this.bio});

  @override
  Widget build(BuildContext context) {
    final text = bio?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenPadding,
        Spacing.md,
        Spacing.screenPadding,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: text.isEmpty
            ? const SizedBox.shrink()
            : Text(
                text,
                style: const TextStyle(
                  color: FluxColors.textPrimary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
      ),
    );
  }
}
