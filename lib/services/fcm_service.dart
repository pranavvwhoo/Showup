import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Handles Firebase Cloud Messaging and local system notifications.
class FcmService {
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    // Only initialize on supported mobile platforms to avoid desktop exceptions
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      debugPrint('FCM & Local Notifications are not supported on this platform. Skipping.');
      return;
    }

    try {
      // 1. Initialize local notification settings
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Notification tapped with payload: ${response.payload}');
        },
      );

      // Create Android Notification Channel
      const androidChannel = AndroidNotificationChannel(
        'showup_notifications',
        'ShowUp Notifications',
        description: 'Notifications for ShowUp gigs, applications, and updates',
        importance: Importance.high,
      );

      await _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(androidChannel);

      // 2. Initialize FCM Push Messaging
      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        final token = await messaging.getToken();
        if (token != null) {
          await _saveToken(token);
        }

        messaging.onTokenRefresh.listen(_saveToken);

        // Foreground notification handler
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          debugPrint('Foreground FCM message received: ${message.data}');
          final notification = message.notification;
          final title = notification?.title ?? message.data['title'] ?? 'ShowUp Notification';
          final body = notification?.body ?? message.data['body'] ?? '';

          if (title.isNotEmpty || body.isNotEmpty) {
            showLocalNotification(
              title: title,
              body: body,
              payload: message.data['referenceId']?.toString(),
            );
          }
        });
      }

      _initialized = true;
    } catch (e) {
      debugPrint('Failed to initialize FCM / Local Notifications: $e');
    }
  }

  /// Display a local notification banner/popup using flutter_local_notifications
  static Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      const androidDetails = AndroidNotificationDetails(
        'showup_notifications',
        'ShowUp Notifications',
        channelDescription: 'Notifications for ShowUp gigs, applications, and updates',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final notificationId = id ?? DateTime.now().millisecondsSinceEpoch.remainder(100000);

      await _localNotificationsPlugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing local notification: $e');
    }
  }

  static Future<void> _saveToken(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final hustlrDoc =
          await FirebaseFirestore.instance.collection('hustlrs').doc(user.uid).get();
      final collection = hustlrDoc.exists ? 'hustlrs' : 'vendors';

      await FirebaseFirestore.instance.collection(collection).doc(user.uid).update({
        'fcmToken': token,
      });
    } catch (e) {
      debugPrint('Failed to save FCM token: $e');
    }
  }
}

