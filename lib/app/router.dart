import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/providers/auth_state.dart';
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

      // Don't redirect while checking auth state (cold start)
      if (isInitializing) return null;

      // Not logged in → login screen
      if (!isLoggedIn && !isAuthRoute) return '/auth/login';

      // Logged in → redirect away from auth routes
      if (isLoggedIn && isAuthRoute) return '/';

      return null;
    },
    routes: [
      // Auth routes (no authentication required)
      GoRoute(
        path: '/auth/login',
        name: 'login',
        builder: (context, state) => const _AuthPlaceholder(
          label: 'Login — coming in Phase 15',
        ),
      ),
      GoRoute(
        path: '/auth/signup',
        name: 'signup',
        builder: (context, state) => const _AuthPlaceholder(
          label: 'Sign Up — coming in Phase 14',
        ),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) => const _AuthPlaceholder(
          label: 'Forgot Password — coming in Phase 16',
        ),
      ),

      // Protected routes (authentication required)
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomePage(),
      ),
    ],
  );
});
