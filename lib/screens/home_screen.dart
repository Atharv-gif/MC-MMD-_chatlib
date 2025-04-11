import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:animate_do/animate_do.dart';

import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../services/theme_provider.dart';
import '../services/period_tracker_provider.dart';
import 'diagnosis/diagnosis_screen.dart';
import 'medical_records/medical_records_screen.dart';
import 'period_tracker/period_tracker_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) { 
      themeProvider.setToPeriodTrackerTheme(false);
    });
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0).copyWith(top: 16.0, bottom: 40.0),
            children: [
              FadeInDown(
                duration: const Duration(milliseconds: 500),
                child: Text(
                  'Dashboard',
                  style: AppTheme.displayStyle.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 36, 
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                duration: const Duration(milliseconds: 500),
                delay: const Duration(milliseconds: 200),
                child: Text(
                  'Your personal health overview.',
                  style: AppTheme.subheadingStyle.copyWith(
                    color: AppTheme.subtleBlueText,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              
              FadeInUp(
                duration: const Duration(milliseconds: 500),
                delay: const Duration(milliseconds: 300),
                child: const PeriodSummaryCard(), 
              ),
              const SizedBox(height: 30),

              FadeInUp(
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 400),
                 child: _buildOptionCard(
                  context,
                  title: 'Make My Diagnosis',
                  description: 'AI symptom analysis',
                  icon: Icons.monitor_heart_outlined,
                  onTap: () => _navigateToScreen(context, const DiagnosisScreen()),
                               ),
              ),
              const SizedBox(height: 20),
              FadeInUp(
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 500),
                 child: _buildOptionCard(
                  context,
                  title: 'Period Tracker Details',
                  description: 'View calendar & settings',
                  icon: Icons.calendar_month_outlined,
                  onTap: () {
                    themeProvider.setToPeriodTrackerTheme(true);
                    _navigateToScreen(context, const PeriodTrackerScreen());
                  },
                 isPeriodTrackerThemed: true,
                ),
              ),
              const SizedBox(height: 20),
              FadeInUp(
                 duration: const Duration(milliseconds: 500),
                 delay: const Duration(milliseconds: 600),
                 child: _buildOptionCard(
                  context,
                  title: 'Medical Records',
                  description: 'Manage health history',
                  icon: Icons.folder_shared_outlined,
                  onTap: () => _navigateToScreen(context, const MedicalRecordsScreen()),
                  isDisabled: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
    bool isPeriodTrackerThemed = false,
    bool isDisabled = false,
  }) {
    final theme = isPeriodTrackerThemed ? AppTheme.periodTrackerTheme : Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Opacity(
      opacity: isDisabled ? 0.5 : 1.0,
      child: GlassContainer(
        padding: const EdgeInsets.all(20.0),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: colorScheme.primary, size: 28),
          ),
          title: Text(
            title,
            style: AppTheme.headingStyle.copyWith(color: colorScheme.onSurface, fontSize: 17),
          ),
          subtitle: Text(
            description,
            style: AppTheme.bodyStyle.copyWith(color: colorScheme.onSurface.withOpacity(0.6), fontSize: 14),
          ),
          trailing: isDisabled ? null : Icon(Icons.arrow_forward_ios_rounded, color: colorScheme.primary.withOpacity(0.7), size: 18),
          onTap: isDisabled ? null : onTap,
          enabled: !isDisabled,
        ),
      ),
    );
  }

  void _navigateToScreen(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          return SlideTransition(position: offsetAnimation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }
}

class PeriodSummaryCard extends StatelessWidget {
  const PeriodSummaryCard({super.key});

  Future<void> _selectLastPeriodDate(BuildContext context, PeriodTrackerProvider provider) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: provider.periodData.lastPeriodDate ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime.now(),
      helpText: 'Select Last Period Start Date',
      builder: (context, child) {
        return Theme(
          data: AppTheme.lightTheme.copyWith(
            colorScheme: AppTheme.lightTheme.colorScheme.copyWith(
              primary: AppTheme.primaryPink,
              surface: AppTheme.white,
              onSurface: AppTheme.darkGreyText,
            ),
            dialogBackgroundColor: AppTheme.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != provider.periodData.lastPeriodDate) {
      provider.updateLastPeriodDate(picked);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Last period date updated.'), duration: Duration(seconds: 2)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final periodProvider = context.watch<PeriodTrackerProvider>();
    final periodData = periodProvider.periodData;
    final theme = Theme.of(context);

    String countdownText = 'Log period to see prediction';
    String statusText = 'Update your cycle details';
    Color statusColor = theme.colorScheme.secondary;
    bool isFertile = false;
    int daysUntil = 0;

    if (periodData.lastPeriodDate != null) {
      final nextDate = periodData.estimatedNextPeriodDate;
      if (nextDate != null) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final nextPeriodDay = DateTime(nextDate.year, nextDate.month, nextDate.day);
        daysUntil = nextPeriodDay.difference(today).inDays;

        if (daysUntil > 0) {
          countdownText = 'Next Period in $daysUntil day${daysUntil == 1 ? '' : 's'}';
        } else if (daysUntil == 0) {
          countdownText = 'Period Due Today';
        } else {
           final daysSinceStart = today.difference(DateTime(periodData.lastPeriodDate!.year, periodData.lastPeriodDate!.month, periodData.lastPeriodDate!.day)).inDays;
           if (daysSinceStart >= 0 && daysSinceStart < periodData.periodLength) {
              countdownText = 'Period Day ${daysSinceStart + 1}';
           } else {
             countdownText = 'Period was ${-daysUntil} day${-daysUntil == 1 ? '' : 's'} ago';
           }
        }

        isFertile = periodData.isDateInFertileWindow(now);
        if (isFertile) {
          statusText = 'Fertile Window - Use Protection';
          statusColor = Colors.orange.shade700;
        } else {
          statusText = 'Low Chance of Pregnancy';
          statusColor = Colors.green.shade600;
        }
      } else {
         countdownText = 'Set cycle length';
      }
    }

    return GlassContainer(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                countdownText,
                style: AppTheme.headingStyle.copyWith(color: theme.colorScheme.primary, fontSize: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                isFertile ? Icons.notification_important_outlined : Icons.shield_outlined,
                color: statusColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                statusText,
                style: AppTheme.bodyStyle.copyWith(color: statusColor, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
             width: double.infinity,
             child: TextButton.icon(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                label: Text('Log Last Period Start', style: AppTheme.subheadingStyle.copyWith(fontSize: 15)),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                ),
                onPressed: () => _selectLastPeriodDate(context, periodProvider),
             ),
           ),
           const SizedBox(height: 8),
           Center(
             child: Text(
               'Last logged: ${periodProvider.formatDate(periodData.lastPeriodDate)}',
               style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6)),
             ),
           ),
        ],
      ),
    );
  }
} 