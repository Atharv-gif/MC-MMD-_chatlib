import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/doctor_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import 'payment_screen.dart';

class DateTimeSelectionScreen extends StatefulWidget {
  final Doctor doctor;

  const DateTimeSelectionScreen({super.key, required this.doctor});

  @override
  State<DateTimeSelectionScreen> createState() => _DateTimeSelectionScreenState();
}

class _DateTimeSelectionScreenState extends State<DateTimeSelectionScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Book with ${widget.doctor.name}'),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCalendar(theme),
              const SizedBox(height: 24),
              if (_selectedDay != null) _buildTimeSlots(theme),
            ],
          ),
        ),
      ),
      floatingActionButton: _selectedTime != null
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PaymentScreen(
                      doctor: widget.doctor,
                      selectedDate: _selectedDay!,
                      selectedTime: _selectedTime!,
                    ),
                  ),
                );
              },
              label: const Text('Confirm Booking'),
              icon: const Icon(Icons.check),
            )
          : null,
    );
  }

  Widget _buildCalendar(ThemeData theme) {
    return GlassContainer(
      child: TableCalendar(
        firstDay: DateTime.now(),
        lastDay: DateTime.now().add(const Duration(days: 60)),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
            _selectedTime = null; // Reset time when date changes
          });
        },
        enabledDayPredicate: (day) {
          if (widget.doctor.unavailableWeekdays.contains(day.weekday)) {
            return false;
          }
          return true;
        },
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.5),
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: theme.colorScheme.primary,
            shape: BoxShape.circle,
          ),
        ),
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: AppTheme.subheadingStyle,
        ),
      ),
    );
  }

  Widget _buildTimeSlots(ThemeData theme) {
    List<TimeOfDay> slots = _generateTimeSlots();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Time Slots',
          style: AppTheme.subheadingStyle.copyWith(color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: slots.map((time) {
            final isSelected = _selectedTime == time;
            return ActionChip(
              label: Text(time.format(context)),
              onPressed: () {
                setState(() {
                  _selectedTime = time;
                });
              },
              backgroundColor: isSelected ? theme.colorScheme.primary : theme.chipTheme.backgroundColor,
              labelStyle: TextStyle(
                color: isSelected ? theme.colorScheme.onPrimary : theme.textTheme.bodyMedium?.color,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  List<TimeOfDay> _generateTimeSlots() {
    List<TimeOfDay> slots = [];
    TimeOfDay currentTime = widget.doctor.startTime;
    while (
        currentTime.hour < widget.doctor.endTime.hour ||
        (currentTime.hour == widget.doctor.endTime.hour &&
            currentTime.minute < widget.doctor.endTime.minute)) {
      // Check for lunch break
      bool inLunch = (currentTime.hour >= widget.doctor.lunchStartTime.hour &&
              currentTime.minute >= widget.doctor.lunchStartTime.minute) &&
          (currentTime.hour < widget.doctor.lunchEndTime.hour ||
              (currentTime.hour == widget.doctor.lunchEndTime.hour &&
                  currentTime.minute < widget.doctor.lunchEndTime.minute));

      if (!inLunch) {
        slots.add(currentTime);
      }
      currentTime = TimeOfDay(hour: currentTime.hour + 1, minute: currentTime.minute);
    }
    return slots;
  }
}
