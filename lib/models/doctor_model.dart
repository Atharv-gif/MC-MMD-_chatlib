import 'package:flutter/material.dart';

class Doctor {
  final String name;
  final double rating;
  final int experience;
  final String location;
  final int? discount;
  final List<int> unavailableWeekdays; // e.g., [DateTime.saturday, DateTime.sunday]
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final TimeOfDay lunchStartTime;
  final TimeOfDay lunchEndTime;

  Doctor({
    required this.name,
    required this.rating,
    required this.experience,
    required this.location,
    this.discount,
    required this.unavailableWeekdays,
    required this.startTime,
    required this.endTime,
    required this.lunchStartTime,
    required this.lunchEndTime,
  });
}
