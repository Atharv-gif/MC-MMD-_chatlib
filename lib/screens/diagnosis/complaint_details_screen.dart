import 'package:flutter/material.dart';
import 'dart:ui'; // Import for ImageFilter
import 'package:flutter/services.dart'; // Import for SystemUiOverlayStyle
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../models/chief_complaint.dart';
import 'follow_up_questions_screen.dart';

class ComplaintDetailsScreen extends StatefulWidget {
  final List<ChiefComplaint> complaints;

  const ComplaintDetailsScreen({
    super.key,
    required this.complaints,
  });

  @override
  State<ComplaintDetailsScreen> createState() => _ComplaintDetailsScreenState();
}

class _ComplaintDetailsScreenState extends State<ComplaintDetailsScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  final List<String> _severityOptions = ['Mild', 'Moderate', 'Severe'];

  // Store text editing controllers to persist input across page swipes
  final Map<String, TextEditingController> _durationControllers = {};
  final Map<String, TextEditingController> _frequencyControllers = {};
  final Map<String, TextEditingController> _additionalDetailsControllers = {};

  // Add predefined options
  final List<String> _durationOptions = [
    '<1 day', '1-3 days', '3-7 days', '1-4 weeks', '1-3 months', '>3 months'
  ];
  final List<String> _frequencyOptions = [
    'Constantly', 'Several times a day', 'Once a day', 'Several times a week', 'Once a week', 'Less than once a week'
  ];

  // Store selected option for dropdown-like behavior (or null if custom)
  final Map<String, String?> _selectedDurationOptions = {};
  final Map<String, String?> _selectedFrequencyOptions = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);

    // Initialize controllers and selected options for each complaint
    for (var complaint in widget.complaints) {
      _durationControllers[complaint.id] = TextEditingController();
      _frequencyControllers[complaint.id] = TextEditingController();
      _additionalDetailsControllers[complaint.id] = TextEditingController(text: complaint.additionalDetails);

      // Initialize selected options based on existing data
      if (_durationOptions.contains(complaint.duration)) {
        _selectedDurationOptions[complaint.id] = complaint.duration;
      } else {
        _selectedDurationOptions[complaint.id] = null; // Indicates custom input
        _durationControllers[complaint.id]!.text = complaint.duration; // Populate custom field
      }
      
      if (_frequencyOptions.contains(complaint.frequency)) {
        _selectedFrequencyOptions[complaint.id] = complaint.frequency;
      } else {
        _selectedFrequencyOptions[complaint.id] = null; // Indicates custom input
        _frequencyControllers[complaint.id]!.text = complaint.frequency; // Populate custom field
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _durationControllers.values.forEach((controller) => controller.dispose());
    _frequencyControllers.values.forEach((controller) => controller.dispose());
    _additionalDetailsControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _updateComplaintDetails() {
    // Update the complaint objects with the latest values from controllers/state
    for (int i = 0; i < widget.complaints.length; i++) {
      final complaint = widget.complaints[i];
      final complaintId = complaint.id;

      // Determine duration value
      if (_selectedDurationOptions[complaintId] != null) {
        complaint.duration = _selectedDurationOptions[complaintId]!;
      } else {
        complaint.duration = _durationControllers[complaintId]?.text ?? '';
      }

      // Determine frequency value
      if (_selectedFrequencyOptions[complaintId] != null) {
        complaint.frequency = _selectedFrequencyOptions[complaintId]!;
      } else {
        complaint.frequency = _frequencyControllers[complaintId]?.text ?? '';
      }
      
      // Severity is updated directly via setState

      // Update additional details
      complaint.additionalDetails = _additionalDetailsControllers[complaintId]?.text ?? '';
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme; // Use colorScheme
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Symptom Details (${_currentIndex + 1}/${widget.complaints.length})'),
        backgroundColor: Colors.transparent, // Themed AppBar
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: colorScheme.surface.withOpacity(0.3)),
          ),
        ),
        systemOverlayStyle: SystemUiOverlayStyle(
           statusBarIconBrightness: theme.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
           statusBarBrightness: theme.brightness,
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [ // Continue Button moved to bottom nav controls
          // ... removed actions ... 
        ],
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          child: Column(
             children: [
               Expanded(
                 child: PageView.builder(
                   controller: _pageController,
                   itemCount: widget.complaints.length,
                   onPageChanged: (index) {
                      setState(() {
                       _currentIndex = index;
                     });
                   },
                   itemBuilder: (context, index) {
                     return _buildComplaintPage(widget.complaints[index], theme);
                   },
                 ),
               ),
               _buildNavigationControls(theme),
             ],
           ),
        ),
      ),
    );
  }

  Widget _buildComplaintPage(ChiefComplaint complaint, ThemeData theme) {
    // Retrieve controllers for the current complaint
    final durationController = _durationControllers[complaint.id]!;
    final frequencyController = _frequencyControllers[complaint.id]!;
    final additionalDetailsController = _additionalDetailsControllers[complaint.id]!;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tell us more about your:',
            style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.secondary),
          ),
          const SizedBox(height: 8),
          Text(
            complaint.name,
            style: AppTheme.displayStyle.copyWith(color: theme.colorScheme.primary, fontSize: 30),
          ),
          const SizedBox(height: 30),
          _buildDurationSection(complaint, durationController, theme),
          const SizedBox(height: 20),
          _buildSeveritySection(complaint, theme),
          const SizedBox(height: 20),
          _buildFrequencySection(complaint, frequencyController, theme),
          const SizedBox(height: 20),
          _buildAdditionalDetailsSection(complaint, additionalDetailsController, theme),
          const SizedBox(height: 40), // Padding at bottom of scroll view
        ],
      ),
    );
  }
  
  Widget _buildDurationSection(ChiefComplaint complaint, TextEditingController controller, ThemeData theme) {
    final complaintId = complaint.id;
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How long have you experienced this?',
          style: AppTheme.subheadingStyle,
        ),
        const SizedBox(height: 16),
        // Use GlassContainer for the option chips area
        GlassContainer(
          child: Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: _durationOptions.map((option) {
              final isSelected = _selectedDurationOptions[complaintId] == option;
              return ActionChip(
                label: Text(option, style: TextStyle(color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface.withOpacity(0.8))),
                avatar: isSelected ? Icon(Icons.check, size: 18, color: colorScheme.onPrimaryContainer) : null,
                backgroundColor: isSelected ? colorScheme.primaryContainer : colorScheme.surfaceVariant.withOpacity(0.5),
                shape: StadiumBorder(side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
                onPressed: () {
                  setState(() {
                    _selectedDurationOptions[complaintId] = option;
                    controller.clear();
                    complaint.duration = option;
                  });
                },
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        // Use GlassContainer for the custom text field
        GlassContainer(
           isDense: true, // Maybe make input fields denser
           child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Or enter a specific duration...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: theme.hintColor.withOpacity(0.7)),
              prefixIcon: _selectedDurationOptions[complaintId] != null
                  ? IconButton(
                      icon: Icon(Icons.clear, size: 20, color: theme.hintColor),
                      onPressed: () {
                        setState(() {
                          _selectedDurationOptions[complaintId] = null;
                        });
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 16.0),
            ),
            style: AppTheme.bodyStyle.copyWith(color: colorScheme.onSurface),
            onChanged: (value) {
               if (_selectedDurationOptions[complaintId] != null) {
                  setState(() {
                     _selectedDurationOptions[complaintId] = null;
                  });
               }
               complaint.duration = value;
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildSeveritySection(ChiefComplaint complaint, ThemeData theme) {
    final complaintId = complaint.id;
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How severe is it?',
          style: AppTheme.subheadingStyle,
        ),
        const SizedBox(height: 16),
        // Use GlassContainer for chips
        GlassContainer(
           child: Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: _severityOptions.map((option) {
              final isSelected = complaint.severity == option;
              return ActionChip(
                label: Text(option, style: TextStyle(color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface.withOpacity(0.8))),
                avatar: isSelected ? Icon(Icons.check, size: 18, color: colorScheme.onPrimaryContainer) : null,
                backgroundColor: isSelected ? colorScheme.primaryContainer : colorScheme.surfaceVariant.withOpacity(0.5),
                 shape: StadiumBorder(side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
                onPressed: () {
                  setState(() {
                    complaint.severity = option;
                  });
                },
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
  
  Widget _buildFrequencySection(ChiefComplaint complaint, TextEditingController controller, ThemeData theme) {
    final complaintId = complaint.id;
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How often does it occur?',
          style: AppTheme.subheadingStyle,
        ),
        const SizedBox(height: 16),
        // Use GlassContainer for chips
        GlassContainer(
           child: Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: _frequencyOptions.map((option) {
              final isSelected = _selectedFrequencyOptions[complaintId] == option;
              return ActionChip(
                label: Text(option, style: TextStyle(color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface.withOpacity(0.8))),
                avatar: isSelected ? Icon(Icons.check, size: 18, color: colorScheme.onPrimaryContainer) : null,
                backgroundColor: isSelected ? colorScheme.primaryContainer : colorScheme.surfaceVariant.withOpacity(0.5),
                 shape: StadiumBorder(side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
                onPressed: () {
                  setState(() {
                    _selectedFrequencyOptions[complaintId] = option;
                    controller.clear();
                    complaint.frequency = option;
                  });
                },
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        // Use GlassContainer for custom text field
        GlassContainer(
           isDense: true,
           child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Or enter a specific frequency...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: theme.hintColor.withOpacity(0.7)),
               contentPadding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 16.0),
            ),
            style: AppTheme.bodyStyle.copyWith(color: colorScheme.onSurface),
            onChanged: (value) {
              if (_selectedFrequencyOptions[complaintId] != null) {
                 setState(() {
                   _selectedFrequencyOptions[complaintId] = null;
                 });
               }
               complaint.frequency = value;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAdditionalDetailsSection(ChiefComplaint complaint, TextEditingController controller, ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Any additional details?',
          style: AppTheme.subheadingStyle,
        ),
        const SizedBox(height: 16),
        // Use GlassContainer for text field
        GlassContainer(
          isDense: true,
          child: TextField(
            controller: controller,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'E.g., location, triggers, what makes it better/worse...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: theme.hintColor.withOpacity(0.7)),
               contentPadding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 16.0),
            ),
             style: AppTheme.bodyStyle.copyWith(color: colorScheme.onSurface),
            onChanged: (value) {
              complaint.additionalDetails = value;
            },
          ),
        ),
      ],
    );
  }

 Widget _buildNavigationControls(ThemeData theme) {
    // Use GlassContainer for the bottom navigation area
    return GlassContainer(
       borderRadius: 0, // No border radius for bottom bar
       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
       margin: EdgeInsets.zero,
       isDense: true,
       child: Row(
         mainAxisAlignment: MainAxisAlignment.spaceBetween,
         children: [
           // Previous Button
           IconButton(
             icon: Icon(Icons.arrow_back_ios_new_rounded, color: _currentIndex > 0 ? theme.colorScheme.primary : theme.disabledColor),
             onPressed: _currentIndex > 0
                 ? () {
                     _pageController.previousPage(
                       duration: const Duration(milliseconds: 300),
                       curve: Curves.easeOut,
                     );
                   }
                 : null,
           ),
           // Dots Indicator
           Row(
             mainAxisAlignment: MainAxisAlignment.center,
             children: List.generate(widget.complaints.length, (index) {
               return Container(
                 width: 8.0,
                 height: 8.0,
                 margin: const EdgeInsets.symmetric(horizontal: 4.0),
                 decoration: BoxDecoration(
                   shape: BoxShape.circle,
                   color: _currentIndex == index
                       ? theme.colorScheme.primary
                       : theme.hintColor.withOpacity(0.4),
                 ),
               );
             }),
           ),
           // Next/Submit Button
           if (_currentIndex < widget.complaints.length - 1)
             IconButton(
               icon: Icon(Icons.arrow_forward_ios_rounded, color: theme.colorScheme.primary),
               onPressed: () {
                 _pageController.nextPage(
                   duration: const Duration(milliseconds: 300),
                   curve: Curves.easeOut,
                 );
               },
             )
           else // Last page - Show Submit Button
             IconButton(
               icon: Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary, size: 28),
               tooltip: 'Continue to Questions',
               onPressed: _submitDetails, 
             ),
         ],
       ),
     );
  }

  void _submitDetails() {
    _updateComplaintDetails();
    // Navigate to Follow Up Questions Screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FollowUpQuestionsScreen(
          complaints: widget.complaints,
        ),
      ),
    );
  }
} 