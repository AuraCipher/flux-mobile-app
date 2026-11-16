import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import '../../../../../shared/widgets/flux_avatar.dart';
import '../profile_placeholder_data.dart';

/// Suggested accounts rail (Task 03 §3F) — horizontally scrollable cards
/// with picture, name, username/mutual info, follow and dismiss buttons.
///
/// Foundation-only behaviour: the accounts are mock data and both buttons
/// are pure local UI state (dismiss removes the card, follow toggles the
/// label). No follow requests, discovery or networking — those ship in
/// their own tasks. The rail hides itself once everything is dismissed.
class ProfileSuggestedSection extends StatefulWidget {
  const ProfileSuggestedSection({super.key});

  @override
  State<ProfileSuggestedSection> createState() =>
      _ProfileSuggestedSectionState();
}

class _ProfileSuggestedSectionState extends State<ProfileSuggestedSection> {
  late final List<FluxSuggestedAccount> _accounts;
  final Set<String> _followed = {};

  @override
  void initState() {
    super.initState();
    _accounts = List.of(ProfilePlaceholderData.suggestions);
  }

  @override
  Widget build(BuildContext context) {
    if (_accounts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: Spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Spacing.screenPadding),
            child: Text(
              'Discover people',
              style: TextStyle(
                color: FluxColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: Spacing.sm),
          SizedBox(
            height: 232,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.screenPadding,
              ),
              scrollDirection: Axis.horizontal,
              itemCount: _accounts.length,
              separatorBuilder: (_, __) => const SizedBox(width: Spacing.sm),
              itemBuilder: (context, index) {
                final account = _accounts[index];
                return _SuggestionCard(
                  account: account,
                  isFollowed: _followed.contains(account.username),
                  onFollow: () => setState(
                    () => _followed.add(account.username),
                  ),
                  onDismiss: () =>
                      setState(() => _accounts.removeAt(index)),
                );
              },
            ),
          ),
          // Task 03A §1.2: a clear gap between the discovery rail and the
          // pinned Posts/Videos/Tagged tabs, so account discovery and the
          // profile content read as two distinct groups. Living inside the
          // section keeps the separation tied to the visible cards — when
          // the rail empties and hides, no stray space is left behind.
          const SizedBox(height: Spacing.xl),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final FluxSuggestedAccount account;
  final bool isFollowed;
  final VoidCallback onFollow;
  final VoidCallback onDismiss;

  const _SuggestionCard({
    required this.account,
    required this.isFollowed,
    required this.onFollow,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 252,
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: FluxColors.surface,
        borderRadius: BorderRadius.circular(Radius.card),
        border: Border.all(color: FluxColors.borderDark),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: onDismiss,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.close,
                  size: 18,
                  color: FluxColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: Spacing.xs),
          FluxAvatar(
            fallbackLetter: account.username,
            size: 64,
            isGradient: false,
            showRing: false,
          ),
          const SizedBox(height: Spacing.sm),
          // Identity block flexes so fixed-height cards can never overflow,
          // whatever line height the ambient text theme applies.
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textPrimary,
                    fontSize: 14,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${account.username}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textSecondary,
                    fontSize: 13,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  account.mutuals,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textSecondary,
                    fontSize: 11,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.sm),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: isFollowed
                ? OutlinedButton(
                    onPressed: null,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radius.button),
                      ),
                      side: const BorderSide(color: FluxColors.borderDark),
                    ),
                    child: const Text(
                      'Following',
                      style: TextStyle(
                        color: FluxColors.textSecondary,
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : FilledButton(
                    onPressed: onFollow,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radius.button),
                      ),
                      backgroundColor: FluxColors.accent,
                    ),
                    child: const Text(
                      'Follow',
                      style: TextStyle(
                        color: FluxColors.white,
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
