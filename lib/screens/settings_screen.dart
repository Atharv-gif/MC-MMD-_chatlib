import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting
import '../theme/app_theme.dart'; // Import AppTheme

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
    setState(() => _isLoading = false);
  }

  Future<void> _saveUserData() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true); // Show loading indicator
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
      setState(() => _isLoading = false); // Hide loading indicator
      
      // Show confirmation SnackBar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully!'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
        // Optionally navigate back or give other feedback
        // Navigator.pop(context); 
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
                     // Making Sex optional for now
                    // validator: (value) => value == null ? 'Please select your sex' : null,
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
                       return null; // Optional field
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
                       return null; // Optional field
                     },
                  ),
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
                         : const Text('Save Settings', style: TextStyle(fontSize: 16)),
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
} 