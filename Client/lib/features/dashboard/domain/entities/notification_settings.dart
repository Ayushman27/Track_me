class NotificationSettings {
  final bool attendanceNotifications;
  final bool taskNotifications;
  final bool reportNotifications;
  final bool systemNotifications;
  final bool pushNotificationsEnabled;

  NotificationSettings({
    required this.attendanceNotifications,
    required this.taskNotifications,
    required this.reportNotifications,
    required this.systemNotifications,
    required this.pushNotificationsEnabled,
  });

  NotificationSettings copyWith({
    bool? attendanceNotifications,
    bool? taskNotifications,
    bool? reportNotifications,
    bool? systemNotifications,
    bool? pushNotificationsEnabled,
  }) {
    return NotificationSettings(
      attendanceNotifications: attendanceNotifications ?? this.attendanceNotifications,
      taskNotifications: taskNotifications ?? this.taskNotifications,
      reportNotifications: reportNotifications ?? this.reportNotifications,
      systemNotifications: systemNotifications ?? this.systemNotifications,
      pushNotificationsEnabled: pushNotificationsEnabled ?? this.pushNotificationsEnabled,
    );
  }
}
