import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import '../../../providers/profile_provider.dart';
import '../../../services/auth_api_service.dart';
import 'edit_profile_field_frame.dart';
import 'profile_extra_dialogs.dart';

/// Task 05 §6 — Links: the heading and accent 'Add link' action stay in
/// their approved places; added links render as compact editable rows.
/// Links persist server-side and are part of the shareable public profile.
class EditProfileLinksRow extends ConsumerWidget {
  const EditProfileLinksRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links =
        ref.watch(profileProvider).profile?.links ?? const <ProfileLink>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Links',
                style: TextStyle(
                  color: FluxColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            EditProfileAccentLink(
              'Add link',
              onTap: () => showLinkDialog(context),
            ),
          ],
        ),
        if (links.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: Spacing.xs),
            child: Text(
              'No links added yet.',
              style: TextStyle(color: FluxColors.textSecondary, fontSize: 13),
            ),
          )
        else
          for (final link in links)
            _ProfileExtraItem(
              icon: Icons.link,
              title: link.title,
              subtitle: link.url,
              onEdit: () => showLinkDialog(context, link: link),
              onRemove: () => _removeLink(context, ref, link),
            ),
      ],
    );
  }
}

Future<void> _removeLink(
  BuildContext context,
  WidgetRef ref,
  ProfileLink link,
) async {
  try {
    await ref.read(profileProvider.notifier).removeLink(link.id);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not remove link. Please try again.')),
    );
  }
}

/// Task 05 §7 — Banners: 'Add music, profiles and more.' heading with the
/// accent action, plus the persisted banner rows.
class EditProfileBannersSection extends ConsumerWidget {
  const EditProfileBannersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners =
        ref.watch(profileProvider).profile?.banners ?? const <ProfileBanner>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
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
                    style: TextStyle(
                      color: FluxColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            EditProfileAccentLink(
              'Add banners',
              onTap: () => showBannerDialog(context),
            ),
          ],
        ),
        if (banners.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: Spacing.xs),
            child: Text(
              'No banners added yet.',
              style: TextStyle(color: FluxColors.textSecondary, fontSize: 13),
            ),
          )
        else
          for (final banner in banners)
            _ProfileExtraItem(
              icon: bannerKindIcon(banner.kind),
              title: banner.title,
              subtitle: '${bannerKindLabel(banner.kind)} · ${banner.url}',
              onEdit: () => showBannerDialog(context, banner: banner),
              onRemove: () => _removeBanner(context, ref, banner),
            ),
      ],
    );
  }
}

Future<void> _removeBanner(
  BuildContext context,
  WidgetRef ref,
  ProfileBanner banner,
) async {
  try {
    await ref.read(profileProvider.notifier).removeBanner(banner.id);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not remove banner. Please try again.'),
      ),
    );
  }
}

/// Task 05 §8 — Gender selector. Shows the persisted selection (or the
/// neutral 'Prefer not to say' when the account never chose) and opens the
/// option sheet. The selection saves immediately; nothing is ever forced.
class EditProfileGenderField extends ConsumerWidget {
  const EditProfileGenderField({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gender = ref.watch(profileProvider).profile?.gender;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showGenderPicker(context, ref),
      child: EditProfileFieldFrame(
        label: 'Gender',
        child: Row(
          children: [
            Expanded(
              child: Text(
                genderLabel(gender),
                style: const TextStyle(
                  color: FluxColors.textPrimary,
                  fontSize: 15,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 20,
              color: FluxColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Task 05 §9 — Reorder grid stays visible in its approved place but is
/// intentionally disabled (dimmed, no tap target): there is no functional
/// post-ordering interface or post-ordering field in this phase.
class EditProfileReorderGridRow extends StatelessWidget {
  const EditProfileReorderGridRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Opacity(
      opacity: 0.4,
      child: Row(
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
      ),
    );
  }
}

/// Task 05 §10 — AI-generated profile section: the existing title,
/// description and 'Learn more' presentation, with the switch now bound to
/// the persisted `aiGeneratedProfile` value. Toggling saves immediately.
class EditProfileAiSection extends ConsumerStatefulWidget {
  const EditProfileAiSection({super.key});

  @override
  ConsumerState<EditProfileAiSection> createState() =>
      _EditProfileAiSectionState();
}

class _EditProfileAiSectionState extends ConsumerState<EditProfileAiSection> {
  bool _saving = false;

  Future<void> _toggle(bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(profileProvider.notifier).setAiGeneratedProfile(value);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update this setting. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled =
        ref.watch(profileProvider).profile?.aiGeneratedProfile ?? false;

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
          value: enabled,
          activeThumbColor: FluxColors.accent,
          onChanged: _saving ? null : _toggle,
        ),
      ],
    );
  }
}

/// Compact persisted link/banner row with edit and remove actions.
class _ProfileExtraItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _ProfileExtraItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: Spacing.sm),
      padding: const EdgeInsets.fromLTRB(
        Spacing.base,
        Spacing.sm,
        Spacing.xs,
        Spacing.sm,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radius.card),
        border: Border.all(color: FluxColors.borderDark),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: FluxColors.textSecondary),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: FluxColors.textSecondary,
            ),
            tooltip: 'Edit',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline,
              size: 18,
              color: FluxColors.textSecondary,
            ),
            tooltip: 'Remove',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
