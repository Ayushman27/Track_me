class AdminDashboardModel {
  final int presentEmployees;
  final int absentEmployees;
  final int lateEmployees;
  final int workingEmployees;
  final int availableEmployees;
  final int pendingTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int overdueTasks;
  final int totalTasks;
  final int pendingReports;
  final int totalReports;
  final double todayAttendancePercentage;
  final int totalEmployees;
  final int unreadNotifications;
  final List<RecentActivity> recentActivities;

  AdminDashboardModel({
    required this.presentEmployees,
    required this.absentEmployees,
    required this.lateEmployees,
    required this.workingEmployees,
    required this.availableEmployees,
    required this.pendingTasks,
    required this.inProgressTasks,
    required this.completedTasks,
    required this.overdueTasks,
    required this.totalTasks,
    required this.pendingReports,
    required this.totalReports,
    required this.todayAttendancePercentage,
    required this.totalEmployees,
    required this.unreadNotifications,
    required this.recentActivities,
  });

  factory AdminDashboardModel.fromJson(Map<String, dynamic> json) {
    return AdminDashboardModel(
      presentEmployees: (json['presentEmployees'] as num? ?? 0).toInt(),
      absentEmployees: (json['absentEmployees'] as num? ?? 0).toInt(),
      lateEmployees: (json['lateEmployees'] as num? ?? 0).toInt(),
      workingEmployees: (json['workingEmployees'] as num? ?? 0).toInt(),
      availableEmployees: (json['availableEmployees'] as num? ?? 0).toInt(),
      pendingTasks: (json['pendingTasks'] as num? ?? 0).toInt(),
      inProgressTasks: (json['inProgressTasks'] as num? ?? 0).toInt(),
      completedTasks: (json['completedTasks'] as num? ?? 0).toInt(),
      overdueTasks: (json['overdueTasks'] as num? ?? 0).toInt(),
      totalTasks: (json['totalTasks'] as num? ?? 0).toInt(),
      pendingReports: (json['pendingReports'] as num? ?? 0).toInt(),
      totalReports: (json['totalReports'] as num? ?? 0).toInt(),
      todayAttendancePercentage: (json['todayAttendancePercentage'] as num? ?? 0).toDouble(),
      totalEmployees: (json['totalEmployees'] as num? ?? 0).toInt(),
      unreadNotifications: (json['unreadNotifications'] as num? ?? 0).toInt(),
      recentActivities: (json['recentActivities'] as List? ?? [])
          .map((e) => RecentActivity.fromJson(e is Map<String, dynamic> ? e : Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class RecentActivity {
  final String id;
  final String action;
  final String? details;
  final DateTime timestamp;
  final String userName;

  RecentActivity({
    required this.id,
    required this.action,
    this.details,
    required this.timestamp,
    required this.userName,
  });

  factory RecentActivity.fromJson(Map<String, dynamic> json) {
    final rawUser = json['userName'] ?? json['user'];
    final rawTime = json['timestamp'] ?? json['time'] ?? json['createdAt'];
    return RecentActivity(
      id: (json['id'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      details: json['details']?.toString(),
      timestamp: rawTime != null ? (DateTime.tryParse(rawTime.toString()) ?? DateTime.now()) : DateTime.now(),
      userName: (rawUser ?? 'System').toString(),
    );
  }
}
