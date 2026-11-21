import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/notification.dart';

class NotificationCard extends StatelessWidget {
  final UserNotification notification;
  final VoidCallback? onTap; // Optional tap handler

  const NotificationCard({
    super.key,
    required this.notification,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');

    return Card(
      color: notification.isRead ? Theme.of(context).cardColor.withValues(alpha: 0.7) : Theme.of(context).cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap, // Handle tap if provided
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.title,
                style: TextStyle(
                  color: notification.isRead ? Colors.white54 : Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                notification.message,
                style: TextStyle(color: notification.isRead ? Colors.white38 : Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                dateFormat.format(notification.createdAt),
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}