import 'package:flutter/material.dart';
import 'colors.dart';
import 'flux_nav_style.dart';
import 'spacing.dart';

/// Instagram-style flat top header (V2 refinement): edge-to-edge and
/// seamless with the black page background — no surface container, border
/// or glow. Brand wordmark on the left, notification action on the right.
/// The floating treatment stays on the bottom dock only.
///
/// Presentation only: the unread count and the notifications tap callback
/// are provided by MainShell, which owns the provider and the routing.
class FluxTopBar extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onNotificationsTap;

  const FluxTopBar({
    super.key,
    required this.unreadCount,
    required this.onNotificationsTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: FluxNavStyle.topBarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.screenPadding),
        child: Row(
          children: [
            // Instagram-style left wordmark, existing gradient treatment.
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: FluxColors.gradient,
              ).createShader(bounds),
              child: const Text(
                'flux',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -1.5,
                ),
              ),
            ),
            const Spacer(),
            // Notification action with unread badge (existing behaviour).
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.favorite_border,
                    color: FluxColors.textPrimary,
                    size: 26,
                  ),
                  onPressed: onNotificationsTap,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 6,
                    top: 4,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF3040),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          unreadCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
