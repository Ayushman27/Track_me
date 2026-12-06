import 'work_log_model.dart';

class EmployeeDashboardModel {
  final AttendanceSummary attendanceSummary;
  final double todayWorkingHours;
  final double yesterdayWorkingHours;
  final double avgWeekHours;
  final double percentageChange;
  final List<WorkLogModel> workLogs;
  final int pendingTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int overdueTasks;
  final List<RecentTask> recentTasks;
  final int notificationCount;
  final String todayReportStatus;
  final DashboardLocationStatus? currentLocationStatus;

  EmployeeDashboardModel({
    required this.attendanceSummary,
    required this.todayWorkingHours,
    required this.yesterdayWorkingHours,
    required this.avgWeekHours,
    required this.percentageChange,
    required this.workLogs,
    required this.pendingTasks,
    required this.inProgressTasks,
    required this.completedTasks,
    required this.overdueTasks,
    required this.recentTasks,
    required this.notificationCount,
    required this.todayReportStatus,
    this.currentLocationStatus,
  });

  factory EmployeeDashboardModel.fromJson(Map<String, dynamic> json) {
    return EmployeeDashboardModel(
      attendanceSummary: AttendanceSummary.fromJson(json['attendanceSummary'] as Map<String, dynamic>? ?? {}),
      todayWorkingHours: (json['todayWorkingHours'] as num? ?? 0).toDouble(),
      yesterdayWorkingHours: (json['yesterdayWorkingHours'] as num? ?? 0).toDouble(),
      avgWeekHours: (json['avgWeekHours'] as num? ?? 0).toDouble(),
      percentageChange: (json['percentageChange'] as num? ?? 0).toDouble(),
      workLogs: (json['workLogs'] as List? ?? [])
          .map((e) => WorkLogModel.fromJson(e is Map<String, dynamic> ? e : Map<String, dynamic>.from(e as Map)))
          .toList(),
      pendingTasks: (json['pendingTasks'] as num? ?? 0).toInt(),
      inProgressTasks: (json['inProgressTasks'] as num? ?? 0).toInt(),
      completedTasks: (json['completedTasks'] as num? ?? 0).toInt(),
      overdueTasks: (json['overdueTasks'] as num? ?? 0).toInt(),
      recentTasks: (json['recentTasks'] as List? ?? [])
          .map((e) => RecentTask.fromJson(e is Map<String, dynamic> ? e : Map<String, dynamic>.from(e as Map)))
          .toList(),
      notificationCount: (json['notificationCount'] as num? ?? 0).toInt(),
      todayReportStatus: (json['todayReportStatus'] ?? 'NOT_SUBMITTED').toString(),
      currentLocationStatus: json['currentLocationStatus'] != null
          ? DashboardLocationStatus.fromJson(json['currentLocationStatus'] as Map<String, dynamic>)
          : null,
    );
  }
}

class RecentTask {
  final String id;
  final String title;
  final bool isCompleted;

  RecentTask({
    required this.id,
    required this.title,
    required this.isCompleted,
  });

  factory RecentTask.fromJson(Map<String, dynamic> json) {
    return RecentTask(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }
}

class AttendanceSummary {
  final int present;
  final int absent;
  final int late;
  final int halfDay;

  AttendanceSummary({
    required this.present,
    required this.absent,
    required this.late,
    required this.halfDay,
  });

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      present: (json['present'] as num? ?? 0).toInt(),
      absent: (json['absent'] as num? ?? 0).toInt(),
      late: (json['late'] as num? ?? 0).toInt(),
      halfDay: (json['halfDay'] as num? ?? 0).toInt(),
    );
  }
}

class DashboardLocationStatus {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final int? batteryPercentage;
  final String? networkStatus;
  final DateTime timestamp;

  DashboardLocationStatus({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.batteryPercentage,
    this.networkStatus,
    required this.timestamp,
  });

  factory DashboardLocationStatus.fromJson(Map<String, dynamic> json) {
    final rawTime = json['timestamp'] ?? json['time'] ?? json['createdAt'];
    return DashboardLocationStatus(
      latitude: (json['latitude'] as num? ?? 0.0).toDouble(),
      longitude: (json['longitude'] as num? ?? 0.0).toDouble(),
      accuracy: json['accuracy'] != null ? (json['accuracy'] as num).toDouble() : null,
      batteryPercentage: (json['batteryPercentage'] as num?)?.toInt(),
      networkStatus: json['networkStatus']?.toString(),
      timestamp: rawTime != null ? (DateTime.tryParse(rawTime.toString()) ?? DateTime.now()) : DateTime.now(),
    );
  }
}
