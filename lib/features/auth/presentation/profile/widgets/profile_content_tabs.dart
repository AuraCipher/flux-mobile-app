import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';

/// Profile content tabs (Task 03 §3G): Posts grid, Videos, Tagged —
/// icon row with the active tab marked by a full-width bottom indicator.
/// Rendered as a pinned sliver header so it sticks while content scrolls.
class ProfileContentTabs extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onChanged;

  const ProfileContentTabs({
    super.key,
    required this.currentIndex,
    required this.onChanged,
  });

  static const double height = 44;

  static const List<_TabSpec> _tabs = [
    _TabSpec(icon: Icons.grid_on, tooltip: 'Posts'),
    _TabSpec(icon: Icons.movie_outlined, tooltip: 'Videos'),
    _TabSpec(icon: Icons.account_box, tooltip: 'Tagged'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: FluxColors.borderDark, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: _TabCell(
                spec: _tabs[i],
                selected: i == currentIndex,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabSpec {
  final IconData icon;
  final String tooltip;

  const _TabSpec({required this.icon, required this.tooltip});
}

class _TabCell extends StatelessWidget {
  final _TabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  const _TabCell({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? FluxColors.textPrimary : FluxColors.textSecondary;
    return Semantics(
      label: spec.tooltip,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(spec.icon, size: 26, color: color),
            const SizedBox(height: 5),
            // Active-tab indicator: a half-width line centred under the
            // selected tab's icon (the earlier full-width version read as
            // a heavy bar). Inactive tabs stay transparent.
            Align(
              child: FractionallySizedBox(
                widthFactor: 0.5,
                child: Container(
                  height: 2,
                  color: selected
                      ? FluxColors.textPrimary
                      : Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pinned-sliver wrapper around [ProfileContentTabs] so the tab row stays
/// visible while the content area scrolls beneath it.
class ProfileContentTabsSliver extends SliverPersistentHeaderDelegate {
  final int currentIndex;
  final ValueChanged<int> onChanged;

  ProfileContentTabsSliver({
    required this.currentIndex,
    required this.onChanged,
  });

  @override
  double get minExtent => ProfileContentTabs.height;

  @override
  double get maxExtent => ProfileContentTabs.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: FluxColors.background,
      child: ProfileContentTabs(
        currentIndex: currentIndex,
        onChanged: onChanged,
      ),
    );
  }

  @override
  bool shouldRebuild(ProfileContentTabsSliver oldDelegate) =>
      oldDelegate.currentIndex != currentIndex;

  @override
  String toString() =>
      'ProfileContentTabsSliver(currentIndex: $currentIndex)';
}
