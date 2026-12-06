import '../../domain/entities/notification_settings.dart';

class NotificationSettingsModel extends NotificationSettings {
  NotificationSettingsModel({
    required super.attendanceNotifications,
    required super.taskNotifications,
    required super.reportNotifications,
    required super.systemNotifications,
    required super.pushNotificationsEnabled,
  });

  factory NotificationSettingsModel.fromJson(Map<String, dynamic> json) {
    final prefs = json['notificationPreferences'] as Map<String, dynamic>? ?? {};
    return NotificationSettingsModel(
      attendanceNotifications: prefs['attendance'] ?? true,
      taskNotifications: prefs['task'] ?? true,
      reportNotifications: prefs['report'] ?? true,
      systemNotifications: prefs['system'] ?? true,
      pushNotificationsEnabled: prefs['push'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationPreferences': {
        'attendance': attendanceNotifications,
        'task': taskNotifications,
        'report': reportNotifications,
        'system': systemNotifications,
        'push': pushNotificationsEnabled,
      }
    };
  }
}
