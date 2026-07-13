import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Background message handler — MUST be a top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('[FCM] Background message: ${message.notification?.title}');
}

const _androidChannel = AndroidNotificationChannel(
  'flux_messages',
  'Flux Messages',
  description: 'Notifications for Flux messages and friend requests',
  importance: Importance.high,
  playSound: true,
);

class FcmService {
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Call once in main() after Firebase.initializeApp()
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // Background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Android local notification channel
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_androidChannel);

    // iOS foreground display options
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Local notifications init
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotifications.initialize(initSettings);

    debugPrint('[FCM] Initialized');
  }

  /// Request permission + register token with backend
  static Future<void> requestPermissionAndRegisterToken(
      Future<dynamic> Function(String path, Map<String, dynamic> data) postFn) async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('[FCM] Permission denied');
      return;
    }

    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _registerTokenFn(postFn, token);

    FirebaseMessaging.instance.onTokenRefresh.listen((t) => _registerTokenFn(postFn, t));
  }

  static Future<void> _registerTokenFn(
    Future<dynamic> Function(String path, Map<String, dynamic> data) postFn,
    String token,
  ) async {
    try {
      await postFn('/api/notifications/fcm-token', {
        'token': token,
        'deviceId': const String.fromEnvironment('DEVICE_ID', defaultValue: 'flutter_device'),
        'platform': defaultTargetPlatform.name.toLowerCase(),
      });
      debugPrint('[FCM] Token registered');
    } catch (e) {
      debugPrint('[FCM] Token registration failed: $e');
    }
  }

  /// Show a local notification when app is in foreground
  static void setupForegroundHandler() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification == null) return;

      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannel.id,
            _androidChannel.name,
            channelDescription: _androidChannel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: message.data.toString(),
      );
    });
  }

  /// Handle tap on notification when app is opened from background
  static void setupOpenedHandler(void Function(Map<String, dynamic> data) onTap) {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      onTap(message.data);
    });
    // Check initial message (app opened from terminated state)
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) onTap(message.data);
    });
  }
}

final fcmServiceProvider = Provider<FcmService>((ref) => FcmService());
