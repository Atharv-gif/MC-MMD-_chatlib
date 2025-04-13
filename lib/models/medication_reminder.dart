import 'package:flutter/material.dart';

class MedicationReminder {
  final int? id;
  final String name;
  // Frequency: 'Daily' or comma-separated weekday integers (e.g., '1,3,5' for Mon, Wed, Fri)
  final String frequency;
  final TimeOfDay time;
  final DateTime startDate;
  final int durationDays; // How many days the reminder should run for
  final bool isActive; // To easily toggle reminders on/off

  MedicationReminder({
    this.id,
    required this.name,
    required this.frequency,
    required this.time,
    required this.startDate,
    required this.durationDays,
    this.isActive = true,
  });

  // Convert a MedicationReminder object into a Map object
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'frequency': frequency,
      'time': '${time.hour}:${time.minute}', // Store time as HH:MM string
      'startDate': startDate.toIso8601String(), // Store date as ISO8601 string
      'durationDays': durationDays,
      'isActive': isActive ? 1 : 0, // Store boolean as integer (1 for true, 0 for false)
    };
  }

  // Extract a MedicationReminder object from a Map object
  factory MedicationReminder.fromMap(Map<String, dynamic> map) {
    final timeParts = (map['time'] as String).split(':');
    return MedicationReminder(
      id: map['id'] as int?,
      name: map['name'] as String,
      frequency: map['frequency'] as String,
      time: TimeOfDay(hour: int.parse(timeParts[0]), minute: int.parse(timeParts[1])),
      startDate: DateTime.parse(map['startDate'] as String),
      durationDays: map['durationDays'] as int,
      isActive: (map['isActive'] as int) == 1,
    );
  }

  // Optional: Implement toString for easy debugging
  @override
  String toString() {
    return 'MedicationReminder{id: $id, name: $name, frequency: $frequency, time: $time, startDate: $startDate, durationDays: $durationDays, isActive: $isActive}';
  }

  // Copy with new values
   MedicationReminder copyWith({
    int? id,
    String? name,
    String? frequency,
    TimeOfDay? time,
    DateTime? startDate,
    int? durationDays,
    bool? isActive,
  }) {
    return MedicationReminder(
      id: id ?? this.id,
      name: name ?? this.name,
      frequency: frequency ?? this.frequency,
      time: time ?? this.time,
      startDate: startDate ?? this.startDate,
      durationDays: durationDays ?? this.durationDays,
      isActive: isActive ?? this.isActive,
    );
  }
} 