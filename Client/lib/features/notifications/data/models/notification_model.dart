import '../../domain/entities/notification_entity.dart';

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final bool isRead;
  final String type;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.type,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      isRead: json['isRead'] as bool,
      type: json['type'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  NotificationEntity toEntity() {
    return NotificationEntity(
      id: id,
      title: title,
      description: body,
      timestamp: createdAt,
      category: _mapTypeToCategory(type),
      isRead: isRead,
    );
  }

  static NotificationCategory _mapTypeToCategory(String type) {
    switch (type.toUpperCase()) {
      case 'ATTENDANCE':
        return NotificationCategory.attendance;
      case 'TASK':
        return NotificationCategory.tasks;
      case 'REPORT':
        return NotificationCategory.reports;
      case 'SYSTEM':
        return NotificationCategory.system;
      case 'EMPLOYEE':
      case 'ADMIN':
      default:
        return NotificationCategory.general;
    }
  }
}
