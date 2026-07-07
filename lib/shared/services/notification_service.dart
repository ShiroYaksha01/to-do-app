import 'dart:async';
import 'dart:developer';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Stream to listen to notification taps for deep linking
  final StreamController<String?> selectNotificationStream =
      StreamController<String?>.broadcast();

  Future<void> init() async {
    // 1. Initialize timezone data
    tz.initializeTimeZones();
    // Fallback timezone initialization
    try {
      // Typically we'd use flutter_timezone, but fallback to a guess or UTC:
      tz.setLocalLocation(tz.getLocation('Asia/Bangkok')); // matching user's current local timezone offset (+07:00)
    } catch (e) {
      log('Could not find timezone Asia/Bangkok, falling back to UTC: $e');
      tz.setLocalLocation(tz.UTC);
    }

    // 2. Configure Android settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // 3. Combine Settings
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    // 4. Initialize plugin
    await _localNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          selectNotificationStream.add(response.payload);
        }
      },
    );
  }

  /// Request notification permission on Android 13+ (API 33+)
  Future<bool> requestPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _localNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      final bool? grantedNotification =
          await androidImplementation.requestNotificationsPermission();
      final bool? grantedExactAlarm =
          await androidImplementation.requestExactAlarmsPermission();
      return (grantedNotification ?? false) && (grantedExactAlarm ?? false);
    }
    return false;
  }

  /// Schedules a notification for a task reminder
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String taskTitle,
    required String? taskDescription,
    required DateTime reminderTime,
    required int notificationId, // Unique ID for this specific reminder
  }) async {
    if (reminderTime.isBefore(DateTime.now())) return;

    final tz.TZDateTime scheduledDate = tz.TZDateTime.from(reminderTime, tz.local);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'task_reminders_channel',
      'Task Reminders',
      channelDescription: 'Notifications for task due dates and reminders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidDetails,
    );

    await _localNotificationsPlugin.zonedSchedule(
      id: notificationId,
      title: 'Reminder: $taskTitle',
      body: taskDescription ?? 'This task is due or has a scheduled reminder.',
      scheduledDate: scheduledDate,
      notificationDetails: platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: taskId, // Send task ID as payload for deep-linking
    );
  }

  /// Cancels a specific reminder notification
  Future<void> cancelNotification(int id) async {
    await _localNotificationsPlugin.cancel(id: id);
  }

  /// Cancels all notifications for a specific task
  /// If reminders were created, they're mapped to specific notification IDs
  /// e.g. using hashCodes of the combination of taskId and reminder epoch
  Future<void> cancelTaskNotifications(String taskId, List<DateTime> reminders) async {
    for (final reminder in reminders) {
      final int id = getNotificationId(taskId, reminder);
      await cancelNotification(id);
    }
  }

  /// Helper to generate a unique 31-bit integer for SQLite / Android notification IDs
  int getNotificationId(String taskId, DateTime time) {
    return (taskId.hashCode ^ time.millisecondsSinceEpoch.hashCode) & 0x7FFFFFFF;
  }

  /// Schedules the optional Daily Summary Notification
  Future<void> scheduleDailySummary({
    required int hour,
    required int minute,
    required int pendingTasksCount,
  }) async {
    // ID 999999 for the daily summary
    const int dailySummaryId = 999999;
    await cancelNotification(dailySummaryId);

    final now = DateTime.now();
    var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    final tz.TZDateTime tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'daily_summary_channel',
      'Daily Summary',
      channelDescription: 'Daily overview of your tasks',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidDetails,
    );

    await _localNotificationsPlugin.zonedSchedule(
      id: dailySummaryId,
      title: 'Good morning! You have tasks today',
      body: 'You have $pendingTasksCount tasks active or overdue. Let\'s check them out!',
      scheduledDate: tzScheduledDate,
      notificationDetails: platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily at this time
      payload: 'daily_summary',
    );
  }

  Future<void> cancelDailySummary() async {
    await cancelNotification(999999);
  }
}
