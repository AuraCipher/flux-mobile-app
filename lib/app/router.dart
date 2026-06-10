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

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final currentAuth = authState.valueOrNull;
      final isLoggedIn = currentAuth is AuthStateAuthenticated;
      final isInitializing = currentAuth is AuthStateInitial;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');

      if (isInitializing) return null;

      if (!isLoggedIn && !isAuthRoute) return '/auth/login';

      if (isLoggedIn && isAuthRoute) return '/';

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

      // Protected routes (authentication required)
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
