import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme.dart';
import 'router.dart';

class FluxApp extends ConsumerWidget {
  const FluxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Flux',
      theme: FluxTheme.light,
      darkTheme: FluxTheme.dark,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
