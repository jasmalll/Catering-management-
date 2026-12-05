import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../app_navigation.dart';
import '../models/catering_models.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static void Function(String workId)? onWorkTap;

  static Future<void> init() async {
    if (kIsWeb) return;
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _notificationsPlugin.initialize(settings, onDidReceiveNotificationResponse: _handleResponse);
    final launch = await _notificationsPlugin.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if (launch?.didNotificationLaunchApp == true && payload != null && payload.isNotEmpty) {
      pendingNotificationWorkId = payload;
    }
    final androidPlugin = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  static void _handleResponse(NotificationResponse response) {
    final id = response.payload;
    if (id != null && id.isNotEmpty) (onWorkTap ?? openWorkDetailsById)(id);
  }

  static int _notificationId(String workId) => workId.hashCode.abs() % 100000;

  // Keep the existing reminder schedule: 8 PM on the day before the work.
  static Future<void> scheduleWorkReminder(WorkItem work) async {
    if (kIsWeb) return;
    final dayBefore = work.date.subtract(const Duration(days: 1));
    final scheduled = DateTime(dayBefore.year, dayBefore.month, dayBefore.day, 20);
    final box = await Hive.openBox('settings_box');
    await box.put('notification_last_work', work.venue);
    await box.put('notification_last_reporting', work.date.toIso8601String());
    await box.put('notification_last_reporting_label', '${work.dateText} • ${work.reportingTime}');
    await box.put('notification_last_reminder', scheduled.toIso8601String());
    await cancelWorkReminder(work.id);
    if (scheduled.isBefore(DateTime.now())) {
      await box.put('notification_last_error', 'Reminder time has already passed.');
      return;
    }
    try {
      const android = AndroidNotificationDetails(
        'caterpro_work_reminders', 'CaterPro Work Reminders',
        channelDescription: 'Important reminders for upcoming catering work',
        importance: Importance.max, priority: Priority.max,
        category: AndroidNotificationCategory.event,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation('', contentTitle: 'Your catering work is coming up', summaryText: 'CaterPro • Work reminder'),
        color: Color(0xFF075E43), colorized: true,
        playSound: true, enableVibration: true, ticker: 'CaterPro work reminder',
      );
      await _notificationsPlugin.zonedSchedule(
        _notificationId(work.id), 'CaterPro • Work Reminder',
        '${work.venue}\n${work.location} • ${work.dateText}\nReporting: ${work.reportingTime}',
        tz.TZDateTime.from(scheduled, tz.local),
        const NotificationDetails(android: android),
        payload: work.id,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
      await box.put('notification_last_error', '');
    } catch (e) {
      await box.put('notification_last_error', e.toString());
      rethrow;
    }
  }

  static Future<void> cancelWorkReminder(String workId) async {
    if (kIsWeb) return;
    await _notificationsPlugin.cancel(_notificationId(workId));
  }

  static Future<int> pendingReminderCount() async {
    if (kIsWeb) return 0;
    return (await _notificationsPlugin.pendingNotificationRequests()).length;
  }

  static Future<bool?> canScheduleExactAlarms() async {
    if (kIsWeb) return null;
    final android = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return android?.canScheduleExactNotifications();
  }

  static Future<void> showTestNotificationNow() async {
    if (kIsWeb) return;
    const android = AndroidNotificationDetails(
      'caterpro_work_reminders', 'CaterPro Work Reminders',
      channelDescription: 'Important reminders for upcoming catering work',
      importance: Importance.max, priority: Priority.max,
      styleInformation: BigTextStyleInformation('This is a preview of the new CaterPro reminder style. Tap a scheduled work reminder to open its details.'),
      color: Color(0xFF075E43), colorized: true,
    );
    await _notificationsPlugin.show(999999, 'CaterPro • Notification Preview', 'Your work reminders will appear here with the site, location, date and reporting time.', const NotificationDetails(android: android));
  }
}
