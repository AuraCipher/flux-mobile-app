import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import 'edit_profile_field_frame.dart';

/// Task 03A §6 — Links row: 'Links' on the left, the accent 'Add link'
/// action on the right. Visual placeholder only — no link management and
/// no profile-model change.
class EditProfileLinksRow extends StatelessWidget {
  const EditProfileLinksRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Text(
            'Links',
            style: TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        EditProfileAccentLink('Add link'),
      ],
    );
  }
}

/// Task 03A §7 — Banners section: clear heading with muted supporting
/// text on the left and the accent 'Add banners' action on the right.
/// Visual placeholder only — no banner uploading or persistence.
class EditProfileBannersSection extends StatelessWidget {
  const EditProfileBannersSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Banners',
                style: TextStyle(
                  color: FluxColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: Spacing.xs),
              Text(
                'Add music, profiles and more.',
                style: TextStyle(color: FluxColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
        EditProfileAccentLink('Add banners'),
      ],
    );
  }
}

/// Task 03A §8 — full-width rounded selector-style container for Gender:
/// muted label, 'Prefer not to say' placeholder value and a dropdown
/// indicator. Presentational only — no gender field reaches the backend
/// or the profile API.
class EditProfileGenderField extends StatelessWidget {
  const EditProfileGenderField({super.key});

  @override
  Widget build(BuildContext context) {
    return const EditProfileFieldFrame(
      label: 'Gender',
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Prefer not to say',
              style: TextStyle(color: FluxColors.textPrimary, fontSize: 15),
            ),
          ),
          Icon(
            Icons.keyboard_arrow_down,
            size: 20,
            color: FluxColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// Task 03A §9 — Reorder grid row with a subtle chevron affordance.
/// Grid rearrangement is not implemented; the row is presentational.
class EditProfileReorderGridRow extends StatelessWidget {
  const EditProfileReorderGridRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Text(
            'Reorder grid',
            style: TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Icon(
          Icons.keyboard_arrow_right,
          size: 20,
          color: FluxColors.textSecondary,
        ),
      ],
    );
  }
}

/// Task 03A §10 — AI-generated profile section: title, muted description,
/// 'Learn more' element and a switch-style visual control.
///
/// The switch is strictly presentational: its state lives only here, is
/// never persisted, and no API field exists for it.
class EditProfileAiSection extends StatefulWidget {
  const EditProfileAiSection({super.key});

  @override
  State<EditProfileAiSection> createState() => _EditProfileAiSectionState();
}

class _EditProfileAiSectionState extends State<EditProfileAiSection> {
  bool _labelEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI-generated profile',
                style: TextStyle(
                  color: FluxColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: Spacing.xs),
              Text(
                'Add this label if your profile features an AI-generated '
                'person.',
                style: TextStyle(
                  color: FluxColors.textSecondary,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
              EditProfileAccentLink('Learn more'),
            ],
          ),
        ),
        const SizedBox(width: Spacing.sm),
        Switch(
          value: _labelEnabled,
          activeThumbColor: FluxColors.accent,
          onChanged: (value) => setState(() => _labelEnabled = value),
        ),
      ],
    );
  }
}
