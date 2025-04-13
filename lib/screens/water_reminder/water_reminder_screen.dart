import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../settings_screen.dart'; // Import SettingsScreen
import '../../theme/app_theme.dart'; // Import AppTheme
import 'package:intl/intl.dart'; // For number formatting
import '../../services/notification_service.dart'; // Import NotificationService
import 'dart:io'; // Import Platform

class WaterReminderScreen extends StatefulWidget {
  const WaterReminderScreen({super.key});

  @override
  State<WaterReminderScreen> createState() => _WaterReminderScreenState();
}

class _WaterReminderScreenState extends State<WaterReminderScreen> {
  bool _isLoading = true;
  bool _hasRequiredData = false;
  double? _weightKg;
  double _recommendedIntakeMl = 0;
  double _currentIntakeMl = 0;
  String? _userName;
  bool _remindersEnabled = false; // Added state for reminder switch

  // Key to store today's water intake
  final String _todayIntakeKey = 'waterIntake_${DateFormat('yyyy-MM-dd').format(DateTime.now())}';

  @override
  void initState() {
    super.initState();
    _loadUserDataAndIntake();
  }

  Future<void> _loadUserDataAndIntake() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();

    // Load reminder preference
    _remindersEnabled = prefs.getBool('waterRemindersEnabled') ?? false;

    // Check if it's a new day, reset intake if necessary
    final lastIntakeDateStr = prefs.getString('lastWaterIntakeDate');
    final todayDateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (lastIntakeDateStr != todayDateStr) {
      // It's a new day, reset all previous day's keys (optional cleanup)
      // For simplicity, just reset today's key
      await prefs.setDouble(_todayIntakeKey, 0);
      await prefs.setString('lastWaterIntakeDate', todayDateStr);
      _currentIntakeMl = 0;
    } else {
      // Load today's intake
       _currentIntakeMl = prefs.getDouble(_todayIntakeKey) ?? 0;
    }

    // Load user data
    _userName = prefs.getString('userName');
    final weightString = prefs.getString('userWeight');
    // Basic check: We need at least weight for the calculation
    if (weightString != null && weightString.isNotEmpty) {
      _weightKg = double.tryParse(weightString);
      if (_weightKg != null && _weightKg! > 0) {
        _hasRequiredData = true;
        _calculateRecommendedIntake();
      } else {
         _hasRequiredData = false; // Invalid weight
      }
    } else {
      _hasRequiredData = false;
    }

    // Schedule notifications if enabled and data exists
    if (_hasRequiredData && _remindersEnabled) {
       _scheduleReminders(); // Call schedule reminders
    }

    setState(() => _isLoading = false);
  }

  void _calculateRecommendedIntake() {
    // Simple formula: Weight (kg) * 30 ml
    // This can be refined later with age, sex, activity level etc.
    if (_weightKg != null) {
      _recommendedIntakeMl = _weightKg! * 30;
    }
  }

  Future<void> _addWater(double amountMl) async {
    setState(() {
      _currentIntakeMl += amountMl;
      if (_currentIntakeMl < 0) _currentIntakeMl = 0; // Prevent negative intake
    });
    // Save updated intake
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_todayIntakeKey, _currentIntakeMl);
  }

  void _navigateToSettings() {
     Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()))
          .then((_) => _loadUserDataAndIntake()); // Reload data when returning from settings
  }

  // --- Add functions for scheduling and toggling reminders --- 
  Future<void> _scheduleReminders() async {
    // Ensure permissions are granted again (optional, but good practice)
    bool permissionsGranted = await NotificationService().requestPermissions(); // Use unified method
    // if (Platform.isIOS) {
    //    permissionsGranted = await NotificationService().requestIOSPermissions();
    // } else if (Platform.isAndroid) {
    //    // Android 13+ needs explicit permission
    //    permissionsGranted = await NotificationService().requestAndroidPermissions();
    // }
    
    // On older Android versions or if permission already granted, this should return true or not be needed
    // For web/desktop, this might behave differently (requestPermissions handles kIsWeb)
    if(!permissionsGranted) {
        // Optionally show a message if permissions are denied
        if(mounted){
           ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Notification permissions required for reminders.')),
            );
        }
        // Turn off reminders if permission denied after being enabled
        await _toggleReminders(false);
        return;
    }

    if (_userName != null && _userName!.isNotEmpty) {
      await NotificationService().scheduleHourlyWaterReminders(userName: _userName!); 
    } else {
      // Handle case where username might be missing but weight exists
      await NotificationService().scheduleHourlyWaterReminders(userName: "there"); 
    }
  }

  Future<void> _toggleReminders(bool value) async {
    setState(() {
      _remindersEnabled = value;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('waterRemindersEnabled', value);

    if (value && _hasRequiredData) {
      _scheduleReminders(); 
    } else {
      await NotificationService().cancelAllNotifications();
    }
  }
  // -----------------------------------------------------------

  // --- Helper for motivational message ---
  String _getMotivationalMessage(double progress) {
    if (progress >= 1.0) {
      return "Goal Achieved! Great job!";
    } else if (progress >= 0.75) {
      return "Almost there, keep it up!";
    } else if (progress >= 0.5) {
      return "Halfway there! You're doing great.";
    } else if (progress > 0) {
      return "Keep sipping!";
    } else {
      return "Let's start hydrating!";
    }
  }
  // --------------------------------------

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final numberFormat = NumberFormat("#,##0");

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Water Reminder'),
         backgroundColor: Colors.transparent, // Make AppBar transparent
        elevation: 0, // Remove shadow
        flexibleSpace: Container( // Add gradient or blur effect if needed
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colorScheme.surface.withOpacity(0.8), colorScheme.surface.withOpacity(0.5)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _hasRequiredData
                  ? _buildWaterTrackerUI(context, numberFormat)
                  : _buildDataMissingUI(context),
        ),
      ),
    );
  }

  Widget _buildWaterTrackerUI(BuildContext context, NumberFormat formatter) {
     final colorScheme = Theme.of(context).colorScheme;
     final progress = (_recommendedIntakeMl > 0 ? (_currentIntakeMl / _recommendedIntakeMl) : 0.0).clamp(0.0, 1.0);
     final progressPercent = (progress * 100).toStringAsFixed(0);

    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        Text(
          'Stay Hydrated${_userName != null && _userName!.isNotEmpty ? ', $_userName!' : '!'}',
          style: AppTheme.headingStyle.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.85),
                      fontSize: 20,
                    ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 30),
        // --- Progress Indicator --- 
        Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 12,
                  backgroundColor: colorScheme.primaryContainer.withOpacity(0.3),
                  valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
                ),
                Center(
                  child: Column(
                     mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                       Text(
                        '$progressPercent%',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                       const SizedBox(height: 4),
                      Text(
                        '${formatter.format(_currentIntakeMl)} ml',
                         style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                           color: colorScheme.onSurface.withOpacity(0.8),
                         ),
                      ),
                    ],
                  )
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10), // Reduced space a bit
        // --- Motivational Message --- 
        Center(
          child: Text(
             _getMotivationalMessage(progress),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colorScheme.secondary, // Use secondary color for emphasis
                fontWeight: FontWeight.w500,
              ),
             textAlign: TextAlign.center,
          ),
        ),
         const SizedBox(height: 30), // Spacing before buttons

        // --- Quick Add/Remove Buttons --- 
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Remove Button
             ElevatedButton.icon(
                onPressed: () => _addWater(-250), // Subtract 250ml
                icon: const Icon(Icons.remove),
                label: const Text("Glass (250ml)"),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                   backgroundColor: colorScheme.secondaryContainer,
                   foregroundColor: colorScheme.onSecondaryContainer,
                ),
            ),
            // Add Button
             ElevatedButton.icon(
                onPressed: () => _addWater(250), // Add 250ml
                icon: const Icon(Icons.add),
                label: const Text("Glass (250ml)"),
                 style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                   backgroundColor: colorScheme.primaryContainer,
                   foregroundColor: colorScheme.onPrimaryContainer,
                ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        // --- Reminder Toggle Switch ---
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Text(
              'Enable Reminders',
              style: AppTheme.headingStyle.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.85),
                        fontSize: 18,
                      ),
            ),
            Switch(
              value: _remindersEnabled,
              onChanged: _toggleReminders, // Use the new toggle function
              activeColor: colorScheme.primary,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            _remindersEnabled 
              ? 'You\'ll receive hydration reminders every ~2 hours between 9 AM and 9 PM.' 
              : 'Enable to receive periodic reminders to drink water.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurface.withOpacity(0.6)),
          ),
        )
        // TODO: Add notification scheduling logic here or in a service
      ],
    );
  }

  Widget _buildDataMissingUI(BuildContext context) {
     final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.settings_suggest_outlined,
              size: 80,
              color: colorScheme.primary.withOpacity(0.7),
            ),
            const SizedBox(height: 25),
            Text(
              'Personalize Your Hydration',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: colorScheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 15),
            Text(
              'Please add your details (like weight) in the Settings screen to calculate your recommended water intake.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface.withOpacity(0.8)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.settings),
              label: const Text('Go to Settings'),
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  textStyle: const TextStyle(fontSize: 16)
              ),
              onPressed: _navigateToSettings,
            ),
          ],
        ),
      ),
    );
  }
} 