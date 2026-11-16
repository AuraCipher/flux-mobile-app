import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../profile_placeholder_data.dart';
import 'profile_empty_state.dart';

/// Content-area slivers for the profile page (Task 03 §3H).
///
/// Returns the slivers that follow the pinned tab header inside the
/// screen's CustomScrollView:
/// - Posts tab with placeholders → responsive three-column grid of square
///   placeholder tiles (1px gaps, 1:1 ratio).
/// - Posts tab with no content → empty state ("share moments" copy).
/// - Videos / Tagged tabs → their own empty states (features excluded from
///   this task; no playback or tagged loading).
///
/// The tiles are deliberately abstract colour blocks — placeholder content,
/// not real media.
List<Widget> buildProfileContentSlivers({
  required int tabIndex,
  int postCount = ProfilePlaceholderData.placeholderPostCount,
}) {
  if (tabIndex == 0) {
    if (postCount == 0) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.only(top: 8),
            child: ProfileEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'No posts yet',
              message: 'When you share moments, they will appear here.',
            ),
          ),
        ),
      ];
    }
    return [
      const SliverPadding(padding: EdgeInsets.all(1)),
      SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 1,
          crossAxisSpacing: 1,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _PlaceholderPostTile(index: index),
          childCount: postCount,
        ),
      ),
    ];
  }

  if (tabIndex == 1) {
    return const [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.only(top: 8),
          child: ProfileEmptyState(
            icon: Icons.movie_outlined,
            title: 'No videos yet',
            message: 'Videos you share will appear here.',
          ),
        ),
      ),
    ];
  }

  return const [
    SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: EdgeInsets.only(top: 8),
        child: ProfileEmptyState(
          icon: Icons.account_box,
          title: 'No tagged posts yet',
          message: 'Posts you are tagged in will appear here.',
        ),
      ),
    ),
  ];
}

/// One placeholder grid tile: an abstract gradient block with a subtle
/// media glyph so it clearly reads as "not real content" during review.
class _PlaceholderPostTile extends StatelessWidget {
  final int index;

  const _PlaceholderPostTile({required this.index});

  @override
  Widget build(BuildContext context) {
    const colors = FluxColors.gradient;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: index.isEven ? Alignment.bottomLeft : Alignment.topRight,
          end: index.isEven ? Alignment.topRight : Alignment.bottomLeft,
          colors: [colors[index % colors.length], colors[(index + 2) % colors.length]],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 28,
          // Decorative glyph on the placeholder artwork.
          color: FluxColors.white.withValues(alpha: 0.24),
        ),
      ),
    );
  }
}