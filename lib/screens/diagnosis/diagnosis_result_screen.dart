import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../models/chief_complaint.dart';
import '../../services/llm_service.dart';

class DiagnosisResultScreen extends StatefulWidget {
  final List<ChiefComplaint> complaints;
  final Map<String, String> responses;

  const DiagnosisResultScreen({
    super.key,
    required this.complaints,
    required this.responses,
  });

  @override
  State<DiagnosisResultScreen> createState() => _DiagnosisResultScreenState();
}

class _DiagnosisResultScreenState extends State<DiagnosisResultScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _diagnosisData = {};
  
  @override
  void initState() {
    super.initState();
    _generateDiagnosis();
  }
  
  Future<void> _generateDiagnosis() async {
    setState(() => _isLoading = true);
    
    try {
      final diagnosis = await LLMService.generateDiagnosis(
        widget.complaints,
        widget.responses,
      );
      setState(() {
        _diagnosisData = diagnosis;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _diagnosisData = {
          'primaryDiagnosis': 'Error generating diagnosis',
          'differentialDiagnoses': ['Could not connect to AI service.'],
          'investigations': ['Please try again later or consult a professional.'],
          'recommendations': ['Check your internet connection and API configuration.'],
          'urgencyRating': 5, // Neutral urgency on error
        };
        _isLoading = false;
      });
      // Show error snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Failed to generate diagnosis: $e'), backgroundColor: Colors.redAccent)
         );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Diagnosis Result'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Go Home',
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          )
        ],
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildDiagnosisResult(theme),
        ),
      ),
    );
  }
  
  Widget _buildDiagnosisResult(ThemeData theme) {
    // Safe parsing of urgency rating
     int urgencyRating = 5;
    final ratingValue = _diagnosisData['urgencyRating'];
    if (ratingValue is int) {
      urgencyRating = ratingValue.clamp(1, 10);
    } else if (ratingValue is double) {
      urgencyRating = ratingValue.round().clamp(1, 10);
    } else if (ratingValue is String) {
      urgencyRating = int.tryParse(ratingValue)?.clamp(1, 10) ?? 5;
    }
    
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI-Powered Assessment',
            style: AppTheme.headingStyle.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 20),
          _buildUrgencyRating(urgencyRating, theme),
          const SizedBox(height: 24),
          _buildDiagnosisSection(
            title: 'Primary Diagnosis Suggestion',
            content: _diagnosisData['primaryDiagnosis'] as String? ?? 'Not available',
            icon: Icons.medical_information_outlined,
            theme: theme,
          ),
          const SizedBox(height: 16),
          _buildListSection(
            title: 'Other Possible Considerations',
            items: _diagnosisData['differentialDiagnoses'] as List<dynamic>? ?? [],
            icon: Icons.list_alt_outlined,
            theme: theme,
          ),
          const SizedBox(height: 16),
          _buildListSection(
            title: 'Suggested Next Steps (Investigations)',
            items: _diagnosisData['investigations'] as List<dynamic>? ?? [],
            icon: Icons.science_outlined,
            theme: theme,
          ),
          const SizedBox(height: 16),
          _buildListSection(
            title: 'General Recommendations',
            items: _diagnosisData['recommendations'] as List<dynamic>? ?? [],
            icon: Icons.lightbulb_outline,
             theme: theme,
          ),
          const SizedBox(height: 30),
          _buildDisclaimer(theme),
          const SizedBox(height: 30),
          _buildAppointmentButtons(context, theme),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
  
  Widget _buildUrgencyRating(int rating, ThemeData theme) {
    Color ratingColor;
    String ratingText;
    
    if (rating <= 3) {
      ratingColor = Colors.green.shade600;
      ratingText = 'Low Urgency';
    } else if (rating <= 7) {
      ratingColor = Colors.orange.shade700;
      ratingText = 'Moderate Urgency';
    } else {
      ratingColor = Colors.red.shade700;
      ratingText = 'High Urgency';
    }
    
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: ratingColor,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                'Urgency Assessment',
                style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 16),
           Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
               Text(
                ratingText,
                style: AppTheme.bodyStyle.copyWith(
                  color: ratingColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$rating / 10',
                style: AppTheme.headingStyle.copyWith(
                  color: ratingColor,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: rating / 10,
              backgroundColor: AppTheme.mediumGrey,
              valueColor: AlwaysStoppedAnimation<Color>(ratingColor),
              minHeight: 8,
            ),
          ),
          
        ],
      ),
    );
  }
  
  Widget _buildDiagnosisSection({
    required String title,
    required String content,
    required IconData icon,
    required ThemeData theme,
  }) {
    return GlassContainer(
      isDense: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: theme.colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.subheadingStyle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: AppTheme.bodyStyle.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.9)),
          ),
        ],
      ),
    );
  }
  
  Widget _buildListSection({
    required String title,
    required List<dynamic> items,
    required IconData icon,
    required ThemeData theme,
  }) {
    return GlassContainer(
      isDense: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: theme.colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.subheadingStyle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Text(
              'No specific suggestions provided.',
              style: AppTheme.bodyStyle.copyWith(color: Colors.grey),
            )
          else
            ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10.0, left: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Padding(
                        padding: const EdgeInsets.only(top: 4.0, right: 8.0),
                        child: Icon(Icons.circle, size: 8, color: theme.colorScheme.secondary),
                      ),
                      Expanded(
                        child: Text(
                          item.toString(),
                          style: AppTheme.bodyStyle.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.9)),
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
  
  Widget _buildDisclaimer(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 20.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.secondary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: theme.colorScheme.secondary,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Disclaimer: This AI assessment is for informational purposes only and not a substitute for professional medical advice. Consult a healthcare provider for diagnosis and treatment.',
                style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.8), height: 1.4),
              ),
            ),
          ],
        ),
    );
  }

  Widget _buildAppointmentButtons(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Next Steps',
          style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.video_call_outlined),
                label: const Text('Teleconsultation'),
                onPressed: () {
                  debugPrint('Teleconsultation button pressed');
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Teleconsultation booking not implemented yet.')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.directions_walk_outlined),
                label: const Text('Walk-in'),
                onPressed: () {
                  debugPrint('Walk-in button pressed');
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Walk-in appointment booking not implemented yet.')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  foregroundColor: theme.colorScheme.onSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}