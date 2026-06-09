import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/auth_state.dart'; 

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authStateProvider);
    final user = authState.valueOrNull is AuthStateAuthenticated
        ? (authState.valueOrNull as AuthStateAuthenticated)
        : null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: FluxColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(
            height: 0.5,
            color: FluxColors.borderDark,
          ),
        ),
      ),
      body: Center(
        child: Text(
          user != null ? 'Welcome, ${user.toString()}!' : 'Not Authenticated',
          style: theme.textTheme.bodyLarge,
        ),
      ),
    );
  }
}
