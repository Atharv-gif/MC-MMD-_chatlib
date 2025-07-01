import 'package:flutter/material.dart';
import '../../models/doctor_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';

class PaymentScreen extends StatefulWidget {
  final Doctor doctor;
  final DateTime selectedDate;
  final TimeOfDay selectedTime;

  const PaymentScreen({
    super.key,
    required this.doctor,
    required this.selectedDate,
    required this.selectedTime,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

enum PaymentMethod { upi, card, cash }

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _selectedMethod = PaymentMethod.upi;
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Payment'),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBookingSummary(theme),
              const SizedBox(height: 24),
              _buildPaymentMethodSelector(theme),
              const SizedBox(height: 24),
              Form(
                key: _formKey,
                child: _buildPaymentForm(theme),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: _processPayment,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Pay Now'),
        ),
      ),
    );
  }

  Widget _buildBookingSummary(ThemeData theme) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Booking for ${widget.doctor.name}', style: AppTheme.subheadingStyle),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 16, color: theme.hintColor),
              const SizedBox(width: 8),
              Text(widget.selectedDate.toLocal().toString().split(' ')[0]),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.access_time, size: 16, color: theme.hintColor),
              const SizedBox(width: 8),
              Text(widget.selectedTime.format(context)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodSelector(ThemeData theme) {
    return SegmentedButton<PaymentMethod>(
      segments: const [
        ButtonSegment(value: PaymentMethod.upi, label: Text('UPI'), icon: Icon(Icons.payment)),
        ButtonSegment(value: PaymentMethod.card, label: Text('Card'), icon: Icon(Icons.credit_card)),
        ButtonSegment(value: PaymentMethod.cash, label: Text('Cash'), icon: Icon(Icons.money)),
      ],
      selected: {_selectedMethod},
      onSelectionChanged: (Set<PaymentMethod> newSelection) {
        setState(() {
          _selectedMethod = newSelection.first;
        });
      },
    );
  }

  Widget _buildPaymentForm(ThemeData theme) {
    switch (_selectedMethod) {
      case PaymentMethod.upi:
        return TextFormField(
          decoration: const InputDecoration(labelText: 'UPI ID'),
          validator: (value) => (value?.isEmpty ?? true) ? 'Please enter your UPI ID' : null,
        );
      case PaymentMethod.card:
        return Column(
          children: [
            TextFormField(
              decoration: const InputDecoration(labelText: 'Card Number'),
              keyboardType: TextInputType.number,
              validator: (value) => (value?.isEmpty ?? true) ? 'Please enter card number' : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(labelText: 'Expiry Date (MM/YY)'),
                    keyboardType: TextInputType.datetime,
                    validator: (value) => (value?.isEmpty ?? true) ? 'Enter expiry' : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(labelText: 'CVV'),
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    validator: (value) => (value?.isEmpty ?? true) ? 'Enter CVV' : null,
                  ),
                ),
              ],
            ),
          ],
        );
      case PaymentMethod.cash:
        return const Text('You have selected to pay with cash at the time of your appointment.');
    }
  }

  void _processPayment() {
    if (_selectedMethod != PaymentMethod.cash && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    _showPaymentSuccessDialog();
  }

  void _showPaymentSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment Successful'),
        content: const Text('Your appointment is confirmed. You will receive an email with all the necessary information.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
