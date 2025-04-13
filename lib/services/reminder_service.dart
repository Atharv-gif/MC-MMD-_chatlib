import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/medication_reminder.dart';

class ReminderService {
  static final ReminderService _instance = ReminderService._internal();
  factory ReminderService() => _instance;
  ReminderService._internal() {
    _initializeTimezone();
  }

  static Database? _database;
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Table name and columns
  final String tableName = 'medication_reminders';
  final String colId = 'id';
  final String colName = 'name';
  final String colFrequency = 'frequency';
  final String colTime = 'time';
  final String colStartDate = 'startDate';
  final String colDurationDays = 'durationDays';
  final String colIsActive = 'isActive';

  Future<void> _initializeTimezone() async {
    tz.initializeTimeZones();
    // Optionally set the default location
    // tz.setLocalLocation(tz.getLocation('America/Detroit')); // Example
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'cc.db'); // Using existing cc.db

    // Initialize notifications plugin
    await _initializeNotifications();

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _initializeNotifications() async {
     // Initialization settings for Android
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher'); // Use your app icon

    // Initialization settings for iOS
    final DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
            onDidReceiveLocalNotification:
                (int id, String? title, String? body, String? payload) async {
              // Handle notification tapped logic here for older iOS versions
            });

     final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      // TODO: Add onDidReceiveNotificationResponse for handling notification taps
      // onDidReceiveNotificationResponse: (NotificationResponse notificationResponse) async {
      //   final String? payload = notificationResponse.payload;
      //   if (notificationResponse.payload != null) {
      //     debugPrint('notification payload: $payload');
      //     // Navigate to reminder details or relevant screen
      //   }
      // }
    );

    // Request permissions for iOS/macOS if needed (Android 13+ handles this differently)
    // Consider using a permission handler package for better cross-platform handling
     await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
     await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

      // Request Notification Permissions for Android 13+
      // You might need to handle this explicitly in your UI
      // final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
      //     flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
      //         AndroidFlutterLocalNotificationsPlugin>();
      // final bool? granted = await androidImplementation?.requestNotificationsPermission();
      // print("Android Notification Permission Granted: $granted");

  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
        $colId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colName TEXT NOT NULL,
        $colFrequency TEXT NOT NULL,
        $colTime TEXT NOT NULL,
        $colStartDate TEXT NOT NULL,
        $colDurationDays INTEGER NOT NULL,
        $colIsActive INTEGER NOT NULL
      )
    ''');
  }

  // --- CRUD Operations ---

  Future<int> addReminder(MedicationReminder reminder) async {
    final db = await database;
    // Ensure ID is null for insertion
    final reminderToInsert = reminder.copyWith(id: null);
    int id = await db.insert(tableName, reminderToInsert.toMap());
    final newReminder = reminder.copyWith(id: id);
    await scheduleNotifications(newReminder);
    print("Reminder added with ID: $id and scheduled.");
    return id;
  }

  Future<List<MedicationReminder>> getReminders() async {
    final db = await database;
    // Ensure the table exists before querying
    await _onCreate(db, 1); // Safe to call multiple times
    final List<Map<String, dynamic>> maps = await db.query(tableName, orderBy: '$colStartDate DESC, $colTime ASC');

    return List.generate(maps.length, (i) {
      return MedicationReminder.fromMap(maps[i]);
    });
  }

   Future<MedicationReminder?> getReminder(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      where: '$colId = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return MedicationReminder.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateReminder(MedicationReminder reminder) async {
    if (reminder.id == null) {
      print("Error: Cannot update reminder with null ID.");
      return 0;
    }
    final db = await database;
    await cancelNotifications(reminder.id!); // Cancel old notifications
    int count = await db.update(
      tableName,
      reminder.toMap(),
      where: '$colId = ?',
      whereArgs: [reminder.id],
    );
    if (reminder.isActive) {
       await scheduleNotifications(reminder); // Reschedule if active
       print("Reminder updated and rescheduled: ID ${reminder.id}");
    } else {
       print("Reminder updated and is inactive: ID ${reminder.id}");
    }
    return count;
  }

  Future<int> deleteReminder(int id) async {
    final db = await database;
    await cancelNotifications(id); // Cancel notifications before deleting
    int count = await db.delete(
      tableName,
      where: '$colId = ?',
      whereArgs: [id],
    );
    print("Reminder deleted and notifications cancelled: ID $id, Count: $count");
    return count;
  }

  // --- Notification Scheduling Logic ---

  Future<void> scheduleNotifications(MedicationReminder reminder) async {
    if (!reminder.isActive || reminder.id == null) return;

    await _initializeTimezone(); // Ensure timezone is initialized
    final tz.Location location = tz.local; // Use the device's local timezone

    final now = tz.TZDateTime.now(location);
    final reminderTime = reminder.time;
    final startDate = reminder.startDate;
    final endDate = startDate.add(Duration(days: reminder.durationDays));

    // Android notification details
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'medication_channel_id', // Channel ID
        'Medication Reminders', // Channel Name
        channelDescription: 'Channel for medication reminder notifications',
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'ticker', // Optional ticker text
         sound: RawResourceAndroidNotificationSound('notification_sound'), // Optional: custom sound
        playSound: true,
    );
    // iOS notification details
    const DarwinNotificationDetails darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        // sound: 'custom_sound.aiff' // Optional: custom sound
    );

    const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails, iOS: darwinDetails);

    print("Scheduling notifications for: ${reminder.name} (ID: ${reminder.id})");
    print("Start: $startDate, End: $endDate, Time: ${reminder.time}, Freq: ${reminder.frequency}");


    // Calculate the first notification time
    tz.TZDateTime scheduledDate = tz.TZDateTime(location, startDate.year, startDate.month, startDate.day, reminderTime.hour, reminderTime.minute);

    // Adjust start date if it's in the past for the first notification
    if (scheduledDate.isBefore(now)) {
       // If the first day's time is already past, schedule for the next day
       // Or if the start date itself is today but time is past
        if (startDate.day == now.day && startDate.month == now.month && startDate.year == now.year) {
             // If start date is today, but time has passed, schedule starting tomorrow IF duration allows
             if (endDate.isAfter(now.add(Duration(days: 1)))) {
                 scheduledDate = tz.TZDateTime(location, now.year, now.month, now.day + 1, reminderTime.hour, reminderTime.minute);
             } else {
                 print("Reminder duration already passed for today.");
                 return; // Duration doesn't cover tomorrow
             }
        } else {
            // Start date is in the past, find the *next* valid scheduled time from today
            scheduledDate = tz.TZDateTime(location, now.year, now.month, now.day, reminderTime.hour, reminderTime.minute);
            if (scheduledDate.isBefore(now)) {
                scheduledDate = scheduledDate.add(Duration(days: 1));
            }
        }
    }

    // Ensure we don't schedule past the end date
    if (scheduledDate.isAfter(endDate)) {
       print("Calculated first schedule date is after the end date.");
       return;
    }


    // Schedule based on frequency
    DateTimeComponents? dateTimeComponents;
    if (reminder.frequency == "Daily") {
        dateTimeComponents = DateTimeComponents.time; // Match time daily
    } else if (reminder.frequency == "Weekly") {
        dateTimeComponents = DateTimeComponents.dayOfWeekAndTime; // Match day of week and time
    } else {
       // Handle other frequencies like "Specific days" or custom intervals if needed
       print("Unsupported frequency for recurring notification: ${reminder.frequency}. Scheduling only first instance.");
       // Fallback to scheduling just the first occurrence if frequency logic isn't implemented
    }


    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        reminder.id!, // Use reminder's DB id as notification id
        'Medication Reminder', // Notification title
        'Time to take your ${reminder.name}', // Notification body
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: dateTimeComponents,
        payload: 'reminder_${reminder.id}', // Optional payload
      );
      print("Scheduled notification for ${reminder.name} at $scheduledDate with recurrence: $dateTimeComponents");

       // TODO: Handle duration properly - zonedSchedule with matchDateTimeComponents might run indefinitely.
       // Need to schedule multiple individual notifications or cancel manually after duration.
       // For simplicity now, it schedules recurring based on frequency indefinitely.
       // A more robust solution would involve calculating all specific dates within the duration
       // and scheduling individual zonedSchedule calls for each, or implementing a background task
       // to manage scheduling and cleanup.

    } catch (e) {
       print("Error scheduling notification: $e");
       // Handle potential timezone errors or scheduling errors
    }

  }

  Future<void> cancelNotifications(int reminderId) async {
    try {
      await flutterLocalNotificationsPlugin.cancel(reminderId);
      print("Cancelled notifications for reminder ID: $reminderId");
    } catch (e) {
      print("Error cancelling notification for ID $reminderId: $e");
    }
  }

   // Helper to get pending notifications (for debugging)
   Future<void> checkPendingNotifications() async {
       final List<PendingNotificationRequest> pendingNotificationRequests =
           await flutterLocalNotificationsPlugin.pendingNotificationRequests();
        print('Pending notifications: ${pendingNotificationRequests.length}');
       for (var req in pendingNotificationRequests) {
           print('ID: ${req.id}, Title: ${req.title}, Body: ${req.body}, Payload: ${req.payload}');
       }
   }
} 