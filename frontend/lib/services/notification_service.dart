import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iOS = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: iOS);

    await _notifications.initialize(settings);
    tz.initializeTimeZones();
  }

  Future<void> showBookingNotification(String title, String body) async {
    const android = AndroidNotificationDetails(
      'bookings',
      'Booking Notifications',
      channelDescription: 'Notifications for booking requests and updates',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const platform = NotificationDetails(android: android, iOS: DarwinNotificationDetails());

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      platform,
    );
  }

  Future<void> scheduleReminder(int id, String title, String body, DateTime scheduledDate) async {
    final tz.TZDateTime tzDate = tz.TZDateTime.from(scheduledDate, tz.local);

    const android = AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Booking reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tzDate,
      const NotificationDetails(android: android, iOS: DarwinNotificationDetails()),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}