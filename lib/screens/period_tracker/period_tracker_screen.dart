import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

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

  // Calendar state
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Provider.of<ThemeProvider>(context, listen: false).setToPeriodTrackerTheme(true); // Removed: Theme is now set directly in build
      final periodProvider = Provider.of<PeriodTrackerProvider>(context, listen: false);
      if (!periodProvider.isLoading) {
         _initializeControllers(periodProvider);
      }
    });
  }

  void _initializeControllers(PeriodTrackerProvider provider) {
     _cycleLengthController.text = provider.periodData.cycleLength.toString();
     _periodLengthController.text = provider.periodData.periodLength.toString();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize controllers if data loads after initial initState
    final periodProvider = Provider.of<PeriodTrackerProvider>(context);
    if (!periodProvider.isLoading && _cycleLengthController.text.isEmpty) {
       _initializeControllers(periodProvider);
    }
  }

  @override
  void dispose() {
    _cycleLengthController.dispose();
    _periodLengthController.dispose();
    // Reset theme when leaving this screen
    // Use addPostFrameCallback to avoid calling setState during dispose
    WidgetsBinding.instance.addPostFrameCallback((_) {
       if (mounted) { // Although unlikely needed in dispose, good practice
         // Provider.of<ThemeProvider>(context, listen: false).setToPeriodTrackerTheme(false); // Removed: Theme is now set directly in build
       }
    });
    super.dispose();
  }

  // Function to handle date selection on the calendar
  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    // Normalize dates to midnight for comparison
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final normalizedSelectedDay = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);

    // Check if the selected day is in the future
    if (normalizedSelectedDay.isAfter(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot log data for future dates.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return; // Do not proceed
    }

    // Proceed if the day is not the same as the already selected one
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay; // update `_focusedDay` here as well
      });
      // Show the daily logging UI
      _showDailyLogDialog(context, selectedDay);
    }
  }

  // --- Date Picker for Initial Setup (if needed) or Manual Override ---
  Future<void> _selectInitialLastPeriodDate(BuildContext context, PeriodTrackerProvider provider) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: provider.periodData.lastPeriodStartDate ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime.now(),
      helpText: 'Select Last Period Start Date',
      builder: (context, child) {
        return Theme(
          data: AppTheme.periodTrackerTheme.copyWith(
             colorScheme: AppTheme.periodTrackerTheme.colorScheme.copyWith(
                surface: AppTheme.white,
                onSurface: AppTheme.darkPinkText,
                primary: AppTheme.primaryPink, // Ensure picker buttons use primary
                onPrimary: AppTheme.white,
             ),
             dialogBackgroundColor: AppTheme.veryLightPink,
           ),
          child: child!,
        );
      },
    );
    if (picked != null) {
       // Use logPeriodStart for consistency, it handles history and updates lastPeriodDate
      await provider.logPeriodStart(picked);
      // Update text controllers as lengths might be defaults
      _initializeControllers(provider);
       setState(() {}); // Rebuild to reflect the new data
    }
  }
  // --- End Date Picker ---

  // --- Daily Log UI ---
  void _showDailyLogDialog(BuildContext context, DateTime date) {
     final provider = Provider.of<PeriodTrackerProvider>(context, listen: false);
     final existingLog = provider.periodData.getLogForDate(date);
     final formattedDate = DateFormat.yMMMd().format(date);
     final theme = Theme.of(context);
     final normalizedDate = provider.periodData.normalizeDate(date);

     showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
         builder: (BuildContext context, StateSetter setSheetState) {
           FlowLevel? selectedFlow = existingLog?.flow;
           
           // Determine state based on loggedPeriods
           final periodLogForDay = provider.periodData.loggedPeriods
               .cast<PeriodLog?>() 
               .firstWhere(
                 (log) => log != null && provider.periodData.normalizeDate(log.start) == normalizedDate,
                 orElse: () => null); 
           final isPeriodStartDate = periodLogForDay != null;
           final isOngoingPeriod = provider.periodData.loggedPeriods.any((log) => log.duration == null);
           final latestOngoingLog = isOngoingPeriod 
              ? provider.periodData.loggedPeriods.lastWhere((log) => log.duration == null) 
              : null;
           final canEndPeriod = latestOngoingLog != null && !normalizedDate.isBefore(provider.periodData.normalizeDate(latestOngoingLog.start));
           final canStartPeriod = !isOngoingPeriod && !isPeriodStartDate;

           return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: GlassContainer(
              borderRadius: 25.0, 
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: SingleChildScrollView( 
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Log for $formattedDate', style: AppTheme.headingStyle.copyWith(color: AppTheme.primaryPink)),
                      const SizedBox(height: 20),

                      // --- Flow Dropdown --- (Replaced Intercourse)
                      Text('Flow:', style: AppTheme.subheadingStyle.copyWith(fontSize: 16, color: AppTheme.darkPinkText)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<FlowLevel?>(
                         value: selectedFlow,
                         items: [null, ...FlowLevel.values].map((FlowLevel? level) {
                           String text;
                           if (level == null) {
                             text = 'Not Logged';
                           } else {
                             text = level.name[0].toUpperCase() + level.name.substring(1);
                           }
                           return DropdownMenuItem<FlowLevel?>(
                             value: level,
                             child: Text(text),
                           );
                         }).toList(),
                         onChanged: (FlowLevel? newValue) {
                            setSheetState(() { 
                              selectedFlow = newValue;
                            });
                         },
                        decoration: InputDecoration(
                          hintText: 'Select flow level',
                           fillColor: theme.colorScheme.surface.withOpacity(0.4),
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          isDense: true,
                        ),
                         style: AppTheme.bodyStyle.copyWith(color: AppTheme.darkPinkText),
                         dropdownColor: AppTheme.veryLightPink.withOpacity(0.95),
                      ),
                      const SizedBox(height: 24),

                      // --- Period Start/End Buttons ---
                       Row(
                         mainAxisAlignment: MainAxisAlignment.spaceAround, 
                         children: [
                           ElevatedButton.icon(
                             icon: Icon(Icons.add_circle_outline, size: 18),
                             label: const Text('Start Period', textAlign: TextAlign.center),
                             style: ElevatedButton.styleFrom(
                               backgroundColor: canStartPeriod ? AppTheme.primaryPink : Colors.grey,
                               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                             ),
                             onPressed: !canStartPeriod ? null : () async {
                               await provider.logPeriodStart(date);
                             },
                           ),
                            ElevatedButton.icon(
                             icon: Icon(Icons.check_circle_outline, size: 18),
                             label: const Text('End Period', textAlign: TextAlign.center),
                             style: ElevatedButton.styleFrom(
                                backgroundColor: canEndPeriod ? AppTheme.primaryPink.withOpacity(0.8) : Colors.grey,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                             ),
                             onPressed: !canEndPeriod ? null : () async {
                               await provider.logPeriodEnd(date);
                             },
                           ),
                         ],
                      ),
                       const SizedBox(height: 12),
                       // --- Remove Period Log Button (if applicable) ---
                       if (isPeriodStartDate)
                         Center(
                           child: TextButton.icon(
                             icon: Icon(Icons.delete_outline, size: 18, color: Colors.red.shade700),
                             label: Text('Remove Period Start Log', style: TextStyle(color: Colors.red.shade700)),
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                             onPressed: () async {
                               bool confirm = await showDialog<bool>(
                                 context: context,
                                 builder: (context) => AlertDialog(
                                   title: const Text('Confirm Removal'),
                                   content: const Text('Are you sure you want to remove the period log starting on this date?'),
                                   actions: [
                                     TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                     TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
                                   ],
                                 )
                               ) ?? false;
                               if (confirm) {
                                 await provider.removePeriodLog(date);
                                 Navigator.pop(context);
                               }
                             },
                           ),
                         ),
                       const SizedBox(height: 20),
                      // --- Save Button (Now saves flow) ---
                       Center(
                         child: ElevatedButton(
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12)),
                           onPressed: () {
                             final newLog = DailyLog(
                               flow: selectedFlow, // Save selected flow
                             );
                             provider.logDailyData(date, newLog);
                             Navigator.pop(context); 
                           },
                           child: const Text('Save Log'), 
                         ),
                       ),
                      const SizedBox(height: 10), 
                    ],
                  ),
                ),
              ),
            ),
          ); 
        },
      ),
    );
  }
  // --- End Daily Log UI ---


  @override
  Widget build(BuildContext context) {
    final periodProvider = context.watch<PeriodTrackerProvider>();
    final periodData = periodProvider.periodData;
    // final theme = Theme.of(context); // We'll use the explicit theme below

    // Define the period tracker theme directly
    final periodTheme = AppTheme.periodTrackerTheme;

    // Handle loading state
     if (periodProvider.isLoading) {
       // Use the period theme even for the loading screen
      return Theme(
         data: periodTheme,
         child: Scaffold(
           extendBodyBehindAppBar: true,
           appBar: AppBar(title: const Text('Period Tracker')),
           body: Container(
             decoration: AppTheme.getBackgroundDecoration(context, themeOverride: periodTheme), // Pass theme override
             child: const Center(child: CircularProgressIndicator(color: AppTheme.primaryPink))
           ),
         ),
      );
    }

     // Handle onboarding state (basic version)
     if (periodData.lastPeriodStartDate == null && periodData.loggedPeriods.isEmpty) {
        // Use the period theme for the onboarding screen
       return Theme(
         data: periodTheme,
         child: _buildOnboardingView(context, periodProvider),
       );
     }

     // --- Main Screen Build with Explicit Theme --- 
    return Theme(
       data: periodTheme, // Apply the pink theme directly here
       child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Period Tracker'),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Container(
          decoration: AppTheme.getBackgroundDecoration(context, themeOverride: periodTheme), // Pass theme override
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              children: [
                _buildSummaryView(context, periodProvider, periodData, periodTheme), // Pass the theme
                const SizedBox(height: 24),
                _buildSettingsSection(context, periodProvider, periodData, periodTheme), // Pass the theme
              ],
            ),
          ),
        ),
      ),
    );
  }

 // --- Onboarding View Widget ---
 Widget _buildOnboardingView(BuildContext context, PeriodTrackerProvider provider) {
   return Scaffold(
     extendBodyBehindAppBar: true,
     appBar: AppBar(title: const Text('Welcome!')),
     body: Container(
       decoration: AppTheme.getBackgroundDecoration(context),
       child: Center(
         child: Padding(
           padding: const EdgeInsets.all(24.0),
           child: GlassContainer(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                child: Column(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                   Icon(Icons.favorite_border, size: 60, color: AppTheme.primaryPink),
                   const SizedBox(height: 20),
                   Text(
                     'Set up Period Tracking',
                     style: AppTheme.headingStyle.copyWith(color: AppTheme.primaryPink),
                     textAlign: TextAlign.center,
                   ),
                   const SizedBox(height: 15),
                   Text(
                     'Please select the start date of your last period to begin calculating your cycle.',
                     style: AppTheme.bodyStyle.copyWith(color: AppTheme.darkPinkText),
                     textAlign: TextAlign.center,
                   ),
                   const SizedBox(height: 30),
                   ElevatedButton.icon(
                     icon: const Icon(Icons.calendar_today),
                     label: const Text('Select Last Period Date'),
                     onPressed: () => _selectInitialLastPeriodDate(context, provider),
                   ),
                   const SizedBox(height: 20),
                   Text(
                      'You can adjust cycle and period length in the settings later (defaults: ${provider.periodData.cycleLength} / ${provider.periodData.periodLength} days).',
                      style: AppTheme.captionStyle.copyWith(color: AppTheme.subtlePinkText),
                      textAlign: TextAlign.center,
                    ),
                 ],
               ),
             ),
           ),
         ),
       ),
     ),
   );
 }
 // --- End Onboarding ---

  // --- Summary View Widget ---
  Widget _buildSummaryView(BuildContext context, PeriodTrackerProvider provider, PeriodData data, ThemeData theme) {
    final now = DateTime.now();
    final normalizedToday = data.normalizeDate(now);
    
    String pregnancyChance = "Low";
    IconData chanceIcon = Icons.shield_moon_outlined; // Shield for low chance
    Color chanceColor = Colors.blueGrey.shade600;

    if (data.isDateInLoggedPeriod(normalizedToday)) {
       pregnancyChance = "Low (Period)";
       chanceColor = AppTheme.primaryPink;
       chanceIcon = Icons.water_drop; // Filled drop for period
    } else if (data.isDateInEstimatedFertileWindow(normalizedToday)) {
      pregnancyChance = "High";
      chanceColor = Colors.green.shade600;
       chanceIcon = Icons.favorite; // Filled heart for high chance
    }

    String daysToPeriodText = "-";
    if (data.estimatedNextPeriodDate != null) {
      final difference = data.estimatedNextPeriodDate!.difference(normalizedToday).inDays;
      if (difference == 0) {
         daysToPeriodText = "Expected today";
      } else if (difference < 0) {
        daysToPeriodText = "${-difference} ${difference == -1 ? 'day' : 'days'} late"; // Changed wording
      } else {
        daysToPeriodText = "in $difference ${difference == 1 ? 'day' : 'days'}";
      }
    }

    String daysToOvulationText = "-";
    if (data.estimatedOvulationDay != null) {
       final difference = data.estimatedOvulationDay!.difference(normalizedToday).inDays;
       if (difference == 0) {
         daysToOvulationText = "Est. today";
      } else if (difference < 0) {
        daysToOvulationText = "Est. ${-difference} ${difference == -1 ? 'day' : 'days'} ago";
      } else {
        daysToOvulationText = "in $difference ${difference == 1 ? 'day' : 'days'}";
      }
    }

    return GlassContainer(
       // Removed internalDecoration - apply gradient/style to child if needed
       // internalDecoration: BoxDecoration(...),
       child: Padding(
         padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
          child: Column(
           crossAxisAlignment: CrossAxisAlignment.stretch, 
            children: [
              Text(
                'Today\'s Cycle Status', // Escaped apostrophe
                style: AppTheme.headingStyle.copyWith(color: AppTheme.primaryPink, fontSize: 19, fontWeight: FontWeight.w600),
                 textAlign: TextAlign.center,
              ),
               Padding(
                 padding: const EdgeInsets.symmetric(vertical: 4.0),
                 child: Text(
                   DateFormat.yMMMMEEEEd().format(now), 
                   textAlign: TextAlign.center,
                   style: AppTheme.captionStyle.copyWith(color: AppTheme.subtlePinkText, fontSize: 13),
                 ),
               ),
              const SizedBox(height: 20),
              IntrinsicHeight( 
                 child: Row(
                   mainAxisAlignment: MainAxisAlignment.spaceAround,
                   crossAxisAlignment: CrossAxisAlignment.center, 
                   children: [
                     _buildSummaryItem('Pregnancy Chance', pregnancyChance, chanceColor, Icons.pregnant_woman_outlined),
                     const VerticalDivider(width: 1, thickness: 1, indent: 10, endIndent: 10, color: AppTheme.lightPink),
                     _buildSummaryItem('Next Period', daysToPeriodText, AppTheme.primaryPink, Icons.calendar_today_outlined),
                     const VerticalDivider(width: 1, thickness: 1, indent: 10, endIndent: 10, color: AppTheme.lightPink),
                     _buildSummaryItem('Next Ovulation', daysToOvulationText, Colors.green.shade600, Icons.adjust_outlined),
                   ],
                 ),
              ),
               const SizedBox(height: 28),

               // --- Add Period Start/End Buttons Here ---
               _buildPeriodActionButtons(context, provider, data),
               const SizedBox(height: 15), // Space before calendar button

               Center(
                 child: TextButton.icon( // Keep calendar button less prominent
                   icon: const Icon(Icons.calendar_month_outlined, size: 18),
                   label: const Text('View Full Calendar'),
                   style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryPink, 
                    textStyle: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w600),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                   ),
                  onPressed: () {
                    _showCalendarDialog(context, provider, data, theme);
                  },
                ),
               )
            ],
          ),
        ),
     );
  }

  Widget _buildSummaryItem(String label, String value, Color valueColor, IconData icon) {
    return Expanded( 
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center, 
        children: [
           Icon(icon, color: valueColor, size: 28), // Keep icon size reasonable
           const SizedBox(height: 8),
           Text(
             label, // Added label back
             style: AppTheme.captionStyle.copyWith(color: AppTheme.subtlePinkText, fontSize: 11), // Smaller label text
             textAlign: TextAlign.center,
           ),
           const SizedBox(height: 5),
          Text(
            value,
             style: AppTheme.subheadingStyle.copyWith(color: valueColor, fontSize: 16, fontWeight: FontWeight.bold, height: 1.2), // Value text slightly larger
            textAlign: TextAlign.center,
             maxLines: 2, 
             overflow: TextOverflow.ellipsis, 
          ),
        ],
      ),
    );
  }

  // --- New Widget for Period Start/End Buttons ---
  Widget _buildPeriodActionButtons(BuildContext context, PeriodTrackerProvider provider, PeriodData data) {
     final now = DateTime.now();
     final normalizedToday = data.normalizeDate(now);

     // Determine state based on loggedPeriods for today
     final periodLogForToday = data.loggedPeriods
         .cast<PeriodLog?>()
         .firstWhere(
           (log) => log != null && data.normalizeDate(log.start) == normalizedToday,
           orElse: () => null);
     final isPeriodStartDateToday = periodLogForToday != null;
     final isOngoingPeriod = data.loggedPeriods.any((log) => log.duration == null);
     final latestOngoingLog = isOngoingPeriod 
        ? data.loggedPeriods.lastWhere((log) => log.duration == null) 
        : null;
     final canEndPeriodToday = latestOngoingLog != null && !normalizedToday.isBefore(data.normalizeDate(latestOngoingLog.start));
     final canStartPeriodToday = !isOngoingPeriod && !isPeriodStartDateToday;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
         // --- Start Period Button ---
         Expanded( // Wrap with Expanded
           child: ElevatedButton.icon(
             icon: Icon(Icons.add_circle_outline, size: 18),
             label: const Text('Start Period', textAlign: TextAlign.center), // Shortened text
             style: ElevatedButton.styleFrom(
               backgroundColor: canStartPeriodToday ? AppTheme.primaryPink : Colors.grey,
               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10), 
             ),
             onPressed: !canStartPeriodToday ? null : () async {
               await provider.logPeriodStart(now);
             },
           ),
         ),
         const SizedBox(width: 12), 
         // --- End Period Button ---
          Expanded( // Wrap with Expanded
            child: ElevatedButton.icon(
             icon: Icon(Icons.check_circle_outline, size: 18),
             label: const Text('End Period', textAlign: TextAlign.center), // Shortened text
             style: ElevatedButton.styleFrom(
                backgroundColor: canEndPeriodToday ? AppTheme.primaryPink.withOpacity(0.8) : Colors.grey,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10), 
             ),
             onPressed: !canEndPeriodToday ? null : () async {
               await provider.logPeriodEnd(now);
             },
           ),
          ),
      ],
    );
  }

  // --- Show Calendar Dialog ---
  void _showCalendarDialog(BuildContext context, PeriodTrackerProvider provider, PeriodData data, ThemeData theme) {
     showDialog(
      context: context,
      builder: (context) => AlertDialog(
         contentPadding: const EdgeInsets.all(0), 
         backgroundColor: Colors.transparent, 
         insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 40), 
         content: SizedBox(
           width: MediaQuery.of(context).size.width * 0.95, 
           child: StatefulBuilder(
             builder: (context, setDialogState) {
               return _buildCalendar(context, provider, data, theme); 
             },
           ),
         ),
       ),
     );
   }

  // --- Calendar Widget ---
  Widget _buildCalendar(BuildContext context, PeriodTrackerProvider provider, PeriodData data, ThemeData theme) {
    // Define the calendar range (e.g., 1 year past, 1 year future)
     final now = DateTime.now();
     final firstCalendarDay = DateTime.utc(now.year - 1, now.month, 1);
     final lastCalendarDay = DateTime.utc(now.year + 1, now.month + 1, 0); // End of month, 1 year future

     // Pre-calculate predictions for the visible range to optimize builders
     // Note: This is a basic optimization. For very large ranges or frequent 
     // rebuilds, more sophisticated caching might be needed.
     // final visiblePeriodStarts = data.getPredictedPeriodStarts(firstCalendarDay, lastCalendarDay);
     // final visibleOvulationDays = data.getPredictedOvulationDays(firstCalendarDay, lastCalendarDay);

    return GlassContainer(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: TableCalendar(
          locale: 'en_US', 
          firstDay: firstCalendarDay, // Use calculated start date
          lastDay: lastCalendarDay, // Use calculated end date
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          calendarFormat: _calendarFormat,
          startingDayOfWeek: StartingDayOfWeek.monday, 
          headerStyle: HeaderStyle(
             formatButtonVisible: false, 
             titleCentered: true,
             titleTextStyle: AppTheme.headingStyle.copyWith(color: AppTheme.darkPinkText, fontSize: 18),
             leftChevronIcon: Icon(Icons.chevron_left, color: AppTheme.primaryPink),
             rightChevronIcon: Icon(Icons.chevron_right, color: AppTheme.primaryPink),
          ),
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            defaultTextStyle: AppTheme.bodyStyle.copyWith(fontSize: 15, color: AppTheme.darkPinkText),
            weekendTextStyle: AppTheme.bodyStyle.copyWith(fontSize: 15, color: AppTheme.darkPinkText.withOpacity(0.7)), // Adjust weekend color
            todayDecoration: const BoxDecoration(shape: BoxShape.circle), // Remove default today decoration (handled in builder)
            todayTextStyle: AppTheme.bodyStyle.copyWith(fontSize: 15, color: AppTheme.primaryBlue, fontWeight: FontWeight.bold), // Keep text style
            selectedDecoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.7),
              shape: BoxShape.circle,
            ),
            selectedTextStyle: AppTheme.bodyStyle.copyWith(fontSize: 15, color: AppTheme.white, fontWeight: FontWeight.bold),
          ),
          onDaySelected: _onDaySelected,
          onPageChanged: (focusedDay) {
            // Update focused day when page changes
             setState(() {
              _focusedDay = focusedDay;
            });
          },
          calendarBuilders: CalendarBuilders(
             defaultBuilder: (context, date, focusedDay) {
                final normalizedDate = data.normalizeDate(date);
                // Use the correct range-aware prediction methods
                bool isPeriod = data.isDateInAnyPeriod(normalizedDate, firstCalendarDay, lastCalendarDay);
                bool isFertile = data.isDateInPredictedFertileWindow(normalizedDate, firstCalendarDay, lastCalendarDay);
                // Check specific ovulation days 
                 bool isOvulation = data.getPredictedOvulationDays(firstCalendarDay, lastCalendarDay).any((d) => isSameDay(d, normalizedDate)) || isSameDay(data.estimatedOvulationDay, normalizedDate);
                bool isToday = isSameDay(DateTime.now(), date);

                BoxDecoration decoration = const BoxDecoration(shape: BoxShape.circle); 
                Color textColor = AppTheme.darkPinkText;
                Widget? overlayIcon;
                Color dayBackgroundColor = Colors.transparent; 

                if (isPeriod) {
                  dayBackgroundColor = AppTheme.primaryPink.withOpacity(0.2);
                   textColor = AppTheme.primaryPink;
                } else if (isFertile) {
                  dayBackgroundColor = Colors.green.shade100.withOpacity(0.6); 
                  if (isOvulation) {
                     overlayIcon = const Icon(Icons.favorite, size: 14, color: Colors.green);
                  }
                } else {
                   dayBackgroundColor = Colors.yellow.shade100.withOpacity(0.5);
                   textColor = Colors.orange.shade800;
                }
                
                // Apply weekend text color if not period/fertile (Use base dark text for weekends)
                if (date.weekday >= DateTime.saturday && !(isPeriod || isFertile)) {
                   textColor = AppTheme.darkPinkText.withOpacity(0.7); // Slightly dimmer default text
                }

                decoration = BoxDecoration(
                   color: dayBackgroundColor,
                   shape: BoxShape.circle,
                   border: isToday ? Border.all(color: AppTheme.primaryBlue, width: 1.5) : null,
                );
                 if(isToday) {
                   // Use todayTextStyle defined in calendarStyle for consistency
                   textColor = AppTheme.primaryBlue;
                 }

                return Container(
                   margin: const EdgeInsets.all(4.0),
                   decoration: decoration,
                   child: Stack(
                    alignment: Alignment.center,
                     children: [
                       Center(
                         child: Text('${date.day}', style: AppTheme.bodyStyle.copyWith(fontSize: 15, color: textColor, fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
                       ),
                       if (overlayIcon != null)
                          Positioned(bottom: 2, child: overlayIcon),
                     ],
                   ),
                );
            },
             selectedBuilder: (context, date, focusedDay) {
                 final normalizedDate = data.normalizeDate(date);
                 bool isOvulation = data.getPredictedOvulationDays(firstCalendarDay, lastCalendarDay).any((d) => isSameDay(d, normalizedDate)) || isSameDay(data.estimatedOvulationDay, normalizedDate);
                 Widget? overlayIcon = isOvulation ? const Icon(Icons.favorite, size: 14, color: AppTheme.white) : null;

                 return Container(
                   margin: const EdgeInsets.all(4.0),
                   decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.7),
                      shape: BoxShape.circle,
                   ),
                   child: Stack(
                    alignment: Alignment.center,
                     children: [
                       Center(
                         child: Text('${date.day}', style: AppTheme.bodyStyle.copyWith(fontSize: 15, color: AppTheme.white, fontWeight: FontWeight.bold)),
                       ),
                        if (overlayIcon != null)
                          Positioned(bottom: 2, child: overlayIcon),
                     ],
                   ),
                 );
            },
              outsideBuilder: (context, date, focusedDay) {
                 return Container(
                   margin: const EdgeInsets.all(4.0),
                   alignment: Alignment.center,
                   child: Text(
                     '${date.day}',
                     style: AppTheme.bodyStyle.copyWith(fontSize: 15, color: AppTheme.subtlePinkText.withOpacity(0.5)),
                   ),
                 );
              },
          ),
        ),
      ),
    );
  }
  // --- End Calendar Widget ---

  // --- Settings Section Widget ---
  Widget _buildSettingsSection(BuildContext context, PeriodTrackerProvider provider, PeriodData data, ThemeData theme) {
    // Format calculated averages for display
    final cycleLengthText = data.cycleLength == PeriodData.defaultCycleLength ? '${data.cycleLength} (Default)' : '${data.cycleLength} (Avg)';
    final periodLengthText = data.periodLength == PeriodData.defaultPeriodLength ? '${data.periodLength} (Default)' : '${data.periodLength} (Avg)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Text(
          'Cycle Averages', // Changed title
          style: AppTheme.headingStyle.copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 16),
        // Display Cycle Length (Read-only)
        GlassContainer(
          isDense: true,
          child: ListTile(
             contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
             leading: Icon(Icons.hourglass_bottom_outlined, color: theme.colorScheme.primary),
             title: Text('Average Cycle Length', style: AppTheme.subheadingStyle.copyWith(fontSize: 16)),
             trailing: Text(
               cycleLengthText,
               style: AppTheme.bodyStyle.copyWith(color: theme.colorScheme.secondary, fontWeight: FontWeight.w500),
             ),
           ),
        ),
         const SizedBox(height: 12),
         // Display Period Length (Read-only)
         GlassContainer(
          isDense: true,
           child: ListTile(
             contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
             leading: Icon(Icons.water_drop_outlined, color: theme.colorScheme.primary),
             title: Text('Average Period Length', style: AppTheme.subheadingStyle.copyWith(fontSize: 16)),
             trailing: Text(
               periodLengthText,
               style: AppTheme.bodyStyle.copyWith(color: theme.colorScheme.secondary, fontWeight: FontWeight.w500),
             ),
           ),
        ),
         const SizedBox(height: 12),
          Padding(
             padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
             child: Text(
               'Averages are calculated based on your last 5 logged cycles.',
               style: AppTheme.captionStyle.copyWith(color: AppTheme.subtlePinkText),
             ),
           ),
      ],
    );
  }
  // --- End Settings Section ---
} 