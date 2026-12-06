import 'package:flutter/material.dart';
import '../../../../shared/enums/user_role.dart';

enum NotificationCategory {
  attendance,
  tasks,
  reports,
  system,
  general;

  String get label {
    switch (this) {
      case NotificationCategory.attendance: return 'Attendance';
      case NotificationCategory.tasks: return 'Tasks';
      case NotificationCategory.reports: return 'Reports';
      case NotificationCategory.system: return 'System';
      case NotificationCategory.general: return 'General';
    }
  }

  IconData get icon {
    switch (this) {
      case NotificationCategory.attendance: return Icons.calendar_today_rounded;
      case NotificationCategory.tasks: return Icons.task_alt_rounded;
      case NotificationCategory.reports: return Icons.assessment_rounded;
      case NotificationCategory.system: return Icons.settings_suggest_rounded;
      case NotificationCategory.general: return Icons.notifications_active_rounded;
    }
  }

  Color get color {
    switch (this) {
      case NotificationCategory.attendance: return Colors.blue;
      case NotificationCategory.tasks: return Colors.orange;
      case NotificationCategory.reports: return Colors.purple;
      case NotificationCategory.system: return Colors.red;
      case NotificationCategory.general: return Colors.teal;
    }
  }
}

class NotificationEntity {
  final String id;
  final String title;
  final String description;
  final DateTime timestamp;
  final NotificationCategory category;
  final bool isRead;
  final UserRole? recipientRole; // If null, all roles receive it

  const NotificationEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.category,
    this.isRead = false,
    this.recipientRole,
  });

  NotificationEntity copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? timestamp,
    NotificationCategory? category,
    bool? isRead,
    UserRole? recipientRole,
  }) {
    return NotificationEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      timestamp: timestamp ?? this.timestamp,
      category: category ?? this.category,
      isRead: isRead ?? this.isRead,
      recipientRole: recipientRole ?? this.recipientRole,
    );
  }
}
