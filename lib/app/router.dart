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
import '../features/auth/presentation/profile/public_profile_screen.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/friends/presentation/search_users_screen.dart';
import '../features/friends/presentation/friends_list_screen.dart';
import '../features/friends/presentation/incoming_requests_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/groups/presentation/group_info_screen.dart';
import '../features/groups/presentation/create_group_screen.dart';
import '../features/groups/presentation/group_invite_screen.dart';
import 'main_shell.dart';

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF000000),
      body: Center(
        child: _FluxLogo(),
      ),
    );
  }
}

class _FluxLogo extends StatelessWidget {
  const _FluxLogo();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [Color(0xFFF58529), Color(0xFFDD2A7B), Color(0xFF8134AF), Color(0xFF515BD4)],
      ).createShader(bounds),
      child: const Text(
        'flux',
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 72,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -1,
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

/// True for the shareable public profile viewer (`/profile/<username>`).
/// The static profile sub-routes (edit, change-password) stay protected.
bool _isPublicProfilePath(String location) {
  const prefix = '/profile/';
  if (!location.startsWith(prefix)) return false;
  final rest = location.substring(prefix.length);
  if (rest.isEmpty || rest.contains('/')) return false;
  return rest != 'edit' && rest != 'change-password';
}

final routerProvider = Provider<GoRouter>((ref) {
  // The GoRouter must be created exactly ONCE. Watching authStateProvider
  // directly recreated the router on every auth-state change — a failed
  // login (loading → error) rebuilt the navigator, remounted the login
  // screen, and the initState reset wiped the error banner a few ms after
  // it appeared. Instead, feed auth changes to the router as a
  // refreshListenable so redirects re-evaluate without recreating anything.
  final authChanges = ValueNotifier<AsyncValue<AuthState>>(
    ref.read(authStateProvider),
  );
  ref.listen(authStateProvider, (_, next) => authChanges.value = next);
  ref.onDispose(authChanges.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authChanges,
    redirect: (context, state) {
      if (state.uri.queryParameters['verified'] == 'true') {
        return '/verified';
      }

      final auth = authChanges.value;
      final currentAuth = auth.valueOrNull;
      final isLoggedIn = currentAuth is AuthStateAuthenticated;
      final isInitializing = currentAuth is AuthStateInitial;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isSplash = state.matchedLocation == '/';
      // Task 05 — the shareable public profile viewer is reachable without
      // an account. Its static siblings (/profile/edit and
      // /profile/change-password) remain protected.
      final isPublicProfile = _isPublicProfilePath(state.matchedLocation);
      // True only before auth has EVER resolved (app startup) — not during a
      // login attempt, whose previous (unauthenticated) value is preserved.
      final isRestoring = auth.isLoading && currentAuth == null;

      // Show splash while auth is initializing. Public profile deep links
      // survive initialization so a shared link opens without an account.
      if (isInitializing || isRestoring) {
        return isSplash || isPublicProfile ? null : '/';
      }

      // Not logged in → auth screens and the public profile stay public;
      // everything else → login.
      if (!isLoggedIn && !isAuthRoute && !isPublicProfile) {
        return '/auth/login';
      }

      // Logged in and on auth/splash → go to main shell
      if (isLoggedIn && (isAuthRoute || isSplash)) return '/shell';

      // Stay put — including while a login attempt is loading or failed, so
      // the form's own spinner and error banner stay visible.
      return null;
    },
    routes: [
      // ─── Splash (shown during auth initialization) ───
      GoRoute(path: '/', builder: (_, __) => const _SplashScreen()),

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
        path: '/friends',
        name: 'friends',
        builder: (_, __) => const FriendsListScreen(),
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
      // Task 05 — shareable public profile (unauthenticated). Declared after
      // the static profile sub-routes so `edit` / `change-password` can
      // never be captured as a username.
      GoRoute(
        path: '/profile/:username',
        name: 'publicProfile',
        builder: (_, state) => PublicProfileScreen(
          username: state.pathParameters['username']!,
        ),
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
