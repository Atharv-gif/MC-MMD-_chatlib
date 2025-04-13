import 'dart:convert'; // Added for jsonEncode/Decode
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting
import 'package:timezone/timezone.dart' as tz; // Added for notifications
import 'package:table_calendar/table_calendar.dart'; // Added for isSameDay

import 'notification_service.dart'; // Added for notifications

// --- New Enums and DailyLog Class ---
enum FlowLevel { none, light, moderate, heavy }
enum IntercourseType { none, protected, unprotected }

class DailyLog {
  final FlowLevel? flow;
  // final String? mood; // REMOVED
  // final List<String>? symptoms; // REMOVED
  // final IntercourseType? intercourse; // REMOVED

  DailyLog({
    this.flow,
    // this.mood,
    // this.symptoms,
    // this.intercourse,
  });

  // Method to check if the log has any data
  bool get isEmpty => flow == null;

  Map<String, dynamic> toJson() => {
        'flow': flow?.index,
        // 'mood': mood,
        // 'symptoms': symptoms,
        // 'intercourse': intercourse?.index,
      };

  factory DailyLog.fromJson(Map<String, dynamic> json) => DailyLog(
        flow: json['flow'] != null ? FlowLevel.values[json['flow']] : null,
        // mood: json['mood'] as String?,
        // symptoms: json['symptoms'] != null ? List<String>.from(json['symptoms']) : null,
        // intercourse: json['intercourse'] != null ? IntercourseType.values[json['intercourse']] : null,
      );
}
// --- End of New Classes ---

// --- Data Model Classes ---

// Represents a single logged period
class PeriodLog {
  final DateTime start;
  int? duration; // Duration in days (null if ongoing)

  PeriodLog({required this.start, this.duration});

  DateTime? get end {
    if (duration == null) return null;
    // Duration includes the start day, so add duration - 1
    return start.add(Duration(days: duration! - 1));
  }

  Map<String, dynamic> toJson() => {
        'start': start.toIso8601String(),
        'duration': duration,
      };

  factory PeriodLog.fromJson(Map<String, dynamic> json) => PeriodLog(
        start: DateTime.parse(json['start'] as String),
        duration: json['duration'] as int?,
      );
}

// Holds all period tracking data
class PeriodData {
  List<PeriodLog> loggedPeriods; // Store actual logged intervals
  int cycleLength; // *Calculated* average cycle length (or default)
  int periodLength; // *Calculated* average period length (or default)
  Map<String, DailyLog> dailyLogs; // Keep daily logs separate for now

  // Defaults
  static const int defaultCycleLength = 28;
  static const int defaultPeriodLength = 5;

  PeriodData({
    List<PeriodLog>? loggedPeriods,
    this.cycleLength = defaultCycleLength,
    this.periodLength = defaultPeriodLength,
    Map<String, DailyLog>? dailyLogs,
  }) : this.loggedPeriods = loggedPeriods ?? [],
       this.dailyLogs = dailyLogs ?? {};

  // --- Getters using Calculated Averages ---

  DateTime? get lastPeriodStartDate {
     // Get the start date of the most recent log
     if (loggedPeriods.isEmpty) return null;
     // Ensure sorted (should be handled by provider)
     loggedPeriods.sort((a, b) => a.start.compareTo(b.start)); 
     return loggedPeriods.last.start;
  }

  // Getter for the most recent *completed* period log
  PeriodLog? get lastCompletedPeriodLog {
    if (loggedPeriods.isEmpty) return null;
    // Sort descending to find the latest completed one first
    List<PeriodLog> sortedLogs = List.from(loggedPeriods); // Create a copy to avoid modifying the original list order here
    sortedLogs.sort((a, b) => b.start.compareTo(a.start)); 
    // Use tryFirstWhere for nullable return
    // Use cast<PeriodLog?>() to ensure the list type matches the closure expectation
    return sortedLogs.cast<PeriodLog?>().firstWhere((log) => log?.duration != null, orElse: () => null);
  }

  DateTime? get estimatedNextPeriodDate {
    final lastStart = lastPeriodStartDate;
    if (lastStart == null) return null;
    return lastStart.add(Duration(days: cycleLength));
  }

  DateTime? get estimatedOvulationDay {
    final nextDate = estimatedNextPeriodDate;
    if (nextDate == null) return null;
    return nextDate.subtract(const Duration(days: 14));
  }

  DateTime? get estimatedFertileWindowStart {
     final ovulation = estimatedOvulationDay;
     if (ovulation == null) return null;
     return ovulation.subtract(const Duration(days: 5));
  }

  DateTime? get estimatedFertileWindowEnd {
     // Fertile window ends 1 day *after* the estimated ovulation day
      final ovulation = estimatedOvulationDay;
      if (ovulation == null) return null;
      return ovulation.add(const Duration(days: 1)); 
  }

  // --- Helper Methods ---

  // Helper to normalize DateTime to midnight for date-only comparisons
  DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
  
  // Checks if a date is within any *logged* period interval
  bool isDateInLoggedPeriod(DateTime date) {
     final normalizedDate = normalizeDate(date);
     for (final log in loggedPeriods) {
        final start = normalizeDate(log.start);
        final end = log.duration != null 
            ? normalizeDate(log.start.add(Duration(days: log.duration! - 1))) 
            : normalizedDate; // If ongoing, check up to today
         // If duration is null (ongoing), consider any date from start onwards as potentially in period
         if (log.duration == null) {
           if (!normalizedDate.isBefore(start)) return true;
         } else {
           if (!normalizedDate.isBefore(start) && !normalizedDate.isAfter(end)) {
             return true;
           }
         }
     }
     return false;
  }

  // Checks if a specific date falls within the *estimated* fertile window based on averages
  bool isDateInEstimatedFertileWindow(DateTime date) {
    final start = estimatedFertileWindowStart;
    final end = estimatedFertileWindowEnd;
    if (start == null || end == null) return false;
    final normalizedDate = normalizeDate(date);
    final normalizedStart = normalizeDate(start);
    final normalizedEnd = normalizeDate(end);
    return !normalizedDate.isBefore(normalizedStart) && !normalizedDate.isAfter(normalizedEnd);
  }

  // --- Prediction Methods --- 
  // These now use the calculated/default cycleLength and periodLength

  List<DateTime> getPredictedPeriodStarts(DateTime rangeStart, DateTime rangeEnd) {
    List<DateTime> predictedStarts = [];
    final lastStart = lastPeriodStartDate;
    if (lastStart == null) return predictedStarts;

    DateTime currentPrediction = lastStart;
    while (currentPrediction.isBefore(rangeStart.subtract(Duration(days: cycleLength)))) {
      currentPrediction = currentPrediction.add(Duration(days: cycleLength));
    }
    while (!currentPrediction.isAfter(rangeEnd)) {
       if (currentPrediction.isAfter(lastStart)) { // Only predict future ones
          predictedStarts.add(currentPrediction);
       }
      currentPrediction = currentPrediction.add(Duration(days: cycleLength));
    }
    return predictedStarts;
  }

   List<DateTime> getPredictedOvulationDays(DateTime rangeStart, DateTime rangeEnd) {
     List<DateTime> predictedOvulations = [];
     List<DateTime> periodStarts = getPredictedPeriodStarts(rangeStart, rangeEnd.add(Duration(days: cycleLength)));
     // Add the next estimated one explicitly if it's not already covered
     if (estimatedNextPeriodDate != null && !periodStarts.any((d) => isSameDay(d, estimatedNextPeriodDate))) {
       periodStarts.add(estimatedNextPeriodDate!);
       periodStarts.sort();
     }

     for (final start in periodStarts) {
       final ovulationDay = start.subtract(const Duration(days: 14));
       if (!ovulationDay.isBefore(rangeStart) && !ovulationDay.isAfter(rangeEnd)) {
           predictedOvulations.add(ovulationDay);
       }
     }
     return predictedOvulations;
   }

   // Checks if a date falls within any *predicted* fertile window in a range
   bool isDateInPredictedFertileWindow(DateTime date, DateTime rangeStart, DateTime rangeEnd) {
      List<DateTime> ovulationDays = getPredictedOvulationDays(rangeStart, rangeEnd);
      if (ovulationDays.isEmpty && estimatedOvulationDay != null && !estimatedOvulationDay!.isBefore(rangeStart) && !estimatedOvulationDay!.isAfter(rangeEnd)) {
          ovulationDays.add(estimatedOvulationDay!);
      }

      final normalizedDate = normalizeDate(date); 
      for (final ovulationDay in ovulationDays) {
          final start = normalizeDate(ovulationDay.subtract(const Duration(days: 5)));
          final end = normalizeDate(ovulationDay.add(const Duration(days: 1))); // Corrected End: Ovulation + 1 day
          if (!normalizedDate.isBefore(start) && !normalizedDate.isAfter(end)) {
             return true;
          }
      }
      return false;
  }

   // Checks if a date falls within any historical (logged) or predicted period in a range
  bool isDateInAnyPeriod(DateTime date, DateTime rangeStart, DateTime rangeEnd) {
      // Check logged first
      if (isDateInLoggedPeriod(date)) return true;

      // Check predicted periods
      final normalizedDate = normalizeDate(date);
      List<DateTime> predictedStarts = getPredictedPeriodStarts(rangeStart, rangeEnd);
      for (final periodStart in predictedStarts) {
           final normalizedStart = normalizeDate(periodStart);
           final normalizedEnd = normalizedStart.add(Duration(days: periodLength - 1));
           if (!normalizedDate.isBefore(normalizedStart) && !normalizedDate.isAfter(normalizedEnd)) {
              return true;
           }
      }
      return false;
  }

  DailyLog? getLogForDate(DateTime date) {
    final key = DateFormat('yyyy-MM-dd').format(date);
    return dailyLogs[key];
  }
}

class PeriodTrackerProvider extends ChangeNotifier {
  // SharedPreferences Keys
  static const String _cycleLengthKey = 'averageCycleLength';
  static const String _periodLengthKey = 'averagePeriodLength';
  static const String _loggedPeriodsKey = 'loggedPeriodsJson';
  static const String _dailyLogsKey = 'dailyLogs';
  // -- Notification Preference Keys (Make public) --
  static const String notifyPeriodKey = 'notifyPeriodEnabled';
  static const String notifyOvulationKey = 'notifyOvulationEnabled';
  static const String notifyLateKey = 'notifyLateEnabled';

  // Date Formatter
  static final _logDateFormat = DateFormat('yyyy-MM-dd');

  PeriodData _periodData = PeriodData();
  PeriodData get periodData => _periodData;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // --- Notification Service Instance ---
  final NotificationService _notificationService = NotificationService();

  PeriodTrackerProvider() {
    loadPeriodData();
  }

  Future<void> loadPeriodData() async {
    _isLoading = true;
    notifyListeners(); // Notify listeners that loading has started

    final prefs = await SharedPreferences.getInstance();
    
    // Load logged periods (stored as List<String>)
    List<PeriodLog> loadedLogs = [];
    final logsJsonString = prefs.getString(_loggedPeriodsKey) ?? '[]'; // Default to empty JSON array
    try {
       final List<dynamic> decodedList = jsonDecode(logsJsonString);
       loadedLogs = decodedList
           .map((item) => PeriodLog.fromJson(item as Map<String, dynamic>))
           .toList();
       loadedLogs.sort((a, b) => a.start.compareTo(b.start)); // Ensure sorted
    } catch (e) {
      print("Error decoding logged periods JSON: $e");
      loadedLogs = []; // Start fresh if decoding fails
    }

    // Load calculated averages (or use defaults)
    final loadedCycleLength = prefs.getInt(_cycleLengthKey) ?? PeriodData.defaultCycleLength;
    final loadedPeriodLength = prefs.getInt(_periodLengthKey) ?? PeriodData.defaultPeriodLength;

    // Load daily logs (stored as Map<String, String> -> dateString: jsonString)
    final dailyLogsJsonString = prefs.getString(_dailyLogsKey) ?? '{}';
    Map<String, DailyLog> dailyLogs = {};
    try {
      final Map<String, dynamic> decodedMap = jsonDecode(dailyLogsJsonString);
      dailyLogs = decodedMap.map((key, value) {
        try {
          // Ensure the value is treated as a map before decoding
          if (value is String) {
             return MapEntry(key, DailyLog.fromJson(jsonDecode(value) as Map<String, dynamic>));
          } else if (value is Map) {
             return MapEntry(key, DailyLog.fromJson(value.cast<String, dynamic>()));
          } else {
            print("Warning: Invalid data type for daily log key '$key'. Skipping.");
            return MapEntry(key, DailyLog()); // Return empty log or handle error
          }
        } catch (e) {
          print("Error decoding daily log for key '$key': $e");
          return MapEntry(key, DailyLog()); // Return empty log on error
        }
      }).map((key, value) => MapEntry(key, value as DailyLog)) // Ensure value is DailyLog
      .cast<String, DailyLog>(); // Final cast needed for type safety
    } catch (e) {
      print("Error decoding daily logs JSON: $e");
      // Handle error, e.g., initialize with empty map or default data
      dailyLogs = {};
    }

    _periodData = PeriodData(
      loggedPeriods: loadedLogs,
      cycleLength: loadedCycleLength,
      periodLength: loadedPeriodLength,
      dailyLogs: dailyLogs,
    );

    _isLoading = false;
    notifyListeners(); // Notify that loading is complete and data is ready
    // --- Reschedule notifications after loading data ---
    await _rescheduleNotifications(); 
  }

  // --- Update Methods ---

  // --- Logging Methods ---

  Future<void> logPeriodStart(DateTime date) async {
    final normalizedDate = normalizeDate(date);
    
    // Prevent logging start if it overlaps with an existing log
    if (_periodData.loggedPeriods.any((log) {
        final start = normalizeDate(log.start);
        final end = log.end != null ? normalizeDate(log.end!) : null;
        if (end == null) { 
          return !normalizedDate.isBefore(start);
        } else { 
          return !normalizedDate.isBefore(start) && !normalizedDate.isAfter(end);
        }
    })) {
       print("Cannot log start date - overlaps with existing period.");
       return;
    }
    
    if (_periodData.loggedPeriods.any((log) => log.duration == null)) {
       print("Cannot log new start date - an existing period is still ongoing.");
       return;
     }

    _periodData.loggedPeriods.add(PeriodLog(start: normalizedDate, duration: null));
    _periodData.loggedPeriods.sort((a, b) => a.start.compareTo(b.start));

    await _saveLoggedPeriods();
    _recalculateAverages(); 
    await _rescheduleNotifications(); 
  }

  Future<void> logPeriodEnd(DateTime date) async {
    final normalizedEndDate = normalizeDate(date);
    
    PeriodLog? ongoingLog;
    int ongoingLogIndex = -1;
    for(int i = _periodData.loggedPeriods.length - 1; i >= 0; i--) {
       if (_periodData.loggedPeriods[i].duration == null) {
          ongoingLog = _periodData.loggedPeriods[i];
          ongoingLogIndex = i;
          break;
       }
    }

    if (ongoingLog == null) {
       print("Cannot log end date - no ongoing period found.");
       return;
    }

    final normalizedStartDate = normalizeDate(ongoingLog.start);

    if (normalizedEndDate.isBefore(normalizedStartDate)) {
        print("Cannot log end date - end date is before start date.");
        return;
    }

    int duration = normalizedEndDate.difference(normalizedStartDate).inDays + 1;
    _periodData.loggedPeriods[ongoingLogIndex].duration = duration; 

    await _saveLoggedPeriods();
    _recalculateAverages(); 
    await _rescheduleNotifications();
  }

  Future<void> removePeriodLog(DateTime startDate) async {
    final normalizedDate = normalizeDate(startDate);
    int initialLength = _periodData.loggedPeriods.length;
    _periodData.loggedPeriods.removeWhere((log) => normalizeDate(log.start) == normalizedDate);

    if (_periodData.loggedPeriods.length < initialLength) {
      await _saveLoggedPeriods();
      _recalculateAverages();
      await _rescheduleNotifications();
    } else {
       print("Could not find period log starting on $normalizedDate to remove.");
    }
  }

  Future<void> logDailyData(DateTime date, DailyLog log) async {
    final dateKey = _logDateFormat.format(date);
    
    if (log.isEmpty) {
      // If the log is empty, remove the entry if it exists
      if (_periodData.dailyLogs.containsKey(dateKey)) {
        _periodData.dailyLogs.remove(dateKey);
      } else {
        return; // Nothing to remove, nothing to add
      }
    } else {
       _periodData.dailyLogs[dateKey] = log;
    }

    await _saveDailyLogs();
    notifyListeners();
  }

  // --- Private Helper Methods ---

  // Saves the entire dailyLogs map to SharedPreferences
  Future<void> _saveDailyLogs() async {
    final prefs = await SharedPreferences.getInstance();
    // Convert DailyLog objects to JSON strings before saving the map
    final Map<String, String> logsToSave = _periodData.dailyLogs.map((key, log) {
      return MapEntry(key, jsonEncode(log.toJson()));
    });
    await prefs.setString(_dailyLogsKey, jsonEncode(logsToSave));
  }

  // --- Recalculation Logic ---

  // Calculates averages based on last 5 completed cycles and updates _periodData
  void _recalculateAverages({bool notify = true}) {
      bool changed = false;
      int calculatedCycleLength = _calculateAverageCycleLength();
      int calculatedPeriodLength = _calculateAveragePeriodDuration();

       if (calculatedCycleLength != _periodData.cycleLength) {
         _periodData.cycleLength = calculatedCycleLength;
         _saveCycleLength(calculatedCycleLength); // Save the new average
         changed = true;
       }
       if (calculatedPeriodLength != _periodData.periodLength) {
         _periodData.periodLength = calculatedPeriodLength;
         _savePeriodLength(calculatedPeriodLength); // Save the new average
         changed = true;
       }
       
       if (changed && notify) {
         notifyListeners();
       }
  }

  // Calculates average cycle length from the last 5 completed cycles
  int _calculateAverageCycleLength() {
    final completedLogs = _periodData.loggedPeriods.where((log) => log.duration != null).toList();
    completedLogs.sort((a, b) => a.start.compareTo(b.start)); // Ensure sorted

    if (completedLogs.length < 2) {
      return PeriodData.defaultCycleLength; // Not enough data
    }

    List<int> cycleLengths = [];
    int count = 0;
    for (int i = completedLogs.length - 1; i >= 1 && count < 5; i--) {
       final diff = completedLogs[i].start.difference(completedLogs[i - 1].start).inDays;
       if (diff > 0) { // Basic validation
         cycleLengths.add(diff);
         count++;
       }
    }

    if (cycleLengths.isEmpty) return PeriodData.defaultCycleLength;

    final avgDays = (cycleLengths.reduce((a, b) => a + b) / cycleLengths.length).round();

    // Apply reasonable bounds
    int finalLength = avgDays.clamp(15, 60);
    print("Recalculated average cycle length (last ${cycleLengths.length}): $finalLength days");
    return finalLength;
  }

  // Calculates average period duration from the last 5 completed cycles
  int _calculateAveragePeriodDuration() {
     final completedLogs = _periodData.loggedPeriods.where((log) => log.duration != null).toList();
     completedLogs.sort((a, b) => a.start.compareTo(b.start));

     if (completedLogs.isEmpty) {
       return PeriodData.defaultPeriodLength;
     }

     List<int> durations = [];
     int count = 0;
     for (int i = completedLogs.length - 1; i >= 0 && count < 5; i--) {
       if (completedLogs[i].duration! > 0) { // Basic validation
         durations.add(completedLogs[i].duration!);
         count++;
       }
     }

     if (durations.isEmpty) return PeriodData.defaultPeriodLength;

     final avgDays = (durations.reduce((a, b) => a + b) / durations.length).round();

     // Apply reasonable bounds
     int finalLength = avgDays.clamp(1, 15);
     print("Recalculated average period length (last ${durations.length}): $finalLength days");
     return finalLength;
  }

  // --- Private Save Methods ---
  Future<void> _saveLoggedPeriods() async {
     final prefs = await SharedPreferences.getInstance();
     final logsJsonString = jsonEncode(_periodData.loggedPeriods.map((log) => log.toJson()).toList());
     await prefs.setString(_loggedPeriodsKey, logsJsonString);
  }

  Future<void> _saveCycleLength(int length) async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.setInt(_cycleLengthKey, length);
     print("Saved average cycle length: $length");
  }

  Future<void> _savePeriodLength(int length) async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.setInt(_periodLengthKey, length);
     print("Saved average period length: $length");
  }

  // Helper for formatting dates (can be moved to UI layer if preferred)
  String formatDate(DateTime? date) {
    if (date == null) return 'Not set';
    return DateFormat.yMMMd().format(date); // e.g., Jan 23, 2024
  }

  // --- Notification Scheduling Logic ---
  Future<void> _rescheduleNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Get notification preferences (use public keys)
    final bool notifyPeriod = prefs.getBool(notifyPeriodKey) ?? true;
    final bool notifyOvulation = prefs.getBool(notifyOvulationKey) ?? true;
    final bool notifyLate = prefs.getBool(notifyLateKey) ?? true;

    // Cancel existing period-related notifications first
    await _notificationService.cancelPeriodNotifications();

    final nextPeriodDate = _periodData.estimatedNextPeriodDate;
    final ovulationDate = _periodData.estimatedOvulationDay;

    // 1. Schedule Period Reminder (2 days before)
    if (notifyPeriod && nextPeriodDate != null) {
      final reminderTime = nextPeriodDate.subtract(const Duration(days: 2));
      // Schedule for 9 AM on that day - Use TZDateTime constructor directly
      final tzReminderTime = tz.TZDateTime(
        tz.local, // Use the local timezone
        reminderTime.year,
        reminderTime.month,
        reminderTime.day,
        9, // Hour
        0, // Minute
      );
      
      if (tzReminderTime.isAfter(tz.TZDateTime.now(tz.local))) { 
         await _notificationService.scheduleNotification(
            NotificationService.PERIOD_REMINDER_ID,
            'Upcoming Period',
            'Your period is expected in 2 days.',
            tzReminderTime, 
            payload: 'period_screen', 
          );
      }
    }

    // 2. Schedule Ovulation Reminder (Day of)
    if (notifyOvulation && ovulationDate != null) {
       // Schedule for 9 AM on that day - Use TZDateTime constructor directly
       final tzOvulationTime = tz.TZDateTime(
         tz.local,
         ovulationDate.year,
         ovulationDate.month,
         ovulationDate.day,
         9, // Hour
         0, // Minute
       );

       if (tzOvulationTime.isAfter(tz.TZDateTime.now(tz.local))) {
          await _notificationService.scheduleNotification(
            NotificationService.OVULATION_REMINDER_ID,
            'Estimated Ovulation',
            'Today is your estimated ovulation day.',
            tzOvulationTime, 
            payload: 'period_screen',
          );
       }
    }

    // 3. Schedule Late Period Reminder (1 day after expected start)
    if (notifyLate && nextPeriodDate != null) {
      final lateTime = nextPeriodDate.add(const Duration(days: 1));
      // Schedule for 9 AM on that day - Use TZDateTime constructor directly
       final tzLateTime = tz.TZDateTime(
         tz.local,
         lateTime.year,
         lateTime.month,
         lateTime.day,
         9, // Hour
         0, // Minute
       );

      bool periodLoggedAroundExpected = _periodData.loggedPeriods.any((d) {
          final normalizedLogged = normalizeDate(d.start);
          final normalizedExpected = normalizeDate(nextPeriodDate);
          return !normalizedLogged.isBefore(normalizedExpected);
      });

      if (!periodLoggedAroundExpected && tzLateTime.isAfter(tz.TZDateTime.now(tz.local))) { 
        await _notificationService.scheduleNotification(
          NotificationService.LATE_PERIOD_REMINDER_ID,
          'Period Expected',
          'Your period was expected yesterday. Log it if it started!',
          tzLateTime, 
          payload: 'period_screen',
        );
      }
    }
  }
  // --- End Notification Scheduling Logic ---

   // --- Methods to Update Notification Preferences (called from Settings screen) ---
   Future<void> setNotifyPeriod(bool enabled) async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.setBool(notifyPeriodKey, enabled); // Use public key
     await _rescheduleNotifications(); 
     notifyListeners(); 
   }

    Future<void> setNotifyOvulation(bool enabled) async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.setBool(notifyOvulationKey, enabled); // Use public key
     await _rescheduleNotifications();
     notifyListeners();
   }

    Future<void> setNotifyLate(bool enabled) async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.setBool(notifyLateKey, enabled); // Use public key
     await _rescheduleNotifications();
     notifyListeners();
   }
} 