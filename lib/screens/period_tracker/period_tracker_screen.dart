import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; // For date formatting
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../services/theme_provider.dart';
import '../../services/period_tracker_provider.dart';

class PeriodTrackerScreen extends StatefulWidget {
  const PeriodTrackerScreen({super.key});

  @override
  State<PeriodTrackerScreen> createState() => _PeriodTrackerScreenState();
}

class _PeriodTrackerScreenState extends State<PeriodTrackerScreen> {
  final TextEditingController _cycleLengthController = TextEditingController();
  final TextEditingController _periodLengthController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Set theme to period tracker when the screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ThemeProvider>(context, listen: false).setToPeriodTrackerTheme(true);
      // Initialize text fields with current values from provider
      final periodProvider = Provider.of<PeriodTrackerProvider>(context, listen: false);
      _cycleLengthController.text = periodProvider.periodData.cycleLength.toString();
      _periodLengthController.text = periodProvider.periodData.periodLength.toString();
    });
  }

  @override
  void dispose() {
    // Reset theme when leaving this screen IF it was the active one
    // Provider.of<ThemeProvider>(context, listen: false).setToPeriodTrackerTheme(false);
    _cycleLengthController.dispose();
    _periodLengthController.dispose();
    super.dispose();
  }

  Future<void> _selectLastPeriodDate(BuildContext context, PeriodTrackerProvider provider) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: provider.periodData.lastPeriodDate ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 1), // Allow selecting up to 1 year ago
      lastDate: DateTime.now(),
      builder: (context, child) {
        // Apply pink theme to the date picker
        return Theme(
          data: AppTheme.periodTrackerTheme.copyWith(
            colorScheme: AppTheme.periodTrackerTheme.colorScheme.copyWith(
              surface: AppTheme.white, // Ensure background is white
              onSurface: AppTheme.darkPinkText, // Text color
            ),
            dialogBackgroundColor: AppTheme.veryLightPink, // Dialog bg
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != provider.periodData.lastPeriodDate) {
      provider.updateLastPeriodDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to changes in the provider
    final periodProvider = context.watch<PeriodTrackerProvider>();
    final periodData = periodProvider.periodData;
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Period Tracker'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          child: periodProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildContent(context, periodProvider, periodData, theme),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, PeriodTrackerProvider provider, PeriodData data, ThemeData theme) {
     final nextDate = data.estimatedNextPeriodDate;
     final fertileStart = data.estimatedFertileWindowStart;
     final fertileEnd = data.estimatedFertileWindowEnd;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      children: [
        Text(
          'Cycle Overview',
          style: AppTheme.headingStyle.copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 20),
        
        // Prediction Card
        GlassContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_month_outlined, color: theme.colorScheme.primary, size: 24),
                  const SizedBox(width: 10),
                  Text('Next Estimated Period', style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.onSurface)),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  provider.formatDate(nextDate),
                  style: AppTheme.displayStyle.copyWith(color: theme.colorScheme.primary, fontSize: 28),
                ),
              ),
              if (nextDate != null)
                Center(
                  child: Text(
                    '(in ${nextDate.difference(DateTime.now()).inDays + 1} days)', // Simple days calculation
                    style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.secondary),
                  ),
                ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                 children: [
                  Icon(Icons.opacity_outlined, color: theme.colorScheme.secondary, size: 24),
                  const SizedBox(width: 10),
                  Text('Estimated Fertile Window', style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.onSurface)),
                ],
              ),
              const SizedBox(height: 10),
               Center(
                child: Text(
                  fertileStart != null && fertileEnd != null
                      ? '${provider.formatDate(fertileStart)} - ${provider.formatDate(fertileEnd)} '
                      : 'Set last period date first',
                  textAlign: TextAlign.center,
                  style: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w500, color: theme.colorScheme.secondary),
                ),
              ),
               const SizedBox(height: 8),
              Center(
                 child: Text(
                   'Use protection if avoiding pregnancy.',
                   style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.secondary.withOpacity(0.8)),
                 )
               )
            ],
          ),
        ),
        const SizedBox(height: 24),
        
        // Settings Section
        Text(
          'Settings',
          style: AppTheme.headingStyle.copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 16),

        // Last Period Date Setting
        GlassContainer(
          isDense: true,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Icon(Icons.edit_calendar_outlined, color: theme.colorScheme.primary),
            title: Text('Last Period Start Date', style: AppTheme.subheadingStyle.copyWith(fontSize: 16)),
            trailing: Text(
              provider.formatDate(data.lastPeriodDate),
              style: AppTheme.bodyStyle.copyWith(color: theme.colorScheme.secondary, fontWeight: FontWeight.w500),
            ),
            onTap: () => _selectLastPeriodDate(context, provider),
          ),
        ),
        const SizedBox(height: 12),

        // Cycle Length Setting
        GlassContainer(
          isDense: true,
          child: Padding(
             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.hourglass_bottom_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 16),
                Expanded(child: Text('Average Cycle Length', style: AppTheme.subheadingStyle.copyWith(fontSize: 16))),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _cycleLengthController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      suffixText: 'days',
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      isDense: true,
                       fillColor: theme.colorScheme.surface.withOpacity(0.3),
                       border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)
                    ),
                    style: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w500),
                    onSubmitted: (value) {
                      final length = int.tryParse(value);
                      if (length != null) provider.updateCycleLength(length);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
         const SizedBox(height: 12),

         // Period Length Setting
        GlassContainer(
          isDense: true,
          child: Padding(
             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.water_drop_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 16),
                Expanded(child: Text('Average Period Length', style: AppTheme.subheadingStyle.copyWith(fontSize: 16))),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _periodLengthController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                     decoration: InputDecoration(
                      suffixText: 'days',
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      isDense: true,
                      fillColor: theme.colorScheme.surface.withOpacity(0.3),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)
                    ),
                    style: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w500),
                    onSubmitted: (value) {
                      final length = int.tryParse(value);
                      if (length != null) provider.updatePeriodLength(length);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
         const SizedBox(height: 24),
          _buildDisclaimer(),
      ],
    );
  }

   Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppTheme.mediumGrey.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.secondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Estimations are based on average data and may not be perfectly accurate. This feature is for informational purposes only.',
                style: AppTheme.captionStyle.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
              ),
            ),
          ],
        ),
    );
  }
} 