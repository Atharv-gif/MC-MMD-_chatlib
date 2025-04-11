import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../models/chief_complaint.dart';
import '../../services/excel_service.dart';
import 'complaint_details_screen.dart';
import 'dart:io';
import 'package:path/path.dart' as path;

class DiagnosisScreen extends StatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  State<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends State<DiagnosisScreen> {
  final List<ChiefComplaint> _allComplaints = [];
  final List<ChiefComplaint> _filteredComplaints = [];
  final List<ChiefComplaint> _selectedComplaints = [];
  // Define some common complaints (can be loaded from Excel or hardcoded)
  final List<ChiefComplaint> _commonComplaints = [
    ChiefComplaint(id: 'cc1', name: 'Fever'),
    ChiefComplaint(id: 'cc2', name: 'Cough'),
    ChiefComplaint(id: 'cc3', name: 'Headache'),
    ChiefComplaint(id: 'cc4', name: 'Sore Throat'),
    ChiefComplaint(id: 'cc5', name: 'Fatigue'),
    ChiefComplaint(id: 'cc6', name: 'Body Aches'),
    ChiefComplaint(id: 'cc7', name: 'Nausea'),
    ChiefComplaint(id: 'cc8', name: 'Shortness of Breath'),
  ];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
  
  Future<void> _loadComplaints() async {
    setState(() => _isLoading = true);
    String? errorMsg;
    
    try {
      // Updated path: Assumes cc.xlsx is directly inside medical_diagnosis_app
      const String excelPath = "cc.xlsx"; 
      debugPrint('[DiagnosisScreen] Attempting to load complaints from: $excelPath');
      final file = File(excelPath);
      final fileExists = await file.exists();
      
      if (!fileExists) {
         final absolutePath = path.absolute(file.path);
         // Updated error message to reflect the new expected location
         errorMsg = 'Excel file not found: $absolutePath. Ensure cc.xlsx is inside the medical_diagnosis_app folder.';
      } else {
        final complaints = await ExcelService.loadComplaintsFromExcel(excelPath);
        debugPrint('[DiagnosisScreen] Loaded ${complaints.length} complaints successfully.');
        setState(() {
          _allComplaints.clear();
          _allComplaints.addAll(complaints);
          _filterComplaints(_searchQuery); 
        });
      }
    } catch (e) {
      errorMsg = 'Failed to load/parse complaints: ${e.toString()}';
      debugPrint('[DiagnosisScreen] Error loading complaints: $e');
    } finally {
       setState(() => _isLoading = false);
       if (errorMsg != null && mounted) {
          _showErrorDialog(errorMsg);
       }
    }
  }
  
  void _filterComplaints(String query) {
    _searchQuery = query.toLowerCase();
    setState(() {
      if (_searchQuery.isEmpty) {
        _filteredComplaints.clear(); // Don't show the full list initially unless searched
      } else {
        _filteredComplaints.clear();
        _filteredComplaints.addAll(
          ExcelService.searchComplaints(_allComplaints, _searchQuery),
        );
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
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Select Symptoms'),
        actions: [
          if (_selectedComplaints.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: IconButton(
                icon: const Icon(Icons.arrow_forward_ios_rounded),
                tooltip: 'Continue',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ComplaintDetailsScreen(
                        // Pass copies if details are isolated per session
                        complaints: List.from(_selectedComplaints.map((c) => ChiefComplaint.fromJson(c.toJson()))), 
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10), // Space below app bar
                _buildSearchBar(),
                const SizedBox(height: 20),
                if (_selectedComplaints.isNotEmpty)
                  _buildSelectedComplaintsSection(),
                 // Show Common Complaints only if search is empty
                if (_searchQuery.isEmpty) ...[
                  Text(
                    'Common Symptoms',
                     style: AppTheme.subheadingStyle.copyWith(color: Theme.of(context).colorScheme.primary),
                  ),
                  const SizedBox(height: 12),
                  _buildCommonComplaintsGrid(),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),
                ],
                 // Show search results only if search is active
                if (_searchQuery.isNotEmpty) ...[
                   Text(
                     'Search Results',
                     style: AppTheme.subheadingStyle.copyWith(color: Theme.of(context).colorScheme.primary),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredComplaints.isEmpty
                            ? _buildEmptyState('No symptoms match "$_searchQuery"')
                            : _buildComplaintsList(),
                  ),
                ] else if (_searchQuery.isEmpty && _isLoading) ...[
                   // Show loading indicator only when initially loading and no search
                   const Expanded(child: Center(child: CircularProgressIndicator()))
                ] else if (_searchQuery.isEmpty && !_isLoading && _allComplaints.isEmpty) ...[
                   // Show error if loading failed and no search
                   Expanded(child: _buildEmptyState('Could not load symptoms. Check Excel file.'))
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildSearchBar() {
    return GlassContainer(
      isDense: true, // Less prominent background for search bar
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search all symptoms (e.g., dizziness)...',
          prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: Icon(Icons.clear, color: Theme.of(context).colorScheme.secondary),
                onPressed: () {
                  _searchController.clear();
                  _filterComplaints('');
                },
              )
            : null,
        ),
        style: AppTheme.bodyStyle,
        onChanged: _filterComplaints,
      ),
    );
  }
  
  Widget _buildSelectedComplaintsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selected Symptoms (${_selectedComplaints.length})',
          style: AppTheme.subheadingStyle,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 45, // Adjust height based on chip size
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _selectedComplaints.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final complaint = _selectedComplaints[index];
              return Chip(
                label: Text(complaint.name),
                onDeleted: () => _toggleComplaintSelection(complaint),
                deleteIcon: const Icon(Icons.close, size: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildCommonComplaintsGrid() {
    return Wrap(
      spacing: 10.0, // Horizontal spacing
      runSpacing: 10.0, // Vertical spacing
      children: _commonComplaints.map((complaint) {
        final isSelected = _selectedComplaints.any((c) => c.name == complaint.name);
        return ActionChip(
          avatar: isSelected ? const Icon(Icons.check, size: 18) : null,
          label: Text(complaint.name),
          onPressed: () => _toggleComplaintSelection(complaint),
          backgroundColor: isSelected 
              ? Theme.of(context).chipTheme.backgroundColor
              : AppTheme.white.withOpacity(0.7),
          labelStyle: isSelected 
              ? Theme.of(context).chipTheme.labelStyle
              : AppTheme.bodyStyle.copyWith(color: AppTheme.darkBlueText),
          side: isSelected ? BorderSide.none : BorderSide(color: AppTheme.mediumGrey),
        );
      }).toList(),
    );
  }
  
  Widget _buildComplaintsList() {
    return ListView.separated(
      padding: const EdgeInsets.only(top: 0, bottom: 16), // Add padding at the bottom
      itemCount: _filteredComplaints.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final complaint = _filteredComplaints[index];
        final isSelected = _selectedComplaints.any((c) => c.name == complaint.name);
        
        return GlassContainer(
          isDense: true,
          padding: const EdgeInsets.all(0), // ListTile has its own padding
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: Text(complaint.name, style: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w500)),
            subtitle: complaint.description.isNotEmpty
                ? Text(
                    complaint.description,
                    style: AppTheme.captionStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
            trailing: Icon(
              isSelected ? Icons.check_circle : Icons.add_circle_outline,
              color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
            ),
            onTap: () => _toggleComplaintSelection(complaint),
          ),
        );
      },
    );
  }
  
  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30.0, horizontal: 20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTheme.bodyStyle.copyWith(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
} 