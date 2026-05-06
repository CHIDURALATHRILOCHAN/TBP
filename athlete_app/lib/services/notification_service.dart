import 'package:flutter/material.dart';

class NotificationService {
  // Mock for local and push notifications
  static final List<Map<String, String>> _notifications = [
    {'title': 'Result Approved!', 'body': 'Your Sit-up test was certified by the Admin.', 'time': '10m ago'},
    {'title': 'New Test Available', 'body': 'Vertical Jump test is now open for your age group.', 'time': '2h ago'},
  ];

  static List<Map<String, String>> get allNotifications => _notifications;

  static void showNotificationOverlay(BuildContext context, String title, String body) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF39FF14))),
            Text(body, style: const TextStyle(fontSize: 12)),
          ],
        ),
        backgroundColor: const Color(0xFF1E2128),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(label: 'VIEW', textColor: const Color(0xFF39FF14), onPressed: () {}),
      ),
    );
  }
}
