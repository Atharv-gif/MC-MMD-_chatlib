import 'package:flutter/material.dart';
import '../../models/doctor_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import 'date_time_selection_screen.dart';

class AppointmentBookingScreen extends StatefulWidget {
  const AppointmentBookingScreen({super.key});

  @override
  State<AppointmentBookingScreen> createState() => _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  final List<Doctor> _doctors = [
    Doctor(
      name: 'Dr. Amit Sharma',
      rating: 4.5,
      experience: 10,
      location: 'Delhi',
      discount: 10,
      unavailableWeekdays: [DateTime.saturday, DateTime.sunday],
      startTime: const TimeOfDay(hour: 10, minute: 0),
      endTime: const TimeOfDay(hour: 17, minute: 0),
      lunchStartTime: const TimeOfDay(hour: 13, minute: 0),
      lunchEndTime: const TimeOfDay(hour: 14, minute: 0),
    ),
    Doctor(
      name: 'Dr. Mukesh Marwah',
      rating: 4.0,
      experience: 15,
      location: 'Noida',
      discount: 5,
      unavailableWeekdays: [DateTime.sunday, DateTime.wednesday],
      startTime: const TimeOfDay(hour: 11, minute: 0),
      endTime: const TimeOfDay(hour: 18, minute: 0),
      lunchStartTime: const TimeOfDay(hour: 13, minute: 0),
      lunchEndTime: const TimeOfDay(hour: 14, minute: 0),
    ),
    Doctor(
      name: 'Dr. Naman Singh',
      rating: 3.5,
      experience: 5, // Assuming 5 years experience
      location: 'Noida',
      unavailableWeekdays: [], // Available all week
      startTime: const TimeOfDay(hour: 15, minute: 0),
      endTime: const TimeOfDay(hour: 17, minute: 0),
      lunchStartTime: const TimeOfDay(hour: 13, minute: 0),
      lunchEndTime: const TimeOfDay(hour: 14, minute: 0),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book an Appointment'),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: _doctors.length,
          itemBuilder: (context, index) {
            return DoctorCard(doctor: _doctors[index]);
          },
        ),
      ),
    );
  }
}

class DoctorCard extends StatelessWidget {
  final Doctor doctor;

  const DoctorCard({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DateTimeSelectionScreen(doctor: doctor),
          ),
        );
      },
      child: GlassContainer(
        margin: const EdgeInsets.only(bottom: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  child: Icon(Icons.person, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doctor.name, style: AppTheme.subheadingStyle),
                      const SizedBox(height: 4),
                      Text(
                        '${doctor.experience} years experience',
                        style: AppTheme.bodyStyle.copyWith(color: theme.hintColor),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(doctor.rating.toString(), style: AppTheme.bodyStyle),
                          const SizedBox(width: 8),
                          Icon(Icons.location_on, color: theme.hintColor, size: 16),
                          const SizedBox(width: 4),
                          Text(doctor.location, style: AppTheme.bodyStyle),
                        ],
                      ),
                    ],
                  ),
                ),
                if (doctor.discount != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${doctor.discount}% OFF',
                      style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.onPrimary),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
