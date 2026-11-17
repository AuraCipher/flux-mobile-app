import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../shared/widgets/offline_banner.dart';
import '../shared/widgets/in_app_banner.dart';
import '../features/home/tabs/home_tab.dart';
import '../features/home/tabs/message_tab.dart';
import '../features/home/tabs/search_tab.dart';
import '../features/home/tabs/ax_tab.dart';
import '../features/home/tabs/profile_tab.dart';
import 'flux_bottom_nav_bar.dart';
import 'flux_nav_style.dart';
import 'flux_top_bar.dart';
import '../features/notifications/presentation/notifications_page.dart' show unreadNotifCountProvider;

// Expose the real unread count (from notifications API) for backward compat
final unreadNotificationsProvider = Provider<int>((ref) => ref.watch(unreadNotifCountProvider));

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;

  // V1 navigation order: Home, Ax (robot face), Messages (centre, emphasized),
  // Search, Profile. The AI Magic placeholder was removed from the bar only —
  // its implementations and services stay untouched.
  late final List<Widget> _tabs = [
    const HomeTab(),
    const AxTab(),
    const MessageTab(),
    const SearchTab(),
    const ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final unreadCount = ref.watch(unreadNotificationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      // V2 navigation: Instagram-style flat top header inside the body flow
      // (content starts below it — it can never cover scrollable content),
      // and the bottom dock floats inside the Scaffold's bottom slot
      // (content always ends above it). The dock keeps the FluxNavStyle
      // floating treatment.
      body: InAppBannerOverlay(
        child: Column(
          children: [
            // The profile destination renders its own full-bleed header
            // (create / username / connections / menu) and manages its own
            // status-bar inset — the global wordmark header AND the offline
            // banner row stay on the other four tabs only, otherwise their
            // SafeArea would stack a second blank strip above the profile
            // header. Nav order and the dock are unchanged.
            if (_currentIndex != 4)
              SafeArea(
                top: true,
                bottom: false,
                child: FluxTopBar(
                  unreadCount: unreadCount,
                  onNotificationsTap: () => context.pushNamed('notifications'),
                ),
              ),
            if (_currentIndex != 4)
              const SafeArea(
                top: true,
                bottom: false,
                child: OfflineBanner(),
              ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: _tabs,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            FluxNavStyle.barMargin,
            4,
            FluxNavStyle.barMargin,
            FluxNavStyle.dockBottomMargin,
          ),
          child: FluxBottomNavBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            destinations: const [
              FluxNavDestination(icon: Icons.home_outlined, selectedIcon: Icons.home, label: 'Home'),
              FluxNavDestination(icon: Icons.smart_toy_outlined, selectedIcon: Icons.smart_toy, label: 'Ax'),
              FluxNavDestination(
                icon: Icons.chat_bubble_outline,
                selectedIcon: Icons.chat_bubble,
                label: 'Messages',
                emphasized: true,
              ),
              FluxNavDestination(icon: Icons.search, label: 'Search'),
              FluxNavDestination(icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }
}
