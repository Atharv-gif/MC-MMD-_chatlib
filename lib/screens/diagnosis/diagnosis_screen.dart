import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, SystemUiOverlayStyle; // Import SystemUiOverlayStyle
import 'dart:ui'; // Import dart:ui for ImageFilter
// import 'dart:io'; // Remove File import
// import 'dart:typed_data'; // Remove ByteData import
// import 'package:path/path.dart' as p; // Remove path import
// import 'package:path_provider/path_provider.dart'; // Remove path_provider import
// import 'package:sqflite/sqflite.dart'; // Remove sqflite import

import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../models/chief_complaint.dart';
// import '../../services/excel_service.dart'; // Remove ExcelService import
import 'complaint_details_screen.dart';
// import 'dart:io'; // Already imported
// import 'package:path/path.dart' as path; // Already imported with prefix 'p'

class DiagnosisScreen extends StatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  State<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends State<DiagnosisScreen> {
  final List<ChiefComplaint> _allComplaints = [];
  List<ChiefComplaint> _filteredComplaints = []; // Make it non-final
  final List<ChiefComplaint> _selectedComplaints = [];
  // REMOVE Common Complaints List
  // final List<ChiefComplaint> _commonComplaints = [ ... ];

  // +++ ADD Common Symptoms Logic +++
  List<ChiefComplaint> _commonComplaintsForDisplay = []; // To store actual objects
  // Define common symptom names (adjust as needed)
  final List<String> _commonSymptomNames = [
    'Fever', 'Cough', 'Headache', 'Sore Throat', 'Fatigue', 
    'Body Aches', 'Nausea', 'Shortness of Breath', 'Abdominal pain' 
  ];
  // +++ END Common Symptoms Logic +++

  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  // Database? _database; // Remove database instance variable

  @override
  void initState() {
    super.initState();
    // _loadComplaintsFromDb(); // Remove old DB loading call
    _loadComplaintsFromAsset(); // Call the new Asset loading function
  }

  @override
  void dispose() {
    _searchController.dispose();
    // _database?.close(); // Remove database closing
    super.dispose();
  }

  // Remove _loadComplaintsFromDb function
  /*
  Future<void> _loadComplaintsFromDb() async {
    // ... removed database loading code ...
  }
  */

  // Remove _getDatabasePath helper function
  /*
  Future<String> _getDatabasePath(String dbName) async {
    // ... removed database path helper code ...
  }
  */

  // +++ Add Function to load complaints from asset file +++
  Future<void> _loadComplaintsFromAsset() async {
    setState(() => _isLoading = true);
    String? errorMsg;

    try {
      final String fileContent = await rootBundle.loadString('assets/cc.txt');
      final List<String> lines = fileContent.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      lines.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())); // Ensure alphabetical order

      debugPrint('[DiagnosisScreen] Loaded ${lines.length} complaints from asset.');

      final complaints = lines.map((term) {
        return ChiefComplaint(
          id: term, // Use term as ID
          name: term,
          description: '', // No description in the list
        );
      }).toList();

      _allComplaints.clear();
      _allComplaints.addAll(complaints);

      // Populate common complaints after loading all complaints
      _commonComplaintsForDisplay = _allComplaints
          .where((c) => _commonSymptomNames.any((name) => c.name.toLowerCase() == name.toLowerCase()))
          .toList();
      debugPrint('[DiagnosisScreen] Found ${_commonComplaintsForDisplay.length} common symptoms for display.');

      // Initialize _filteredComplaints, but keep it empty until search
      _filteredComplaints = [];

    } catch (e, stackTrace) {
      errorMsg = 'Failed to load complaints from asset: ${e.toString()}';
      debugPrint('[DiagnosisScreen] Error loading complaints from asset: $e\n$stackTrace');
    } finally {
       setState(() => _isLoading = false);
       if (errorMsg != null && mounted) {
          _showErrorDialog(errorMsg);
       }
    }
  }
  // +++ END Function to load complaints from asset file +++


  void _filterComplaints(String query) {
    _searchQuery = query.toLowerCase();
    setState(() {
      if (_searchQuery.isEmpty) {
        _filteredComplaints = []; // Clear results if search is empty
      } else {
        // Filter from the complete list loaded from DB
        _filteredComplaints = _allComplaints.where((complaint) {
          // Make comparison case-insensitive
          return complaint.name.toLowerCase().contains(_searchQuery); 
        }).toList();
        // +++ Add Debug Print +++
        debugPrint('[DiagnosisScreen] Filtered: ${_filteredComplaints.length} results for "$_searchQuery"');
      }
    });
  }
  
  void _toggleComplaintSelection(ChiefComplaint complaint) {
    setState(() {
       // Ensure we use the instance from _allComplaints if it exists for consistency
       final existingComplaint = _allComplaints.firstWhere(
           (c) => c.name == complaint.name, 
           orElse: () => complaint // Use the passed one if not in full list (e.g., common)
       );
      
      final indexInSelected = _selectedComplaints.indexWhere((c) => c.name == existingComplaint.name);

      if (indexInSelected != -1) {
        _selectedComplaints.removeAt(indexInSelected);
      } else {
        // Add a *copy* if details need to be unique per selection instance
        // Or add the reference if details are global to the complaint name
        _selectedComplaints.add(existingComplaint); 
      }
    });
  }
  
  void _showErrorDialog(String message) {
    if (!mounted) return; // Avoid calling setState on unmounted widget
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Determine if the continue button should be shown
    bool showContinueButton = _selectedComplaints.isNotEmpty;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
         title: const Text('What brings you in today?'), 
         backgroundColor: Colors.transparent,
         elevation: 0,
         flexibleSpace: ClipRect(
           child: BackdropFilter(
             filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
             child: Container(
               color: colorScheme.surface.withOpacity(0.3), // Match dashboard AppBar
             ),
           ),
         ),
         systemOverlayStyle: SystemUiOverlayStyle(
             statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark ? Brightness.light : Brightness.dark,
             statusBarBrightness: Theme.of(context).brightness,
         ),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        width: double.infinity,
        height: double.infinity,
        child: SafeArea(
           // Wrap Padding with SingleChildScrollView
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(left: 20.0, right: 20.0, top: 10.0, bottom: showContinueButton ? 80 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min, // Important for Column inside SingleChildScrollView
                children: [
                  _buildSearchBar(theme),
                  const SizedBox(height: 8), // Add some space
                   Padding( // Add instruction text
                     padding: const EdgeInsets.symmetric(horizontal: 4.0),
                     child: Text(
                       'Please add your main symptoms first. We\'ll ask for more details later.',
                       style: AppTheme.captionStyle.copyWith(color: theme.hintColor),
                     ),
                   ),
                  const SizedBox(height: 20),
                  if (_selectedComplaints.isNotEmpty)
                    _buildSelectedComplaintsSection(theme), // Pass theme
                  // Updated UI logic: Show results only when searching
                  if (_searchQuery.isNotEmpty) ...[
                     Text(
                       'Search Results',
                       style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.primary),
                    ),
                    const SizedBox(height: 12),
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredComplaints.isEmpty
                            ? _buildAddCustomSymptomOption(theme)
                            : _buildComplaintsList(theme), // Pass theme
                  ] else if (!_isLoading && _searchQuery.isEmpty && _allComplaints.isEmpty) ...[
                    // Show error/empty state if loading finished but no complaints were loaded
                    _buildEmptyState('No symptoms found in the database.'),
                  ] else if (_isLoading) ...[
                    // Show loading indicator while DB is loading initially
                    const Center(child: CircularProgressIndicator()),
                  ] else ... [
                     // +++ ADD Common Symptoms Logic: Show common symptoms when search is empty +++
                     Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(
                           'Common Symptoms',
                           style: AppTheme.subheadingStyle.copyWith(color: colorScheme.onSurface.withOpacity(0.9)),
                         ),
                         const SizedBox(height: 12),
                         _isLoading
                            ? const Center(child: CircularProgressIndicator()) // Should ideally not be loading here, but safety check
                            : _buildCommonComplaintsSection(theme),
                       ],
                     ),
                     // +++ END Common Symptoms Logic +++
                  ]
                ],
              ),
            ),
          ),
        ),
      ),
       // Floating Action Button for Continue
      floatingActionButton: showContinueButton
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ComplaintDetailsScreen(
                      complaints: List.from(_selectedComplaints.map((c) => ChiefComplaint.fromJson(c.toJson()))), 
                    ),
                  ),
                );
              },
              label: const Text('Continue'),
              icon: const Icon(Icons.arrow_forward_ios_rounded),
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat, // Position bottom right
    );
  }
  
  Widget _buildSearchBar(ThemeData theme) { // Accept theme
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search for your main concern...', // Patient-friendly hint
          prefixIcon: Icon(Icons.search, color: theme.iconTheme.color), // Use theme color
          border: InputBorder.none,
          hintStyle: TextStyle(color: theme.hintColor), // Use theme color
        ),
        style: AppTheme.bodyStyle.copyWith(color: theme.textTheme.bodyLarge?.color), // Use theme color
        onChanged: _filterComplaints,
      ),
    );
  }
  
  Widget _buildSelectedComplaintsSection(ThemeData theme) { // Accept theme
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selected Symptoms',
          style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.primary), // Use theme color
        ),
        const SizedBox(height: 12),
        GlassContainer(
          child: Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: _selectedComplaints.map((complaint) {
              return Chip(
                label: Text(complaint.name, style: theme.textTheme.labelLarge), // Use theme style
                onDeleted: () => _toggleComplaintSelection(complaint),
                deleteIconColor: theme.colorScheme.onSecondary, // Use theme color
                backgroundColor: theme.colorScheme.secondary, // Use theme color
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildComplaintsList(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return ListView.builder(
       shrinkWrap: true, // ADD shrinkWrap
       physics: const NeverScrollableScrollPhysics(), // ADD physics
       padding: EdgeInsets.zero, 
       itemCount: _filteredComplaints.length,
       itemBuilder: (context, index) {
        final complaint = _filteredComplaints[index];
        final isSelected = _selectedComplaints.any((c) => c.name == complaint.name);

        return GlassContainer(
          margin: const EdgeInsets.only(bottom: 12.0),
          padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
          borderRadius: 16,
          child: ListTile(
            title: Text(complaint.name, style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurface)),
            trailing: Icon(
              isSelected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
              color: isSelected ? colorScheme.primary : colorScheme.onSurface.withOpacity(0.6),
              size: 26,
            ),
            onTap: () => _toggleComplaintSelection(complaint),
            selected: isSelected,
            selectedTileColor: colorScheme.primary.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
    );
  }
  
  Widget _buildEmptyState(String message) {
    return Center(
      child: Text(
        message,
        style: AppTheme.bodyStyle.copyWith(color: Theme.of(context).hintColor),
        textAlign: TextAlign.center,
      ),
    );
  }

  // +++ ADD Common Symptoms Logic: Widget to build common symptoms section +++
  Widget _buildCommonComplaintsSection(ThemeData theme) {
    if (_commonComplaintsForDisplay.isEmpty) {
      return const Text('No common symptoms configured or found.'); // Fallback
    }
    return GlassContainer(
      child: Wrap(
        spacing: 8.0,
        runSpacing: 8.0,
        children: _commonComplaintsForDisplay.map((complaint) {
           final isSelected = _selectedComplaints.any((c) => c.name == complaint.name);
           return ActionChip(
             avatar: isSelected ? Icon(Icons.check, size: 18, color: theme.colorScheme.onPrimary) : null,
             label: Text(complaint.name),
             onPressed: () => _toggleComplaintSelection(complaint),
             backgroundColor: isSelected ? theme.colorScheme.primary : theme.chipTheme.backgroundColor,
             labelStyle: TextStyle(
               color: isSelected ? theme.colorScheme.onPrimary : theme.textTheme.bodyMedium?.color,
             ),
             // Remove border when not selected for a softer look
             side: BorderSide.none, 
          );
        }).toList(),
      ),
    );
  }
  // +++ END Common Symptoms Logic +++

  // +++ ADD Widget to show "Add Custom Symptom" option +++
  Widget _buildAddCustomSymptomOption(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final customComplaint = ChiefComplaint(
      id: _searchQuery, 
      name: _searchQuery,
      description: 'Custom symptom added by user',
    );
    final isSelected = _selectedComplaints.any((c) => c.name == customComplaint.name);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center, 
      crossAxisAlignment: CrossAxisAlignment.center, 
      children: [
        Text(
          'No matches found for "$_searchQuery".',
          style: AppTheme.bodyStyle.copyWith(color: theme.hintColor),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          icon: Icon(isSelected ? Icons.check : Icons.add_circle_outline),
          label: Text(isSelected ? '"$_searchQuery" Added' : 'Add "$_searchQuery" as a symptom'),
          onPressed: isSelected ? null : () {
             _toggleComplaintSelection(customComplaint);
             _searchController.clear(); // Clear search after adding
             _filterComplaints(''); // Reset search results view
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary, 
            foregroundColor: theme.colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder( // Add rounded corners
              borderRadius: BorderRadius.circular(16.0),
            )
          ),
        ),
         const SizedBox(height: 10),
         if(isSelected)
           Text(
             'You can remove it from the "Selected Symptoms" section above.',
             style: AppTheme.captionStyle.copyWith(color: theme.hintColor),
             textAlign: TextAlign.center,
           ),
      ],
    );
  }
  // +++ END Widget +++
} 