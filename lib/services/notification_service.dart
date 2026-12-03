import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/shift.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  NotificationService._internal();

  Future<void> initialize() async {
    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        // App opened from reminder notification
      },
    );

    // Request permissions on Android 13+
    await requestPermissions();
  }

  Future<void> requestPermissions() async {
    final androidImpl = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      await androidImpl.requestExactAlarmsPermission();
    }
  }

  int _getInNotificationId(String date) {
    return (date.hashCode.abs() % 100000) * 2;
  }

  int _getOutNotificationId(String date) {
    return (date.hashCode.abs() % 100000) * 2 + 1;
  }

  Future<void> scheduleShiftReminders(Shift shift) async {
    if (shift.isOffDay) return;

    final parsedDate = DateTime.tryParse(shift.date);
    if (parsedDate == null) return;

    // Parse shift start: HH:mm
    final startParts = shift.startTime.split(':');
    if (startParts.length == 2) {
      final startHour = int.tryParse(startParts[0]) ?? 8;
      final startMinute = int.tryParse(startParts[1]) ?? 30;

      // 10 minutes after start
      final inAlarmDateTime = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        startHour,
        startMinute + 10,
      );

      if (inAlarmDateTime.isAfter(DateTime.now())) {
        await _scheduleSingleAlarm(
          id: _getInNotificationId(shift.date),
          title: 'Office Fingerprint Attendance',
          body: "Don't forget to mark your Morning In office fingerprint!",
          scheduledDate: inAlarmDateTime,
        );
      }
    }

    // Parse shift end: HH:mm
    final endParts = shift.endTime.split(':');
    if (endParts.length == 2) {
      final endHour = int.tryParse(endParts[0]) ?? 17;
      final endMinute = int.tryParse(endParts[1]) ?? 30;

      // If cross-midnight, end time is on next calendar day (+1 day)
      final outDate = shift.isCrossMidnight
          ? parsedDate.add(const Duration(days: 1))
          : parsedDate;

      // 10 minutes after end
      final outAlarmDateTime = DateTime(
        outDate.year,
        outDate.month,
        outDate.day,
        endHour,
        endMinute + 10,
      );

      if (outAlarmDateTime.isAfter(DateTime.now())) {
        await _scheduleSingleAlarm(
          id: _getOutNotificationId(shift.date),
          title: 'Shift Completed',
          body: "Shift ended! Remember to scan your Evening Out fingerprint.",
          scheduledDate: outAlarmDateTime,
        );
      }
    }
  }

  Future<void> _scheduleSingleAlarm({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'attendance_alarms',
      'Attendance Reminders',
      channelDescription: 'Single 10-minute reminders for fingerprint attendance',
      importance: Importance.high,
      priority: Priority.high,
      playSound: false,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzDateTime,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelInReminder(String date) async {
    await _notificationsPlugin.cancel(id: _getInNotificationId(date));
  }

  Future<void> cancelOutReminder(String date) async {
    await _notificationsPlugin.cancel(id: _getOutNotificationId(date));
  }
}
