import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isPeriodTrackerSection = false;
  
  bool get isPeriodTrackerSection => _isPeriodTrackerSection;

  void setToPeriodTrackerTheme(bool value) {
    _isPeriodTrackerSection = value;
    notifyListeners();
  }
} 