import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);

    // Initialize controllers for each complaint
    for (var complaint in widget.complaints) {
      _durationControllers[complaint.id] = TextEditingController(text: complaint.duration);
      _frequencyControllers[complaint.id] = TextEditingController(text: complaint.frequency);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _durationControllers.values.forEach((controller) => controller.dispose());
    _frequencyControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _updateComplaintDetails() {
    // Update the complaint objects with the latest values from controllers/state
    for (int i = 0; i < widget.complaints.length; i++) {
      final complaint = widget.complaints[i];
      complaint.duration = _durationControllers[complaint.id]?.text ?? '';
      complaint.frequency = _frequencyControllers[complaint.id]?.text ?? '';
      // Severity is updated directly via setState, so it should be current
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Symptom Details (${_currentIndex + 1}/${widget.complaints.length})'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(), // Simple close button
        ),
        actions: [
           if (_currentIndex == widget.complaints.length - 1)
             Padding(
               padding: const EdgeInsets.only(right: 8.0),
               child: IconButton(
                 icon: const Icon(Icons.check_circle_outline),
                 tooltip: 'Continue to Questions',
                 iconSize: 28,
                 onPressed: _submitDetails,
               ),
             ),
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
        ],
      ),
    );
  }
  
  Widget _buildDurationSection(ChiefComplaint complaint, TextEditingController controller, ThemeData theme) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How long have you experienced this?',
            style: AppTheme.subheadingStyle,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'e.g., 3 days, 2 weeks, ongoing for months',
            ),
            style: AppTheme.bodyStyle,
            onChanged: (value) {
              // Directly update the model instance (or wait for final submit)
              complaint.duration = value;
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildSeveritySection(ChiefComplaint complaint, ThemeData theme) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How severe is it currently?',
            style: AppTheme.subheadingStyle,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _severityOptions.map((option) {
              final isSelected = complaint.severity == option;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected ? theme.colorScheme.primary : theme.colorScheme.surface,
                      foregroundColor: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.primary,
                      elevation: isSelected ? 2 : 0,
                      padding: const EdgeInsets.symmetric(vertical: 12), // Adjust padding
                      textStyle: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w500),
                    ),
                    onPressed: () {
                      setState(() {
                        // Update the specific complaint being viewed
                         widget.complaints[_currentIndex].severity = option; 
                      });
                    },
                    child: Text(option),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFrequencySection(ChiefComplaint complaint, TextEditingController controller, ThemeData theme) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How often does it occur?',
            style: AppTheme.subheadingStyle,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'e.g., constantly, few times/day, weekly',
            ),
             style: AppTheme.bodyStyle,
             onChanged: (value) {
              complaint.frequency = value;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationControls(ThemeData theme) {
     return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Opacity(
              opacity: _currentIndex > 0 ? 1.0 : 0.0, // Hide if first page
              child: TextButton.icon(
                icon: const Icon(Icons.arrow_back_ios),
                label: const Text('Previous'),
                onPressed: _currentIndex > 0
                  ? () {
                      _pageController.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  : null,
              ),
            ),
            TextButton.icon(
               label: Text(_currentIndex == widget.complaints.length - 1 ? 'Continue' : 'Next'),
               icon: const Icon(Icons.arrow_forward_ios),
               style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
               onPressed: () {
                  if (_currentIndex == widget.complaints.length - 1) {
                     _submitDetails();
                  } else {
                     _pageController.nextPage(
                       duration: const Duration(milliseconds: 300),
                       curve: Curves.easeInOut,
                     );
                  }
               },
             ),
          ],
        ),
      );
   }

   void _submitDetails() {
      _updateComplaintDetails(); // Ensure all data is captured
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