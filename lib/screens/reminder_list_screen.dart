import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For date/time formatting
import 'dart:ui'; // Import for ImageFilter
import 'package:flutter/services.dart'; // Import for SystemUiOverlayStyle

import '../models/medication_reminder.dart';
import '../services/reminder_service.dart';
import 'add_edit_reminder_screen.dart'; // Import the screen
import '../../widgets/glass_container.dart'; // Import GlassContainer
import '../../theme/app_theme.dart'; // Import AppTheme

class ReminderListScreen extends StatefulWidget {
  const ReminderListScreen({super.key});

  @override
  State<ReminderListScreen> createState() => _ReminderListScreenState();
}

class _ReminderListScreenState extends State<ReminderListScreen> {
  final ReminderService _reminderService = ReminderService();
  late Future<List<MedicationReminder>> _remindersFuture;

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  void _loadReminders() {
    setState(() {
      _remindersFuture = _reminderService.getReminders();
      // For debugging:
      // _reminderService.checkPendingNotifications();
    });
  }

  void _navigateToAddEditScreen({MedicationReminder? reminder}) async {
    // Navigate to the AddEditReminderScreen
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        // Pass the existing reminder if editing, or null if adding
        builder: (context) => AddEditReminderScreen(reminder: reminder),
      ),
    );

    // If the AddEdit screen returned true, it means a change was made
    // (saved or deleted), so reload the list.
    if (result == true && mounted) {
      _loadReminders();
    }
  }

  void _deleteReminder(int id) async {
    await _reminderService.deleteReminder(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reminder deleted')),
    );
    _loadReminders(); // Refresh the list
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true, // Extend body behind appbar
      appBar: AppBar(
        title: const Text('Medication Reminders'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              color: colorScheme.surface.withOpacity(0.3),
            ),
          ),
        ),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarIconBrightness: theme.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: theme.brightness,
        ),
        // actions: [ ... ], // Keep actions if needed
      ),
       body: Container(
         decoration: AppTheme.getBackgroundDecoration(context),
         child: SafeArea( // Add SafeArea
           child: FutureBuilder<List<MedicationReminder>>(
             future: _remindersFuture,
             builder: (context, snapshot) {
               if (snapshot.connectionState == ConnectionState.waiting) {
                 return const Center(child: CircularProgressIndicator());
               }
               if (snapshot.hasError) {
                 return Center(child: Text('Error loading reminders: ${snapshot.error}'));
               }
               if (!snapshot.hasData || snapshot.data!.isEmpty) {
                 return const Center(child: Text('No reminders set yet.'));
               }

               final reminders = snapshot.data!;

               return ListView.builder(
                 itemCount: reminders.length,
                 itemBuilder: (context, index) {
                   final reminder = reminders[index];
                   final timeFormat = DateFormat.jm(); // Format time (e.g., 8:00 AM)
                   final dateFormat = DateFormat.yMd(); // Format date (e.g., 12/25/2024)
                   final frequencyDisplay = _formatFrequency(reminder.frequency); // Format frequency for display

                   // Wrap ListTile in GlassContainer
                   return GlassContainer(
                     margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                     borderRadius: 16,
                     padding: EdgeInsets.zero, // ListTile handles padding
                     child: Dismissible(
                       key: Key(reminder.id.toString()),
                       direction: DismissDirection.endToStart,
                       onDismissed: (direction) {
                         _deleteReminder(reminder.id!); 
                       },
                       background: Container(
                         // Add border radius to match GlassContainer
                         decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(16),
                         ),
                         alignment: Alignment.centerRight,
                         padding: const EdgeInsets.symmetric(horizontal: 20.0),
                         child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
                       ),
                       child: ListTile(
                         contentPadding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 16.0),
                         title: Text(reminder.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
                         subtitle: Padding(
                           padding: const EdgeInsets.only(top: 4.0),
                           child: Text(
                             '$frequencyDisplay at ${timeFormat.format(DateTime(0,0,0, reminder.time.hour, reminder.time.minute))}\n'
                             'Starts: ${dateFormat.format(reminder.startDate)}, For: ${reminder.durationDays} days',
                             style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface.withOpacity(0.8)),
                           ),
                         ),
                         leading: Icon( 
                           reminder.isActive ? Icons.alarm_on_rounded : Icons.alarm_off_rounded,
                           color: reminder.isActive ? colorScheme.primary : colorScheme.onSurface.withOpacity(0.5),
                           size: 30,
                         ),
                         trailing: IconButton(
                           icon: Icon(Icons.edit_note_rounded, color: colorScheme.onSurface.withOpacity(0.6)),
                           onPressed: () => _navigateToAddEditScreen(reminder: reminder),
                           tooltip: 'Edit Reminder',
                         ),
                         onTap: () => _navigateToAddEditScreen(reminder: reminder),
                         isThreeLine: true,
                         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Ensures ripple effect matches shape
                       ),
                     ),
                   );
                 },
                 padding: const EdgeInsets.only(top: 10, bottom: 80), // Add padding for FAB
               );
             },
           ), // End FutureBuilder
         ), // End SafeArea
       ), // End Container with background
       floatingActionButton: FloatingActionButton(
         onPressed: () => _navigateToAddEditScreen(),
         tooltip: 'Add Reminder',
         child: const Icon(Icons.add),
          backgroundColor: colorScheme.primary, // Themed FAB color
          foregroundColor: colorScheme.onPrimary,
      ),
    );
  }

  // Helper function to format frequency for display
  String _formatFrequency(String frequency) {
     if (frequency == 'Daily') {
       return 'Daily';
     } else {
       final daysList = frequency.split(',');
       if (daysList.isEmpty || daysList.first.isEmpty) {
         return 'Specific Days (None Selected)'; // Should ideally not happen if validation works
       }
       final weekdayFormat = DateFormat('E'); // Mon, Tue, etc.
       List<String> dayNames = [];
       for (String dayStr in daysList) {
          final dayInt = int.tryParse(dayStr.trim());
          if (dayInt != null) {
             // Generate a date for the weekday format
             DateTime dateForDay = DateTime.now();
             while (dateForDay.weekday != dayInt) {
                dateForDay = dateForDay.add(const Duration(days: 1));
             }
             dayNames.add(weekdayFormat.format(dateForDay));
          }
       }
       // Optional: Sort dayNames based on weekday order if needed
       // Example basic sort (can be improved for proper Mon-Sun order)
       // dayNames.sort(); 
       return 'On: ${dayNames.join(', ')}';
     }
  }
} 