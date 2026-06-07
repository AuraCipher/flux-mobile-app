import 'package:flutter/material.dart';
import 'theme.dart';
import 'router.dart';

class QuickChatApp extends StatelessWidget {
  const QuickChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'QuickChat',
      theme: QuickChatTheme.light,
      darkTheme: QuickChatTheme.dark,
      routerConfig: routerProvider,
      debugShowCheckedModeBanner: false,
    );
  }
}
