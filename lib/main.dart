import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/fcm/fcm_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (google-services.json / GoogleService-Info.plist required)
  // If Firebase is not yet configured, this is a no-op: just comment out the try block.
  try {
    await Firebase.initializeApp();
    await FcmService.initialize();
  } catch (e) {
    debugPrint('[Main] Firebase init skipped: $e');
  }

  // Pure black system UI before app loads
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF000000),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Hide the status bar (clock/battery/signal line) app-wide; the system
  // navigation bar stays. Layout adapts automatically: SafeArea top padding
  // becomes 0, so the floating top bar simply rises to the top edge.
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [SystemUiOverlay.bottom],
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const ProviderScope(child: FluxApp()));
}