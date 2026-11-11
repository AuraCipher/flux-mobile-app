import 'package:flutter/material.dart';
import 'colors.dart';
import 'flux_nav_style.dart';

/// Floating top bar — the app title/action bar presented as a detached,
/// pill-shaped surface (V2 navigation refinement).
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
    return Container(
      height: FluxNavStyle.topBarHeight,
      decoration: BoxDecoration(
        color: FluxNavStyle.surface,
        borderRadius: BorderRadius.circular(FluxNavStyle.barRadius),
        border: Border.all(color: FluxColors.borderDark, width: FluxNavStyle.hairline),
        boxShadow: FluxNavStyle.topBarGlow,
      ),
      child: Stack(
        children: [
          // Centred wordmark with the existing gradient treatment — centred
          // within the bar regardless of the action button on the right.
          Center(
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: FluxColors.gradient,
              ).createShader(bounds),
              child: const Text(
                'flux',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -1,
                ),
              ),
            ),
          ),
          Positioned(
            right: 2,
            top: 0,
            bottom: 0,
            child: Center(
              child: Stack(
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
            ),
          ),
        ],
      ),
    );
  }
}
