import 'package:flutter/material.dart';
import 'colors.dart';
import 'flux_nav_style.dart';

/// One destination in the Flux bottom dock.
///
/// [emphasized] marks the centre Messages item: rendered as a raised,
/// accent-glowing circular button instead of a plain icon. Everything else
/// stays a restrained icon-only slot.
class FluxNavDestination {
  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final bool emphasized;

  const FluxNavDestination({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.emphasized = false,
  });
}

/// Floating bottom navigation dock (V2).
///
/// A detached, rounded surface — not a full-width edge-attached bar. Five
/// evenly spaced icon-only slots, with the centre slot elevated: a 54px
/// circle that rises slightly above the dock's edge for a layered floating
/// look, carrying a restrained accent glow. Surface, radius, border and glow
/// come from [FluxNavStyle] so the dock and the floating top bar read as one
/// design system.
///
/// Hit-testing: each cell is a ≥44px touch target spanning the dock height;
/// only the circle's crown (a few px above the dock edge) is non-interactive,
/// which is imperceptible in use.
class FluxBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<FluxNavDestination> destinations;

  const FluxBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
  });

  // Icon metrics — the dock's own geometry lives in FluxNavStyle.
  // Colours always come from FluxColors.
  static const double _iconSize = 24;
  static const double _centerIconSize = 28;
  static const double _centerSize = 54;
  static const double _centerRaise = 8;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: FluxNavStyle.dockHeight,
      decoration: BoxDecoration(
        color: FluxNavStyle.surface,
        borderRadius: BorderRadius.circular(FluxNavStyle.barRadius),
        border: Border.all(color: FluxColors.borderDark, width: FluxNavStyle.hairline),
        boxShadow: FluxNavStyle.dockGlow,
      ),
      child: Row(
        children: [
          for (var i = 0; i < destinations.length; i++)
            Expanded(
              child: destinations[i].emphasized
                  ? _EmphasizedItem(
                      destination: destinations[i],
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    )
                  : _StandardItem(
                      destination: destinations[i],
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
            ),
        ],
      ),
    );
  }
}

class _StandardItem extends StatelessWidget {
  final FluxNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _StandardItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = (selected && destination.selectedIcon != null)
        ? destination.selectedIcon!
        : destination.icon;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FluxNavStyle.barRadius),
        child: Center(
          child: Icon(
            icon,
            size: FluxBottomNavBar._iconSize,
            color: selected ? FluxColors.textPrimary : FluxColors.textDisabled,
          ),
        ),
      ),
    );
  }
}

class _EmphasizedItem extends StatelessWidget {
  final FluxNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _EmphasizedItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = (selected && destination.selectedIcon != null)
        ? destination.selectedIcon!
        : destination.icon;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FluxNavStyle.barRadius),
        child: Center(
          child: Transform.translate(
            offset: const Offset(0, -FluxBottomNavBar._centerRaise),
            child: Container(
              width: FluxBottomNavBar._centerSize,
              height: FluxBottomNavBar._centerSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? FluxColors.accent : FluxColors.surfaceVariant,
                boxShadow: [
                  // Subtle accent glow — restrained, not neon.
                  BoxShadow(
                    color: FluxColors.accent.withValues(
                      alpha: selected ? 0.45 : 0.28,
                    ),
                    blurRadius: selected ? 22 : 16,
                    offset: Offset(0, selected ? 6 : 4),
                    spreadRadius: selected ? 1 : 0,
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: FluxBottomNavBar._centerIconSize,
                color: selected ? FluxColors.white : FluxColors.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
