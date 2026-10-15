import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router.dart';
import 'theme.dart';
import '../features/auth/providers/auth_state.dart';
import '../features/auth/providers/auth_provider.dart';
import '../core/ws/ws_provider.dart';
import '../core/fcm/fcm_service.dart';
import '../core/network/api_client.dart';

class FluxApp extends ConsumerStatefulWidget {
  const FluxApp({super.key});

  @override
  ConsumerState<FluxApp> createState() => _FluxAppState();
}

class _FluxAppState extends ConsumerState<FluxApp> {
  @override
  void initState() {
    super.initState();
    // Guard FCM setup — Firebase may not be available (no google-services.json)
    try {
      FcmService.setupForegroundHandler();
      FcmService.setupOpenedHandler(_onNotificationTap);
    } catch (_) {
      // FCM unavailable — push notifications won't work, app continues normally
    }
  }

  void _onNotificationTap(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    switch (type) {
      case 'message':
        final convId = data['conversationId'] as String?;
        if (convId != null) ref.read(routerProvider).go('/chat/$convId');
        break;
      case 'friend_request':
        ref.read(routerProvider).go('/friend-requests');
        break;
      case 'group_invite':
        ref.read(routerProvider).go('/shell');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    // Watch auth state — connect/disconnect WS, register FCM
    ref.listen<AsyncValue<AuthState>>(authStateProvider, (prev, next) {
      final user = next.valueOrNull;
      if (user is AuthStateAuthenticated) {
        ref.read(wsProvider.notifier).connect();
        // Pass a Dio-based post function — avoids Ref type mismatch
        final dio = ref.read(dioProvider);
        FcmService.requestPermissionAndRegisterToken(
          (path, data) => dio.post(path, data: data),
        ).catchError((_) {});
      } else if (user is AuthStateUnauthenticated) {
        ref.read(wsProvider.notifier).disconnect();
      }
    });

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF000000),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return MaterialApp.router(
      title: 'Flux',
      debugShowCheckedModeBanner: false,
      theme: FluxTheme.light,
      darkTheme: FluxTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
      scrollBehavior: FluxTheme.scrollBehavior,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(0.85, 1.15),
            ),
          ),
          child: child!,
        );
      },
    );
  }
}