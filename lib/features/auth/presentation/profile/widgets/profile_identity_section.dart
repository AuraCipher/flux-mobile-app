import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import '../../../../../shared/widgets/flux_avatar.dart';

/// Horizontal identity block (Task 03 §3B):
///
///   [avatar + add/update badge]   [display name]
///                                 [posts | followers | following]
///
/// The stats are placeholder values from ProfilePlaceholderData until the
/// follow/post features ship (Task 03 is frontend-only) — they are rendered
/// as static columns on purpose: no fake tap affordances for lists that
/// don't exist yet.
class ProfileIdentitySection extends StatelessWidget {
  final String displayName;
  final String username;
  final String? avatarUrl;
  final int postsCount;
  final int followersCount;
  final int followingCount;

  const ProfileIdentitySection({
    super.key,
    required this.displayName,
    required this.username,
    required this.avatarUrl,
    required this.postsCount,
    required this.followersCount,
    required this.followingCount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenPadding,
        Spacing.md,
        Spacing.screenPadding,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _ProfilePicture(avatarUrl: avatarUrl, username: username),
          const SizedBox(width: Spacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: Spacing.base),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(value: postsCount, label: 'posts'),
                    ),
                    Expanded(
                      child: _Stat(value: followersCount, label: 'followers'),
                    ),
                    Expanded(
                      child: _Stat(value: followingCount, label: 'following'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePicture extends StatelessWidget {
  final String? avatarUrl;
  final String username;

  const _ProfilePicture({
    required this.avatarUrl,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    const size = 86.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          FluxAvatar(
            imageUrl: avatarUrl,
            fallbackLetter: username,
            size: size,
            isGradient: false,
            showRing: false,
            fallbackColor: FluxColors.card,
            fallbackTextColor: FluxColors.textPrimary,
          ),
          // Small add/update indicator over the picture. Visual placeholder:
          // picture uploading is a later task.
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: FluxColors.gradient,
                ),
                border: Border.all(color: FluxColors.background, width: 2),
              ),
              child: const Icon(Icons.add, color: FluxColors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: FluxColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: FluxColors.textSecondary,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
