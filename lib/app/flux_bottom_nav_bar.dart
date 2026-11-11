import 'package:flutter/material.dart';
import 'colors.dart';
import 'spacing.dart';

/// One destination in the Flux bottom bar.
///
/// [emphasized] marks the centre Message item: rendered as a raised,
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

/// Flux bottom navigation bar.
///
/// Icon-only (per the existing nav style), five slots, with the centre slot
/// visually elevated: slightly larger than the other icons, sitting in a
/// raised circular container with a subtle Flux accent-blue glow. The glow
/// stays restrained — a single soft tinted shadow, not a neon ring.
///
/// The centre circle is nudged upward by only a few px, which keeps it inside
/// the bar's own bounds: every part of it remains tappable and it never
/// overlaps screen content or the system navigation area.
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

  // Bar geometry — layout metrics local to this bar (not theme tokens).
  // Colours always come from FluxColors.
  static const double _barHeight = 68;
  static const double _iconSize = 24;
  static const double _centerIconSize = 28;
  static const double _centerSize = 54;
  static const double _centerRaise = 4;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: FluxColors.background,
        border: Border(
          top: BorderSide(color: FluxColors.borderDark, width: Spacing.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _barHeight,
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
        ),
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
