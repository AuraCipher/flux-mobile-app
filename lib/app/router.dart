import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/providers/auth_state.dart';
import '../features/auth/presentation/signup/signup_screen.dart';
import '../features/auth/presentation/signup/verification_prompt_screen.dart';
import '../features/auth/presentation/login/login_screen.dart';
import '../features/auth/presentation/password/forgot_password_screen.dart';
import '../features/auth/presentation/password/reset_password_screen.dart';
import '../features/auth/presentation/profile/profile_screen.dart';
import '../features/auth/presentation/profile/edit_profile_screen.dart';
import '../features/auth/presentation/profile/change_password_screen.dart';
import '../features/home/presentation/home_page.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/friends/presentation/search_users_screen.dart';
import '../features/friends/presentation/incoming_requests_screen.dart';
import 'main_shell.dart';

/// Placeholder screen widget for auth flows not yet built.
class _AuthPlaceholder extends StatelessWidget {
  final String label;

  const _AuthPlaceholder({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 120,
                ),
                const SizedBox(height: 24),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen shown when user opens flux://app?verified=true deep link.
class _VerifiedScreen extends StatelessWidget {
  const _VerifiedScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, size: 80, color: Color(0xFF0095F6)),
                const SizedBox(height: 24),
                const Text(
                  'Email Verified!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Color(0xFFF5F5F5)),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your account is now active. You can log in and start using Flux.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFFA8A8A8)),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => context.goNamed('login'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    backgroundColor: const Color(0xFF0095F6),
                  ),
                  child: const Text('Go to Login', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      // Handle deep link: flux://app?verified=true
      if (state.uri.queryParameters['verified'] == 'true') {
        return '/verified';
      }

      final currentAuth = authState.valueOrNull;
      final isLoggedIn = currentAuth is AuthStateAuthenticated;
      final isInitializing = currentAuth is AuthStateInitial;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');

      // Still loading — don't redirect yet (prevents login flash)
      if (isInitializing || authState.isLoading) return null;

      if (!isLoggedIn && !isAuthRoute) return '/auth/login';

      if (isLoggedIn && (isAuthRoute || state.matchedLocation == '/')) return '/shell';

      return null;
    },
    routes: [
      // Auth routes (no authentication required)
      GoRoute(
        path: '/auth/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/signup',
        name: 'signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/auth/verify',
        name: 'verifyPrompt',
        builder: (context, state) => const VerificationPromptScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/reset-password',
        name: 'resetPassword',
        builder: (context, state) => const ResetPasswordScreen(),
      ),

      // Deep link verified route
      GoRoute(
        path: '/verified',
        name: 'verified',
        builder: (context, state) => const _VerifiedScreen(),
      ),

      // Protected routes (authentication required)
      GoRoute(
        path: '/shell',
        name: 'shell',
        builder: (context, state) => const MainShell(),
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/search-users',
        name: 'searchUsers',
        builder: (context, state) => const SearchUsersScreen(),
      ),
      GoRoute(
        path: '/friend-requests',
        name: 'friendRequests',
        builder: (context, state) => const IncomingRequestsScreen(),
      ),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        name: 'editProfile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/profile/change-password',
        name: 'changePassword',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
    ],
  );
});
