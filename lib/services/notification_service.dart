import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../features/profile/edit_profile_page.dart';

/// Singleton service wrapping `flutter_local_notifications`.
/// Safe on web, desktop, and widget test environments (graceful no-op on error).
///
/// Swap point for Firebase Cloud Messaging (FCM):
/// - Register `FirebaseMessaging.onMessage` and pipe remote payloads directly
///   into [showNotification] to display heads-up notifications while foregrounded.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'bandung_foodies_channel';
  static const String _channelName = 'Bandung Foodies';
  static const String _channelDescription =
      'Notifikasi pengajuan tempat makan, teman kuliner, dan info terbaru Bandung Foodies.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int _nextId = 1000;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (_) {
      // Ignore initialization errors on unsupported platforms / test harnesses.
    }
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      if (!_initialized) {
        await init();
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidImpl?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosImpl = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    int? id,
  }) async {
    if (kIsWeb) return;
    if (!UserProfileData.currentUser.notificationsEnabled) return;
    try {
      if (!_initialized) {
        await init();
      }
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );
      final notifId = id ?? _nextId++;
      await _plugin.show(
        id: notifId,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (_) {
      // Safe no-op in tests or environments without platform channels.
    }
  }
}
