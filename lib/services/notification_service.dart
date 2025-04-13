import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService _notificationService = NotificationService._internal();

  factory NotificationService() {
    return _notificationService;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Initialize timezone database
    tz.initializeTimeZones();
    // tz.setLocalLocation(tz.getLocation('YOUR_LOCAL_TIMEZONE')); // Optional: Set local timezone

    // Android Initialization Settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher'); // Use default app icon

    // iOS Initialization Settings
    final DarwinInitializationSettings initializationSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      onDidReceiveLocalNotification: (int id, String? title, String? body, String? payload) async {
        // Handle notification tapped logic when app is in the foreground for older iOS versions
      },
    );

    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
      // macOS: initializationSettingsMacOS, // Add if needed
      // linux: initializationSettingsLinux, // Add if needed
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse notificationResponse) async {
         // Handle notification tapped logic (app opened from notification)
         // Example: navigate to a specific screen
         // String? payload = notificationResponse.payload;
         // if (payload != null) { 
         //   print('notification payload: $payload');
         // }
         // SelectNotificationSubject.add(payload);
      },
       onDidReceiveBackgroundNotificationResponse: notificationTapBackground, // Requires static/top-level function
    );
  }

  Future<bool?> requestIOSPermissions() async {
      return await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    }

  Future<bool?> requestAndroidPermissions() async { 
    // For Android 13+,
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    return await androidImplementation?.requestNotificationsPermission();
  }

  // --- Scheduling Logic --- 

  Future<void> scheduleHourlyWaterReminders({required String userName}) async {
    await cancelAllNotifications(); // Clear existing reminders before scheduling new ones

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, 9); // Start at 9 AM

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'water_reminder_channel_id', // Channel ID
      'Water Reminders', // Channel Name
      channelDescription: 'Hourly reminders to stay hydrated',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'ticker',
      // sound: RawResourceAndroidNotificationSound('notification_sound'), // Optional custom sound
    );
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
       presentAlert: true, 
       presentBadge: true, 
       presentSound: true,
       // sound: 'notification_sound.aiff', // Optional custom sound
    );
    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    List<String> messages = [
      "Hey $userName, time for some H2O! ",
      "A quick water break, $userName? Your body will thank you!",
      "Hydration check, $userName! Grab a glass of water.",
      "Don't forget to sip some water, $userName! ",
      "Feeling thirsty, $userName? Water is the way to go!",
      "Keep the hydration flowing, $userName! ",
    ];
    int messageIndex = 0;

    // Schedule notifications from 9 AM to 9 PM (adjust as needed)
    for (int hour = 9; hour <= 21; hour += 2) { // Schedule every 2 hours
       scheduledTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour);

       // If the scheduled time is in the past for today, schedule it for the next day
       if (scheduledTime.isBefore(now)) {
         // Let's just skip past reminders for today instead of scheduling for tomorrow morning
         // scheduledTime = scheduledTime.add(const Duration(days: 1));
          continue; 
       }

      await flutterLocalNotificationsPlugin.zonedSchedule(
        hour, // Use hour as unique ID for today's reminders
        'Time to Hydrate! ', 
        messages[messageIndex % messages.length], // Cycle through messages
        scheduledTime,
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // Repeat daily at this time (handled by rescheduling daily)
        payload: 'water_reminder_payload', // Optional data
      );
      messageIndex++;
    }
  }

  Future<void> cancelAllNotifications() async {
    await flutterLocalNotificationsPlugin.cancelAll();
  }
}

// Top-level or static function for background handling
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  // Handle notification tap when the app is in the background or terminated
  print('notification(${notificationResponse.id}) action tapped: '
      '${notificationResponse.actionId} with'
      ' payload: ${notificationResponse.payload}');
  // You could potentially store the payload or trigger background tasks here
  // IMPORTANT: Avoid heavy computations or UI updates here.
} 