import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum AttendanceStatus {
  full(AppColors.success, 'Present - All Tasks Done'),
  partial(AppColors.warning, 'Present - Pending Tasks'),
  absent(AppColors.error, 'Absent');

  final Color color;
  final String label;
  const AttendanceStatus(this.color, this.label);
}

class AttendanceDayModel {
  final DateTime date;
  final AttendanceStatus status;
  final String? clockIn;
  final String? clockOut;
  final int completedTasks;
  final int totalTasks;

  AttendanceDayModel({
    required this.date,
    required this.status,
    this.clockIn,
    this.clockOut,
    this.completedTasks = 0,
    this.totalTasks = 0,
  });

  AttendanceDayModel copyWith({
    DateTime? date,
    AttendanceStatus? status,
    String? clockIn,
    String? clockOut,
    int? completedTasks,
    int? totalTasks,
  }) {
    return AttendanceDayModel(
      date: date ?? this.date,
      status: status ?? this.status,
      clockIn: clockIn ?? this.clockIn,
      clockOut: clockOut ?? this.clockOut,
      completedTasks: completedTasks ?? this.completedTasks,
      totalTasks: totalTasks ?? this.totalTasks,
    );
  }

  factory AttendanceDayModel.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['attendanceDate']).toLocal();
    
    String? formatTime(String? timeStr) {
      if (timeStr == null) return null;
      final dt = DateTime.parse(timeStr).toLocal();
      int hour = dt.hour;
      final minute = dt.minute.toString().padLeft(2, '0');
      final ampm = hour >= 12 ? 'PM' : 'AM';
      hour = hour % 12;
      if (hour == 0) hour = 12;
      return '$hour:$minute $ampm';
    }

    final clockIn = formatTime(json['checkInTime']);
    final clockOut = formatTime(json['checkOutTime']);
    final int completedTasks = json['completedTasks'] ?? 0;
    final int totalTasks = json['totalTasks'] ?? 0;

    AttendanceStatus status = AttendanceStatus.absent;
    if (clockIn != null) {
      if (clockOut != null && totalTasks > 0 && completedTasks >= totalTasks) {
        status = AttendanceStatus.full;
      } else if (clockOut != null && totalTasks == 0) {
        status = AttendanceStatus.full; // Clocked in and out, but no tasks assigned -> Green
      } else {
        status = AttendanceStatus.partial; // Clocked in, but tasks pending or not checked out yet -> Yellow
      }
    }

    return AttendanceDayModel(
      date: date,
      status: status,
      clockIn: clockIn,
      clockOut: clockOut,
      completedTasks: completedTasks,
      totalTasks: totalTasks,
    );
  }
}
