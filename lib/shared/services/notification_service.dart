import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static bool get _isSupported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  static Future<void> init() async {
    if (!_isSupported) {
      print('DEBUG: Notifications not supported on this platform — skipping init');
      return;
    }

    tz.initializeTimeZones();

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    final iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    final settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse:
          (NotificationResponse details) {},
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'due_date_channel',
          'Due Date Reminders',
          description: 'Notifies when orders are due soon',
          importance: Importance.max,
        ),
      );
      await androidPlugin.requestNotificationsPermission();
    }

    print('DEBUG: Notifications initialized');
  }

  static Future<void> scheduleDueDateNotification({
    required int id,
    required String outfitName,
    required String clientName,
    required DateTime dueDate,
  }) async {
    if (!_isSupported) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'due_date_channel',
        'Due Date Reminders',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final threeDaysBefore = dueDate.subtract(const Duration(days: 3));

    try {
      if (threeDaysBefore.isAfter(DateTime.now())) {
        await _notifications.zonedSchedule(
          id: id,
          title: '📅 Order Due Soon',
          body: '$outfitName for $clientName is due in 3 days',
          scheduledDate: tz.TZDateTime.from(threeDaysBefore, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );

      if (dueDate.isAfter(DateTime.now())) {
        await _notifications.zonedSchedule(
          id: id + 1000,
          title: '🚨 Order Due Today',
          body: '$outfitName for $clientName is due today!',
          scheduledDate: tz.TZDateTime.from(dueDate, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
    }
    }catch (e) {
      print('DEBUG: Error scheduling notification: $e');
    }
  }

  static Future<void> cancelNotification(int id) async {
    if (!_isSupported) return;
    await _notifications.cancel(id: id);
    await _notifications.cancel(id: id + 1000);
  }

  static Future<void> cancelAllNotifications() async {
    if (!_isSupported) return;
    await _notifications.cancelAll();
  }
}