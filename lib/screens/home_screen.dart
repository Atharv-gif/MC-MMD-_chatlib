import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../services/theme_provider.dart';
import 'diagnosis/diagnosis_screen.dart';
import 'medical_records/medical_records_screen.dart';
import 'period_tracker/period_tracker_screen.dart';
import 'settings_screen.dart';
import 'water_reminder/water_reminder_screen.dart';
import 'reminder_list_screen.dart';
import 'ask_question/ask_question_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = "User"; // Default name

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('userName') ?? "User"; // Load name or use default
    });
  }

  void _askMedicalQuestion(BuildContext context) {
    // Navigate to the chat screen
    _navigateToScreen(context, const AskQuestionScreen());
    // ScaffoldMessenger.of(context).showSnackBar(
    //   const SnackBar(content: Text('Ask a Medical Question - Coming Soon!'), duration: Duration(seconds: 2)),
    // );
    // TODO: Implement Ask Question functionality // - Can remove this TODO now
  }

  void _waterReminder(BuildContext context) {
     _navigateToScreen(context, const WaterReminderScreen());
    // ScaffoldMessenger.of(context).showSnackBar(
    //   const SnackBar(content: Text('Water Reminder - Coming Soon!'), duration: Duration(seconds: 2)),
    // );
    // TODO: Implement Water Reminder screen/functionality
  }

  // Placeholder function for Medication Reminder action
  // void _medicationReminder(BuildContext context) {
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     const SnackBar(content: Text('Medication Reminder - Coming Soon!'), duration: Duration(seconds: 2)),
  //   );
  //   // TODO: Implement Medication Reminder screen/functionality
  // }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    // Ensure default theme is set when HomeScreen builds (safer approach)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) { // Check if widget is still mounted
        themeProvider.setToPeriodTrackerTheme(false);
      }
    });

    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 10),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
            child: AppBar(
              backgroundColor: colorScheme.surface.withOpacity(0.3),
              elevation: 0,
              systemOverlayStyle: SystemUiOverlayStyle(
                statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark ? Brightness.light : Brightness.dark,
                statusBarBrightness: Theme.of(context).brightness,
              ),
              title: Padding(
                padding: const EdgeInsets.only(left: 8.0, top: 4.0),
                child: Image.asset(
                  'Photos/weblogo.png',
                  height: 32,
                  fit: BoxFit.contain,
                ),
              ),
              centerTitle: false,
              actions: [
                IconButton(
                  icon: Icon(
                    Icons.settings_outlined,
                    color: colorScheme.onSurface.withOpacity(0.8),
                    size: 26,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SettingsScreen()),
                    );
                  },
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0).copyWith(top: 24.0, bottom: 60.0),
            children: [
              // --- Talk to Cortico AI Section Title ---
              Padding(
                padding: const EdgeInsets.only(bottom: 20.0),
                child: Text(
                  'Talk to Cortico AI',
                  style: AppTheme.headingStyle.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.85),
                    fontSize: 20,
                  ),
                ),
              ),
              // --- Stylized Box for Mascot/Greeting/Actions ---
              FadeInUp(
                duration: const Duration(milliseconds: 500),
                delay: const Duration(milliseconds: 100),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 30.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.primary.withOpacity(0.8),
                        colorScheme.primary.withOpacity(0.6),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28.0),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withOpacity(0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // --- Mascot and Greeting Row ---
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            'Photos/cortico.png',
                            height: 110,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Text(
                              'Hi $_userName!\nHow can I help you?',
                              style: textTheme.titleLarge?.copyWith(
                                color: colorScheme.onPrimary.withOpacity(0.95),
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                fontSize: 22
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 35),
                      // --- Action Buttons (New Style) ---
                      _buildCorticoActionButton(
                        context,
                        title: 'Make My Diagnosis',
                        icon: Icons.monitor_heart_outlined,
                        onTap: () => _navigateToScreen(context, const DiagnosisScreen()),
                      ),
                      const SizedBox(height: 18),
                      _buildCorticoActionButton(
                        context,
                        title: 'Ask a Medical Question',
                        icon: Icons.quickreply_outlined,
                        onTap: () => _askMedicalQuestion(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 45),

              // --- Health Reminders and Trackers Section Title ---
              FadeInUp(
                duration: const Duration(milliseconds: 500),
                delay: const Duration(milliseconds: 400),
                child: Text(
                  'Health reminders and trackers',
                   style: AppTheme.headingStyle.copyWith(
                     color: colorScheme.onSurface.withOpacity(0.85),
                     fontSize: 20,
                   ),
                ),
              ),
              const SizedBox(height: 25),
              // --- Remaining Option Cards (Using Glass) ---
              FadeInUp(
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 500),
                 child: _buildOptionCard(
                  context,
                  title: 'Medical Records',
                  description: 'Manage health history',
                  icon: Icons.folder_shared_outlined,
                  onTap: () => _navigateToScreen(context, const MedicalRecordsScreen()),
                ),
              ),
              const SizedBox(height: 25),
              FadeInUp( 
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 600),
                 child: _buildOptionCard(
                  context,
                  title: 'Medication Reminder',
                  description: 'Never miss a dose',
                  icon: Icons.medication_outlined,
                  onTap: () => _navigateToScreen(context, const ReminderListScreen()),
                ),
              ),
              const SizedBox(height: 25),
              FadeInUp( 
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 700),
                 child: _buildOptionCard(
                  context,
                  title: 'Water Drink Reminder',
                  description: 'Stay hydrated throughout the day',
                  icon: Icons.local_drink_outlined,
                  onTap: () => _waterReminder(context),
                ),
              ),
              const SizedBox(height: 25),
              FadeInUp( 
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 800),
                 child: _buildOptionCard(
                  context,
                  title: 'Period Tracker',
                  description: 'View calendar & log cycles',
                  icon: Icons.calendar_month_outlined,
                  onTap: () async { // Make onTap async
                    // Set theme BEFORE navigating
                    Provider.of<ThemeProvider>(context, listen: false).setToPeriodTrackerTheme(true);
                    // Await navigation result
                    await _navigateToScreen(context, const PeriodTrackerScreen());
                    // Reset theme AFTER navigating back
                    if (mounted) { // Check if widget is still mounted before resetting
                      Provider.of<ThemeProvider>(context, listen: false).setToPeriodTrackerTheme(false);
                    }
                  },
                  isPeriodTrackerThemed: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // New Action Button style for Cortico Section
  Widget _buildCorticoActionButton(BuildContext context, {required String title, required IconData icon, required VoidCallback onTap}) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ElevatedButton.icon(
      icon: Icon(icon, size: 22, color: colorScheme.onPrimary),
      label: Text(title),
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary.withOpacity(0.95),
        foregroundColor: colorScheme.onPrimary,
        minimumSize: const Size(double.infinity, 54),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.0),
        ),
        elevation: 5,
        textStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.1,
        )
      ),
    );
  }

  // Standard Option Card for lower list items (using GlassContainer)
  Widget _buildOptionCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
    bool isPeriodTrackerThemed = false,
    bool isDisabled = false,
  }) {
    final baseTheme = isPeriodTrackerThemed ? AppTheme.periodTrackerTheme : Theme.of(context);
    final colorScheme = baseTheme.colorScheme;

    return Opacity(
      opacity: isDisabled ? 0.5 : 1.0,
      child: GlassContainer(
        padding: const EdgeInsets.all(0),
        borderRadius: 24,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 18.0),
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: colorScheme.primary, size: 28),
          ),
          title: Text(
            title,
            style: AppTheme.headingStyle.copyWith(color: colorScheme.onSurface, fontSize: 17, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            description,
            style: AppTheme.bodyStyle.copyWith(color: colorScheme.onSurface.withOpacity(0.65), fontSize: 14),
          ),
          trailing: isDisabled ? null : Icon(Icons.arrow_forward_ios_rounded, color: colorScheme.primary.withOpacity(0.8), size: 18),
          onTap: isDisabled ? null : onTap,
          enabled: !isDisabled,
        ),
      ),
    );
  }

  // --- Helper for Navigation (Keep existing or modify if needed) ---
  Future<void> _navigateToScreen(BuildContext context, Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }
} 