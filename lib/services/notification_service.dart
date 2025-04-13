import 'package:flutter/foundation.dart'; // Added for kIsWeb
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

  // --- Constants for Notification IDs and Channels ---
  static const String periodChannelId = 'period_channel';
  static const String periodChannelName = 'Period Alerts';
  static const String periodChannelDesc = 'Notifications for period predictions and reminders.';

  static const int PERIOD_REMINDER_ID = 100;
  static const int OVULATION_REMINDER_ID = 101;
  static const int LATE_PERIOD_REMINDER_ID = 102;
  // Add other specific IDs if needed (e.g., water reminders start from 200?)
  static const int WATER_REMINDER_BASE_ID = 200; 

  // --- End Constants ---

  Future<void> init() async {
    // Don't run initialization on web
     if (kIsWeb) return;

    // Initialize timezone database
    tz.initializeTimeZones();
    try {
       // Attempt to set a default location if possible, otherwise use local
       // This might require user location permissions depending on the app context
       tz.setLocalLocation(tz.getLocation('America/New_York')); // Example: Use a specific timezone
    } catch (e) {
      print("Could not set specific timezone, using local: $e");
      // If setting a specific timezone fails, tz.local should still work based on device settings
    }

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
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse notificationResponse) async {
         // Handle notification tapped logic (app opened from notification)
         String? payload = notificationResponse.payload;
         if (payload != null) { 
           print('notification payload: $payload');
           // TODO: Add logic here to navigate based on payload
           // e.g., if payload == 'period_screen', navigate there.
         }
      },
       onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
  }

  Future<bool> requestPermissions() async {
     if (kIsWeb) return false;

     bool? granted = false;
     if (defaultTargetPlatform == TargetPlatform.iOS) {
       granted = await flutterLocalNotificationsPlugin
           .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
           ?.requestPermissions(
             alert: true,
             badge: true,
             sound: true,
           );
     } else if (defaultTargetPlatform == TargetPlatform.android) {
       final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
           flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
               AndroidFlutterLocalNotificationsPlugin>();
        granted = await androidImplementation?.requestNotificationsPermission();
     }
     return granted ?? false;
   }


  // --- Generic Scheduling Method --- 
  Future<void> scheduleNotification(
    int id, 
    String title, 
    String body, 
    tz.TZDateTime scheduledDateTime, 
    {
      String channelId = periodChannelId, // Default to period channel
      String channelName = periodChannelName,
      String channelDescription = periodChannelDesc,
      Importance importance = Importance.high,
      Priority priority = Priority.high,
      String? payload,
    }
  ) async {
    if (kIsWeb) return; // Notifications not supported on web

    // Ensure the scheduled time is in the future
    if (scheduledDateTime.isBefore(tz.TZDateTime.now(tz.local))) {
       print("Attempted to schedule notification in the past. Skipping ID: $id");
       return;
    }

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: importance,
      priority: priority,
      ticker: 'ticker',
      // sound: RawResourceAndroidNotificationSound('notification_sound'), // Optional custom sound
    );
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
       presentAlert: true, 
       presentBadge: true, 
       presentSound: true,
       // sound: 'notification_sound.aiff', // Optional custom sound
    );
    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id, 
        title,
        body,
        scheduledDateTime,
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload ?? channelId, // Use channelId as default payload if none provided
      );
       print("Scheduled notification ID $id for $scheduledDateTime");
     } catch (e) {
       print("Error scheduling notification ID $id: $e");
       // Handle error appropriately
     }
  }

  // --- Specific Scheduling Examples (Keep Water Reminder or Adapt) ---
  Future<void> scheduleHourlyWaterReminders({required String userName}) async {
     if (kIsWeb) return;
    // Cancel only water reminders before rescheduling
    await cancelWaterReminders(); 

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, 9); // Start at 9 AM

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

      // If the scheduled time is in the past for today, skip it.
      if (scheduledTime.isBefore(now)) {
        continue; 
      }

      // Use the generic schedule method
      await scheduleNotification(
         WATER_REMINDER_BASE_ID + hour, // Unique ID for each water reminder
         'Time to Hydrate! ', 
         messages[messageIndex % messages.length], 
         scheduledTime, 
         channelId: 'water_reminder_channel_id', 
         channelName: 'Water Reminders',
         channelDescription: 'Hourly reminders to stay hydrated',
         payload: 'water_reminder_payload',
      );
      messageIndex++;
    }
  }


  // --- Cancellation Methods ---

  Future<void> cancelNotification(int id) async {
     if (kIsWeb) return;
     await flutterLocalNotificationsPlugin.cancel(id);
     print("Cancelled notification ID: $id");
   }

  Future<void> cancelAllNotifications() async {
     if (kIsWeb) return;
     await flutterLocalNotificationsPlugin.cancelAll();
     print("Cancelled ALL notifications");
  }

   // Specific cancellation for water reminders (example)
   Future<void> cancelWaterReminders() async {
      if (kIsWeb) return;
      // Cancel notifications with IDs in the water reminder range
      print("Cancelling water reminders...");
      for (int hour = 9; hour <= 21; hour++) {
         await flutterLocalNotificationsPlugin.cancel(WATER_REMINDER_BASE_ID + hour);
      }
   }

   // Add specific cancellation for period reminders
   Future<void> cancelPeriodNotifications() async {
      if (kIsWeb) return;
      print("Cancelling period notifications...");
      await cancelNotification(PERIOD_REMINDER_ID);
      await cancelNotification(OVULATION_REMINDER_ID);
      await cancelNotification(LATE_PERIOD_REMINDER_ID);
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