import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/colors.dart';
import '../shared/widgets/offline_banner.dart';
import '../shared/widgets/in_app_banner.dart';
import '../features/home/tabs/home_tab.dart';
import '../features/home/tabs/message_tab.dart';
import '../features/home/tabs/search_tab.dart';
import '../features/home/tabs/ax_tab.dart';
import '../features/home/tabs/profile_tab.dart';
import 'flux_bottom_nav_bar.dart';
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
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: ShaderMask(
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
        actions: [
          // Notification heart icon with optional badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.favorite_border,
                  color: Color(0xFFF5F5F5),
                  size: 26,
                ),
                onPressed: () => context.pushNamed('notifications'),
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
          const SizedBox(width: 4),
        ],
      ),
      body: InAppBannerOverlay(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: _tabs,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FluxBottomNavBar(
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
    );
  }
}
