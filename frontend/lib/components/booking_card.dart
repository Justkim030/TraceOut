import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../constants/app_strings.dart';
import '../models/booking.dart';

class BookingCard extends StatelessWidget {
  final Booking booking;
  final VoidCallback? onCancel;

  const BookingCard({
    super.key,
    required this.booking,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final statusColor = booking.status == 'CONFIRMED'
        ? Colors.green
        : booking.status == 'PENDING'
            ? Colors.orange
            : Colors.red;

    return Card(
      color: Theme.of(context).cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              booking.houseName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Status: ${booking.status}',
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'From: ${dateFormat.format(booking.startDate)}',
              style: const TextStyle(color: Colors.white70),
            ),
            Text(
              'To: ${dateFormat.format(booking.endDate)}',
              style: const TextStyle(color: Colors.white70),
            ),
            if (onCancel != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onCancel,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  child: Text(AppStrings.cancelRequest),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}