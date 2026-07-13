import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/colors.dart';
import '../shared/widgets/offline_banner.dart';
import '../shared/widgets/in_app_banner.dart';
import '../features/home/tabs/home_tab.dart';
import '../features/home/tabs/ai_tab.dart';
import '../features/home/tabs/search_tab.dart';
import '../features/home/tabs/ax_tab.dart';
import '../features/home/tabs/profile_tab.dart';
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

  late final List<Widget> _tabs = [
    const HomeTab(),
    const AiTab(),
    const SearchTab(),
    const AxTab(),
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF000000),
        selectedItemColor: const Color(0xFFF5F5F5),
        unselectedItemColor: const Color(0xFF5C5C5C),
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: 'AI'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.smart_toy_outlined), label: 'Ax'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
