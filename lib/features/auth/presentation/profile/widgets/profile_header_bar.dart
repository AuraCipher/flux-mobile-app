import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/flux_nav_style.dart';

/// Profile top header (Task 03 §3A) — the profile destination's own header,
/// replacing the global wordmark bar for this tab only:
///
///   [add/create]      [username ⌄]      [connections] [menu]
///
/// - Create action: visual placeholder (content creation ships later).
/// - Connections action adapts Instagram's platform shortcut to Flux's
///   existing friends feature.
/// - Menu opens the profile action sheet (existing account actions).
class ProfileHeaderBar extends StatelessWidget {
  final String username;
  final VoidCallback onMenuTap;
  final VoidCallback onConnectionsTap;

  const ProfileHeaderBar({
    super.key,
    required this.username,
    required this.onMenuTap,
    required this.onConnectionsTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: FluxNavStyle.topBarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            // Create action — visual placeholder until the content feature.
            IconButton(
              icon: const Icon(
                Icons.add_box_outlined,
                color: FluxColors.textPrimary,
                size: 26,
              ),
              onPressed: () {},
            ),
            // Username centred with a small dropdown indicator. Placeholder
            // switcher: the account-switching feature ships later.
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: FluxColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      color: FluxColors.textPrimary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            // Flux adaptation of the platform-specific social action: the
            // existing friends experience (no new feature in this task).
            IconButton(
              icon: const Icon(
                Icons.group_outlined,
                color: FluxColors.textPrimary,
                size: 26,
              ),
              onPressed: onConnectionsTap,
            ),
            IconButton(
              icon: const Icon(
                Icons.menu,
                color: FluxColors.textPrimary,
                size: 26,
              ),
              onPressed: onMenuTap,
            ),
          ],
        ),
      ),
    );
  }
}
