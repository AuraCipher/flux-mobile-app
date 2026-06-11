import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/auth_state.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final user = authState.valueOrNull is AuthStateAuthenticated
        ? (authState.valueOrNull as AuthStateAuthenticated)
        : null;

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
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Welcome${user != null ? ", ${user.displayName ?? user.username}" : ""}!',
              style: const TextStyle(
                color: Color(0xFFF5F5F5),
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You are now connected to Flux.',
              style: const TextStyle(
                color: Color(0xFFA8A8A8),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
