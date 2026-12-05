import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/catering_models.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _workChannel =
      AndroidNotificationChannel(
    'caterpro_work_reminders',
    'Work Reminders',
    description: 'Reminders 12 hours before the reporting time for each work',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static Future<void> init() async {
    if (kIsWeb) return;

    tz.initializeTimeZones();
    // CaterPro is currently configured for India Standard Time.
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _notificationsPlugin.initialize(initializationSettings);

    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_workChannel);
    // Android 13+ only. Android 11 manages notification permission in Settings.
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  /// Schedules a reminder exactly 12 hours before the saved reporting date/time.
  static Future<void> scheduleWorkReminder(WorkItem work) async {
    if (kIsWeb) return;

    final reportingDateTime = _reportingDateTime(work);
    if (reportingDateTime == null) {
      debugPrint('Could not parse reporting time: ${work.reportingTime}');
      final settings = await Hive.openBox('settings_box');
      await settings.put('notification_last_error', 'Could not parse reporting time: ${work.reportingTime}');
      return;
    }

    final reminderDateTime = reportingDateTime.subtract(const Duration(hours: 12));
    final notificationId = _notificationId(work.id);
    final settings = await Hive.openBox('settings_box');
    await settings.put('notification_last_work', work.venue);
    await settings.put('notification_last_reporting', reportingDateTime.toIso8601String());
    await settings.put('notification_last_reminder', reminderDateTime.toIso8601String());
    await settings.put('notification_last_error', '');

    // Remove an older reminder when an existing work is edited/rescheduled.
    await _notificationsPlugin.cancel(notificationId);
    final trackedIds = (settings.get('notification_scheduled_ids', defaultValue: <dynamic>[]) as List)
        .map((value) => value.toString()).toSet();
    trackedIds.remove(notificationId.toString());
    await settings.put('notification_scheduled_ids', trackedIds.toList());

    if (!reminderDateTime.isAfter(DateTime.now())) {
      debugPrint('12-hour reminder time has already passed for work ${work.id}');
      await settings.put('notification_last_error', 'Reminder time has already passed.');
      return;
    }

    final notificationBody =
        'Site Name: ${work.venue}\n'
        'Place: ${work.location}\n'
        'Reporting Time: ⏰ ${work.reportingTime}';

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caterpro_work_reminders',
        'Work Reminders',
        channelDescription:
            'Reminders 12 hours before the reporting time for each work',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(
          notificationBody,
          contentTitle: 'Work Reminder',
          summaryText: 'CaterPro',
        ),
      ),
    );

    try {
      await _notificationsPlugin.zonedSchedule(
        notificationId,
        'CaterPro – Work Reminder',
        notificationBody,
        tz.TZDateTime.from(reminderDateTime, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      final ids = (settings.get('notification_scheduled_ids', defaultValue: <dynamic>[]) as List)
          .map((value) => value.toString()).toSet();
      ids.add(notificationId.toString());
      await settings.put('notification_scheduled_ids', ids.toList());
      debugPrint('CaterPro reminder scheduled: $reminderDateTime (IST), id=$notificationId');
    } catch (error, stackTrace) {
      debugPrint('CaterPro reminder scheduling failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      final settings = await Hive.openBox('settings_box');
      await settings.put('notification_last_error', error.toString());
      rethrow;
    }
  }


  /// Sends an immediate diagnostic notification to verify Android delivery.
  static Future<void> showTestNotificationNow() async {
    if (kIsWeb) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caterpro_work_reminders',
        'Work Reminders',
        channelDescription:
            'Reminders 12 hours before the reporting time for each work',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    await _notificationsPlugin.show(
      987654,
      'CaterPro test notification',
      'Notifications are reaching your phone. Work reminders can now be tested separately.',
      details,
    );
    debugPrint('CaterPro immediate test notification sent.');
  }


  static Future<bool?> canScheduleExactAlarms() async {
    if (kIsWeb) return null;
    final android = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return android?.canScheduleExactNotifications();
  }

  /// Read our own schedule registry instead of the plugin's native
  /// pendingNotificationRequests() method. Some Android/plugin combinations
  /// throw a platform type-parameter exception while decoding that response.
  static Future<int> pendingReminderCount() async {
    if (kIsWeb) return 0;
    final settings = await Hive.openBox('settings_box');
    final ids = (settings.get('notification_scheduled_ids', defaultValue: <dynamic>[]) as List)
        .map((value) => value.toString()).toSet();
    return ids.length;
  }

  static DateTime? _reportingDateTime(WorkItem work) {
    final value = work.reportingTime.trim();
    DateTime? parsedTime;

    // TimeOfDay.format(context) may save `7:00 AM` (one-digit hour),
    // `07:00 AM`, or a 24-hour value such as `19:00`, depending on locale
    // and the device's time-format setting. Accept all common formats.
    for (final format in <DateFormat>[
      DateFormat('h:mm a'),
      DateFormat('hh:mm a'),
      DateFormat('H:mm'),
      DateFormat('HH:mm'),
    ]) {
      try {
        parsedTime = format.parse(value);
        break;
      } catch (_) {
        // Try the next supported format.
      }
    }

    if (parsedTime == null) {
      debugPrint('Unsupported reporting time format: "$value"');
      return null;
    }

    return DateTime(
      work.date.year,
      work.date.month,
      work.date.day,
      parsedTime.hour,
      parsedTime.minute,
    );
  }

  // Stable across app launches; String.hashCode is not guaranteed stable.
  static int _notificationId(String workId) {
    var hash = 0x811c9dc5;
    for (final unit in workId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash % 1000000000;
  }

  static Future<void> cancelWorkReminder(String workId) async {
    if (kIsWeb) return;
    final id = _notificationId(workId);
    await _notificationsPlugin.cancel(id);
    final settings = await Hive.openBox('settings_box');
    final ids = (settings.get('notification_scheduled_ids', defaultValue: <dynamic>[]) as List)
        .map((value) => value.toString()).toSet();
    ids.remove(id.toString());
    await settings.put('notification_scheduled_ids', ids.toList());
  }
}
