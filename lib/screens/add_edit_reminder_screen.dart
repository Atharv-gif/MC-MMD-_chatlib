import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For TextInputFormatters
import 'package:intl/intl.dart';
import 'dart:ui'; // Import for ImageFilter

import '../models/medication_reminder.dart';
import '../services/reminder_service.dart';
import '../../theme/app_theme.dart'; // Import AppTheme
import '../../widgets/glass_container.dart'; // Import GlassContainer

class AddEditReminderScreen extends StatefulWidget {
  final MedicationReminder? reminder; // Null if adding, non-null if editing

  const AddEditReminderScreen({super.key, this.reminder});

  @override
  State<AddEditReminderScreen> createState() => _AddEditReminderScreenState();
}

class _AddEditReminderScreenState extends State<AddEditReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final ReminderService _reminderService = ReminderService();

  // Form field controllers and state variables
  late TextEditingController _nameController;
  String _frequencyType = 'Daily'; // 'Daily' or 'Specific Days'
  Map<int, bool> _selectedWeekdays = { // 1: Mon, 7: Sun
    DateTime.monday: false,
    DateTime.tuesday: false,
    DateTime.wednesday: false,
    DateTime.thursday: false,
    DateTime.friday: false,
    DateTime.saturday: false,
    DateTime.sunday: false,
  };
  late TimeOfDay _selectedTime;
  late DateTime _selectedStartDate;
  late TextEditingController _durationController;
  bool _isActive = true;

  bool get _isEditing => widget.reminder != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      // Initialize form with existing reminder data
      final reminder = widget.reminder!;
      _nameController = TextEditingController(text: reminder.name);
      _parseFrequency(reminder.frequency); // Parse existing frequency
      _selectedTime = reminder.time;
      _selectedStartDate = reminder.startDate;
      _durationController =
          TextEditingController(text: reminder.durationDays.toString());
      _isActive = reminder.isActive;
    } else {
      // Initialize form with defaults for adding
      _nameController = TextEditingController();
      _frequencyType = 'Daily';
      _selectedWeekdays.updateAll((key, value) => false);
      _selectedTime = TimeOfDay.now();
      _selectedStartDate = DateTime.now();
      _durationController = TextEditingController(text: '7'); // Default 7 days
    }
  }

  // Helper to parse frequency string from DB into UI state
  void _parseFrequency(String frequency) {
     if (frequency == 'Daily') {
       _frequencyType = 'Daily';
       _selectedWeekdays.updateAll((key, value) => false);
     } else {
       _frequencyType = 'Specific Days';
       _selectedWeekdays.updateAll((key, value) => false); // Reset first
       final daysList = frequency.split(',');
       for (String dayStr in daysList) {
         final dayInt = int.tryParse(dayStr.trim());
         if (dayInt != null && _selectedWeekdays.containsKey(dayInt)) {
            _selectedWeekdays[dayInt] = true;
         }
       }
     }
  }

  // Helper to build frequency string for DB based on UI state
  String _buildFrequencyString() {
    if (_frequencyType == 'Daily') {
      return 'Daily';
    } else {
      final selectedDays = _selectedWeekdays.entries
          .where((entry) => entry.value)
          .map((entry) => entry.key.toString())
          .toList();
      return selectedDays.join(',');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _pickStartDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)), // Allow past year
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)), // Allow next 2 years
    );
    if (picked != null && picked != _selectedStartDate) {
      setState(() {
        _selectedStartDate = picked;
      });
    }
  }

  void _saveReminder() async {
    if (_formKey.currentState!.validate()) {
      String frequencyString = _buildFrequencyString();
      if (_frequencyType == 'Specific Days' && frequencyString.isEmpty) {
         ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select at least one day for specific day frequency.')),
         );
         return; // Don't save if specific days are chosen but none selected
      }

      final reminder = MedicationReminder(
        id: _isEditing ? widget.reminder!.id : null,
        name: _nameController.text.trim(),
        frequency: frequencyString, // Use the built string
        time: _selectedTime,
        startDate: _selectedStartDate,
        durationDays: int.tryParse(_durationController.text) ?? 0,
        isActive: _isActive,
      );

      try {
        if (_isEditing) {
          await _reminderService.updateReminder(reminder);
        } else {
          await _reminderService.addReminder(reminder);
        }
        // Pop screen and indicate success (true)
        if (mounted) {
           Navigator.pop(context, true);
        }
      } catch (e) {
         print("Error saving reminder: $e");
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error saving reminder: $e')),
           );
         }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat.jm();
    final dateFormat = DateFormat.yMd();
    final weekdayFormat = DateFormat('E');
    final theme = Theme.of(context); // Get theme
    final colorScheme = theme.colorScheme;

    return Scaffold(
       extendBodyBehindAppBar: true, 
       appBar: AppBar(
         title: Text(_isEditing ? 'Edit Reminder' : 'Add Reminder'),
         backgroundColor: Colors.transparent, // Theme AppBar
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
         actions: [
           if (_isEditing)
             IconButton(
               icon: const Icon(Icons.delete),
               tooltip: 'Delete Reminder',
               onPressed: () async {
                  // Confirmation dialog
                 final bool? confirmDelete = await showDialog(
                   context: context,
                   builder: (BuildContext context) {
                     return AlertDialog(
                       title: const Text('Confirm Delete'),
                       content: const Text('Are you sure you want to delete this reminder?'),
                       actions: <Widget>[
                         TextButton(
                           onPressed: () => Navigator.of(context).pop(false), // User chose not to delete
                           child: const Text('Cancel'),
                         ),
                         TextButton(
                           onPressed: () => Navigator.of(context).pop(true), // User confirmed deletion
                           child: const Text('Delete', style: TextStyle(color: Colors.red)),
                         ),
                       ],
                     );
                   },
                 );

                 if (confirmDelete == true && widget.reminder?.id != null) {
                   try {
                      await _reminderService.deleteReminder(widget.reminder!.id!);
                       if(mounted) {
                          Navigator.pop(context, true); // Pop screen and indicate change
                       }
                   } catch (e) {
                      print("Error deleting reminder: $e");
                       if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error deleting reminder: $e')),
                          );
                       }
                   }
                 }
               },
             ),
         ],
       ),
       body: Container( // WRAP body content with a Container for background
          decoration: AppTheme.getBackgroundDecoration(context),
          width: double.infinity, // Ensure it fills width
          height: double.infinity, // Ensure it fills height
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0), 
              child: Form(
                key: _formKey,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch, 
                    children: <Widget>[
                      // Medication Name - Use GlassContainer
                      GlassContainer(
                         child: TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Medication Name',
                              border: InputBorder.none,
                              labelStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
                              floatingLabelBehavior: FloatingLabelBehavior.never,
                              prefixIcon: Icon(Icons.medication_outlined, color: colorScheme.primary),
                            ),
                            style: TextStyle(color: colorScheme.onSurface),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                 return 'Please enter the medication name';
                              }
                              return null;
                           },
                         ),
                      ),
                      const SizedBox(height: 16),

                      // Frequency Type - Use GlassContainer
                       GlassContainer(
                         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                         child: DropdownButtonFormField<String>(
                            value: _frequencyType,
                            decoration: InputDecoration(
                              labelText: 'Frequency Type',
                              border: InputBorder.none,
                              labelStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
                              prefixIcon: Icon(Icons.repeat_rounded, color: colorScheme.primary),
                            ),
                            icon: Icon(Icons.arrow_drop_down, color: colorScheme.onSurface.withOpacity(0.7)),
                            dropdownColor: colorScheme.surfaceVariant, // Themed dropdown background
                            items: <String>['Daily', 'Specific Days']
                                .map<DropdownMenuItem<String>>((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value, style: TextStyle(color: colorScheme.onSurface)),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                               if (newValue != null) {
                                 setState(() {
                                    _frequencyType = newValue;
                                 });
                               }
                            },
                         ),
                      ),
                      const SizedBox(height: 8),

                      // Weekday Selection (Conditional) - Use GlassContainer
                      if (_frequencyType == 'Specific Days')
                        GlassContainer(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                               Text('Select Days:', style: theme.textTheme.titleSmall?.copyWith(color: colorScheme.onSurface)),
                               const SizedBox(height: 10),
                              Wrap(
                                spacing: 8.0,
                                runSpacing: 6.0,
                                children: _selectedWeekdays.keys.map((dayInt) {
                                   DateTime dateForDay = DateTime.now();
                                   while (dateForDay.weekday != dayInt) {
                                     dateForDay = dateForDay.add(const Duration(days: 1));
                                   }
                                   final dayName = weekdayFormat.format(dateForDay);

                                   return FilterChip(
                                     label: Text(dayName, style: TextStyle(color: _selectedWeekdays[dayInt]! ? colorScheme.onPrimaryContainer : colorScheme.onSurface.withOpacity(0.8))),
                                     selected: _selectedWeekdays[dayInt]!,
                                     onSelected: (bool selected) {
                                       setState(() {
                                         _selectedWeekdays[dayInt] = selected;
                                       });
                                     },
                                     showCheckmark: true,
                                     checkmarkColor: colorScheme.onPrimaryContainer,
                                     selectedColor: colorScheme.primaryContainer,
                                     backgroundColor: colorScheme.surfaceVariant.withOpacity(0.5),
                                     shape: StadiumBorder(side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
                                   );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Time Picker - Use GlassContainer style ListTile
                      GlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                        child: ListTile(
                          leading: Icon(Icons.access_time_filled_rounded, color: colorScheme.primary),
                          title: const Text('Reminder Time'),
                          subtitle: Text(timeFormat.format(DateTime(0,0,0, _selectedTime.hour, _selectedTime.minute))),
                          trailing: const Icon(Icons.arrow_drop_down_rounded),
                          onTap: () => _pickTime(context),
                          // Remove default shape/border
                          // shape: RoundedRectangleBorder(...)
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Start Date Picker - Use GlassContainer style ListTile
                       GlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                        child: ListTile(
                          leading: Icon(Icons.calendar_today_rounded, color: colorScheme.primary),
                          title: const Text('Start Date'),
                          subtitle: Text(dateFormat.format(_selectedStartDate)),
                          trailing: const Icon(Icons.arrow_drop_down_rounded),
                          onTap: () => _pickStartDate(context),
                         // Remove default shape/border
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Duration - Use GlassContainer
                       GlassContainer(
                         child: TextFormField(
                            controller: _durationController,
                            decoration: InputDecoration(
                              labelText: 'Duration (days)',
                              border: InputBorder.none,
                              labelStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
                              floatingLabelBehavior: FloatingLabelBehavior.never,
                              prefixIcon: Icon(Icons.hourglass_bottom_rounded, color: colorScheme.primary),
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            style: TextStyle(color: colorScheme.onSurface),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter the duration in days';
                              }
                              final days = int.tryParse(value);
                              if (days == null || days <= 0) {
                                return 'Please enter a valid number of days (> 0)';
                              }
                              return null;
                            },
                          ),
                       ),
                       const SizedBox(height: 16),

                       // Active Switch - Use GlassContainer style SwitchListTile
                       GlassContainer(
                         padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                         child: SwitchListTile(
                           title: const Text('Reminder Active'),
                           value: _isActive,
                           onChanged: (bool value) {
                             setState(() {
                               _isActive = value;
                             });
                           },
                           secondary: Icon(
                              _isActive ? Icons.notifications_active_rounded : Icons.notifications_off_rounded, 
                              color: _isActive ? colorScheme.primary : colorScheme.onSurface.withOpacity(0.6)
                           ),
                           activeColor: colorScheme.primary,
                           contentPadding: const EdgeInsets.only(left: 16, right: 6), // Adjust padding
                         ),
                       ),

                       const SizedBox(height: 30),

                       // Save Button
                       Center(
                         child: ElevatedButton(
                           onPressed: _saveReminder,
                           style: ElevatedButton.styleFrom(
                             padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                             textStyle: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                             backgroundColor: colorScheme.primary,
                             foregroundColor: colorScheme.onPrimary,
                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0))
                           ),
                           child: Text(_isEditing ? 'Save Changes' : 'Add Reminder'),
                         ),
                       ),
                        const SizedBox(height: 20), // Padding at bottom
                    ],
                  ),
                ),
              ),
          ),
      ),
    );
  }
} 