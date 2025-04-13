import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Added
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting

import '../theme/app_theme.dart'; 
import '../services/notification_service.dart'; // Added
import '../services/period_tracker_provider.dart'; // Added

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  DateTime? _selectedDate;
  String? _selectedSex;
  bool _isLoading = true;

  // --- Notification State ---
  bool _notifyPeriodEnabled = true;
  bool _notifyOvulationEnabled = true;
  bool _notifyLateEnabled = true;
  final NotificationService _notificationService = NotificationService(); // Instance for permissions
  // --- End Notification State ---

  final List<String> _sexOptions = ['Male', 'Female', 'Other', 'Prefer not to say'];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    _nameController.text = prefs.getString('userName') ?? '';
    _heightController.text = prefs.getString('userHeight') ?? '';
    _weightController.text = prefs.getString('userWeight') ?? '';
    _selectedSex = prefs.getString('userSex');
    final birthDateString = prefs.getString('userBirthday');
    if (birthDateString != null) {
      _selectedDate = DateTime.tryParse(birthDateString);
    }
    
    // Load notification preferences
    _notifyPeriodEnabled = prefs.getBool(PeriodTrackerProvider.notifyPeriodKey) ?? true;
    _notifyOvulationEnabled = prefs.getBool(PeriodTrackerProvider.notifyOvulationKey) ?? true;
    _notifyLateEnabled = prefs.getBool(PeriodTrackerProvider.notifyLateKey) ?? true;

    setState(() => _isLoading = false);
  }

  Future<void> _saveUserData() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true); 
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', _nameController.text);
      await prefs.setString('userHeight', _heightController.text);
      await prefs.setString('userWeight', _weightController.text);
      if (_selectedSex != null) {
        await prefs.setString('userSex', _selectedSex!);
      }
      if (_selectedDate != null) {
        await prefs.setString('userBirthday', _selectedDate!.toIso8601String());
      }
      // Note: Notification prefs are saved via the Provider when toggled
      
      setState(() => _isLoading = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Personal settings saved successfully!'), // Updated message
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().subtract(const Duration(days: 365 * 25)), // Default to 25 years ago
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        // Apply theme to date picker
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: theme.colorScheme.primary, // header background color
              onPrimary: theme.colorScheme.onPrimary, // header text color
              onSurface: theme.colorScheme.onSurface, // body text color
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.primary, // button text color
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // Access the provider (listen: false because we only call methods)
    final periodProvider = context.read<PeriodTrackerProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true, // Extend body behind AppBar
      appBar: AppBar(
        title: const Text('Settings'),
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
        actions: [
          IconButton(
            icon: _isLoading 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
            tooltip: 'Save Settings',
            onPressed: _isLoading ? null : _saveUserData, // Disable button while loading/saving
          ),
        ],
      ),
      body: Container(
         decoration: AppTheme.getBackgroundDecoration(context), // Apply consistent background
         child: SafeArea(
          child: _isLoading && _nameController.text.isEmpty // Show loading only on initial load
            ? const Center(child: CircularProgressIndicator())
            : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24.0),
                children: <Widget>[
                  Text(
                    'Personal Information',
                    style: AppTheme.headingStyle.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.85),
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 25),
                  _buildTextField(
                    controller: _nameController,
                    label: 'Name',
                    icon: Icons.person_outline,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildDatePickerField(context),
                  const SizedBox(height: 20),
                  _buildDropdownField(
                    label: 'Sex',
                    icon: Icons.wc_outlined,
                    value: _selectedSex,
                    items: _sexOptions,
                    onChanged: (value) {
                      setState(() {
                        _selectedSex = value;
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _heightController,
                    label: 'Height (cm)',
                    icon: Icons.height_outlined,
                    keyboardType: TextInputType.number,
                     validator: (value) {
                       if (value != null && value.isNotEmpty && double.tryParse(value) == null) {
                         return 'Please enter a valid number';
                       }
                       return null; 
                     },
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _weightController,
                    label: 'Weight (kg)',
                    icon: Icons.monitor_weight_outlined,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                       if (value != null && value.isNotEmpty && double.tryParse(value) == null) {
                         return 'Please enter a valid number';
                       }
                       return null; 
                     },
                  ),
                  const SizedBox(height: 30),
                   const Divider(),
                   const SizedBox(height: 20),

                  // --- Notifications Section ---
                  Text(
                    'Period Notifications',
                    style: AppTheme.headingStyle.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.85),
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 15),
                  _buildNotificationToggle(
                    title: 'Period Reminder',
                    subtitle: 'Notify 2 days before expected period',
                    value: _notifyPeriodEnabled,
                    onChanged: (value) async {
                       if (value) {
                          bool granted = await _notificationService.requestPermissions();
                          if (!granted && mounted) {
                            _showPermissionDeniedDialog();
                            return; // Don't update state if permission denied
                          }
                       }
                       setState(() => _notifyPeriodEnabled = value);
                       await periodProvider.setNotifyPeriod(value);
                    },
                  ),
                   _buildNotificationToggle(
                    title: 'Ovulation Reminder',
                    subtitle: 'Notify on estimated ovulation day',
                    value: _notifyOvulationEnabled,
                    onChanged: (value) async {
                       if (value) {
                          bool granted = await _notificationService.requestPermissions();
                           if (!granted && mounted) {
                             _showPermissionDeniedDialog();
                            return;
                          }
                       }
                       setState(() => _notifyOvulationEnabled = value);
                       await periodProvider.setNotifyOvulation(value);
                    },
                  ),
                   _buildNotificationToggle(
                    title: 'Late Period Reminder',
                    subtitle: 'Notify if period is 1 day late',
                    value: _notifyLateEnabled,
                    onChanged: (value) async {
                       if (value) {
                          bool granted = await _notificationService.requestPermissions();
                           if (!granted && mounted) {
                            _showPermissionDeniedDialog();
                            return;
                          }
                       }
                       setState(() => _notifyLateEnabled = value);
                       await periodProvider.setNotifyLate(value);
                    },
                  ),
                  // --- End Notifications Section ---

                   const SizedBox(height: 40),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isLoading ? null : _saveUserData,
                    child: _isLoading
                         ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                         : const Text('Save Personal Info', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
       ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface.withOpacity(0.5),
      ),
      validator: validator,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
    );
  }

 Widget _buildDatePickerField(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _selectDate(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Birthday',
          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: colorScheme.surface.withOpacity(0.5),
        ),
        child: Text(
          _selectedDate == null
              ? 'Select your birthday'
              : DateFormat.yMMMd().format(_selectedDate!), // Format the date nicely
          style: TextStyle(
            color: _selectedDate == null 
                   ? colorScheme.onSurface.withOpacity(0.6) 
                   : colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return DropdownButtonFormField<String>(
      value: value,
      items: items.map((String option) {
        return DropdownMenuItem<String>(
          value: option,
          child: Text(option),
        );
      }).toList(),
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: colorScheme.surface.withOpacity(0.5),
      ),
      style: TextStyle(color: colorScheme.onSurface),
      dropdownColor: colorScheme.surfaceVariant, // Set dropdown background
    );
  }

  // --- Helper for Notification Toggles ---
  Widget _buildNotificationToggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    return SwitchListTile(
      title: Text(title, style: AppTheme.subheadingStyle.copyWith(fontSize: 16)),
      subtitle: Text(subtitle, style: AppTheme.captionStyle),
      value: value,
      onChanged: onChanged,
      activeColor: theme.colorScheme.primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4), // Adjust padding
       // Apply theme colors
      activeTrackColor: theme.colorScheme.primary.withOpacity(0.5),
      inactiveThumbColor: AppTheme.mediumGrey,
      inactiveTrackColor: AppTheme.mediumGrey.withOpacity(0.5),
    );
  }

  // --- Helper to show permission dialog ---
  void _showPermissionDeniedDialog() {
     showDialog(
       context: context,
       builder: (context) => AlertDialog(
         title: const Text('Permission Denied'),
         content: const Text(
           'To enable notifications, please grant permission in your device settings.'
         ),
         actions: [
           TextButton(
             child: const Text('OK'),
             onPressed: () => Navigator.of(context).pop(),
           ),
           // Optionally add a button to open app settings
           /*
           TextButton(
             child: const Text('Open Settings'),
             onPressed: () {
               // Use a package like `permission_handler` to open settings
               // openAppSettings(); 
               Navigator.of(context).pop();
             },
           ),
           */
         ],
       ),
     );
   }
}