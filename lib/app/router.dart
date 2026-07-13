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
import '../features/notifications/presentation/notifications_page.dart';
import '../features/friends/presentation/search_users_screen.dart';
import '../features/friends/presentation/incoming_requests_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/groups/presentation/group_info_screen.dart';
import '../features/groups/presentation/create_group_screen.dart';
import '../features/groups/presentation/group_invite_screen.dart';
import 'main_shell.dart';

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
                Image.asset('assets/images/logo.png', height: 120),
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
    initialLocation: '/shell',
    redirect: (context, state) {
      if (state.uri.queryParameters['verified'] == 'true') {
        return '/verified';
      }

      final currentAuth = authState.valueOrNull;
      final isLoggedIn = currentAuth is AuthStateAuthenticated;
      final isInitializing = currentAuth is AuthStateInitial;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');

      if (isInitializing || authState.isLoading) return null;
      if (!isLoggedIn && !isAuthRoute) return '/auth/login';
      if (isLoggedIn && isAuthRoute) return '/shell';
      return null;
    },
    routes: [
      // ─── Auth routes ───
      GoRoute(path: '/auth/login', name: 'login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/auth/signup', name: 'signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/auth/verify', name: 'verifyPrompt', builder: (_, __) => const VerificationPromptScreen()),
      GoRoute(path: '/auth/forgot-password', name: 'forgotPassword', builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/auth/reset-password', name: 'resetPassword', builder: (_, __) => const ResetPasswordScreen()),

      // ─── Deep link ───
      GoRoute(path: '/verified', name: 'verified', builder: (_, __) => const _VerifiedScreen()),

      // ─── Protected routes ───
      GoRoute(path: '/shell', name: 'shell', builder: (_, __) => const MainShell()),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (_, __) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/search-users',
        name: 'searchUsers',
        builder: (_, __) => const SearchUsersScreen(),
      ),
      GoRoute(
        path: '/friend-requests',
        name: 'friendRequests',
        builder: (_, __) => const IncomingRequestsScreen(),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        name: 'editProfile',
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/profile/change-password',
        name: 'changePassword',
        builder: (_, __) => const ChangePasswordScreen(),
      ),

      // ─── Chat ───
      GoRoute(
        path: '/chat/:id',
        name: 'chat',
        builder: (_, state) => ChatScreen(conversationId: state.pathParameters['id']!),
      ),

      // ─── Groups ───
      GoRoute(
        path: '/groups/create',
        name: 'createGroup',
        builder: (_, __) => const CreateGroupScreen(),
      ),
      GoRoute(
        path: '/groups/:id',
        name: 'groupInfo',
        builder: (_, state) => GroupInfoScreen(groupId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/groups/:id/invite',
        name: 'groupInvite',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return GroupInviteScreen(
            groupId: state.pathParameters['id']!,
            groupName: extra['groupName'] as String? ?? 'Group',
            existingMemberIds: (extra['existingMemberIds'] as Set<String>?) ?? {},
          );
        },
      ),
    ],
  );
});
