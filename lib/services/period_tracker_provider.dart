import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting

class PeriodData {
  DateTime? lastPeriodDate;
  int cycleLength; // Average cycle length in days
  int periodLength; // Average period length in days

  PeriodData({
    this.lastPeriodDate,
    this.cycleLength = 28,
    this.periodLength = 5,
  });

  DateTime? get estimatedNextPeriodDate {
    if (lastPeriodDate == null) return null;
    return lastPeriodDate!.add(Duration(days: cycleLength));
  }

  // Basic fertile window estimation (very simplified)
  DateTime? get estimatedFertileWindowStart {
    if (estimatedNextPeriodDate == null) return null;
    // Roughly 14 days before next period, window starts a few days before
    return estimatedNextPeriodDate!.subtract(const Duration(days: 14 + 3)); 
  }

  DateTime? get estimatedFertileWindowEnd {
     if (estimatedNextPeriodDate == null) return null;
     // Roughly 14 days before next period (ovulation), window ends a day after
    return estimatedNextPeriodDate!.subtract(const Duration(days: 14 - 1));
  }

  bool isDateInFertileWindow(DateTime date) {
    final start = estimatedFertileWindowStart;
    final end = estimatedFertileWindowEnd;
    if (start == null || end == null) return false;
    // Normalize dates to compare dates only (ignore time)
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final normalizedStart = DateTime(start.year, start.month, start.day);
    final normalizedEnd = DateTime(end.year, end.month, end.day);
    return !normalizedDate.isBefore(normalizedStart) && !normalizedDate.isAfter(normalizedEnd);
  }

  bool isDateInPeriod(DateTime date) {
    if (lastPeriodDate == null) return false;
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final normalizedStart = DateTime(lastPeriodDate!.year, lastPeriodDate!.month, lastPeriodDate!.day);
    final normalizedEnd = normalizedStart.add(Duration(days: periodLength - 1));
    return !normalizedDate.isBefore(normalizedStart) && !normalizedDate.isAfter(normalizedEnd);
  }
}

class PeriodTrackerProvider extends ChangeNotifier {
  static const String _lastDateKey = 'lastPeriodDate';
  static const String _cycleLengthKey = 'cycleLength';
  static const String _periodLengthKey = 'periodLength';

  PeriodData _periodData = PeriodData();
  PeriodData get periodData => _periodData;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  PeriodTrackerProvider() {
    loadPeriodData();
  }

  Future<void> loadPeriodData() async {
    _isLoading = true;
    notifyListeners();
    
    final prefs = await SharedPreferences.getInstance();
    final lastDateMillis = prefs.getInt(_lastDateKey);
    final cycleLength = prefs.getInt(_cycleLengthKey) ?? 28;
    final periodLength = prefs.getInt(_periodLengthKey) ?? 5;

    _periodData = PeriodData(
      lastPeriodDate: lastDateMillis != null ? DateTime.fromMillisecondsSinceEpoch(lastDateMillis) : null,
      cycleLength: cycleLength,
      periodLength: periodLength,
    );

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateLastPeriodDate(DateTime date) async {
    _periodData.lastPeriodDate = date;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastDateKey, date.millisecondsSinceEpoch);
    notifyListeners();
  }

  Future<void> updateCycleLength(int length) async {
    if (length < 15 || length > 60) return; // Basic validation
    _periodData.cycleLength = length;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_cycleLengthKey, length);
    notifyListeners();
  }

   Future<void> updatePeriodLength(int length) async {
    if (length < 1 || length > 15) return; // Basic validation
    _periodData.periodLength = length;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_periodLengthKey, length);
    notifyListeners();
  }

  // Helper for formatting dates
  String formatDate(DateTime? date) {
    if (date == null) return 'Not set';
    return DateFormat.yMMMd().format(date);
  }
} 