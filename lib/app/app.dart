import 'package:flutter/material.dart';
import 'theme.dart';
import 'router.dart';

class FluxApp extends StatelessWidget {
  const FluxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Flux',
      theme: FluxTheme.light,
      darkTheme: FluxTheme.dark,
      routerConfig: routerProvider,
      debugShowCheckedModeBanner: false,
    );
  }
}
