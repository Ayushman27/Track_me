import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum ReportStatus {
  draft(AppColors.warning, Icons.edit_document, 'Draft'),
  submitted(AppColors.success, Icons.check_circle_rounded, 'Submitted'),
  pending(AppColors.primary, Icons.timer_rounded, 'Pending'),
  approved(AppColors.success, Icons.check_circle_rounded, 'Approved'),
  rejected(AppColors.error, Icons.cancel_rounded, 'Rejected');

  final Color color;
  final IconData icon;
  final String label;
  const ReportStatus(this.color, this.icon, this.label);
}

class ReportEntity {
  final String id;
  final String title;
  final DateTime date;
  final String workSummary;
  final String tasksCompleted;
  final double hoursWorked;
  final String? remarks;
  final String? employeeName;
  final ReportStatus status;
  final DateTime createdAt;

  ReportEntity({
    required this.id,
    required this.title,
    required this.date,
    required this.workSummary,
    required this.tasksCompleted,
    required this.hoursWorked,
    this.remarks,
    this.employeeName,
    required this.status,
    required this.createdAt,
  });

  ReportEntity copyWith({
    String? title,
    DateTime? date,
    String? workSummary,
    String? tasksCompleted,
    double? hoursWorked,
    String? remarks,
    String? employeeName,
    ReportStatus? status,
  }) {
    return ReportEntity(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      workSummary: workSummary ?? this.workSummary,
      tasksCompleted: tasksCompleted ?? this.tasksCompleted,
      hoursWorked: hoursWorked ?? this.hoursWorked,
      remarks: remarks ?? this.remarks,
      employeeName: employeeName ?? this.employeeName,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
      'workSummary': workSummary,
      'tasksCompleted': tasksCompleted,
      'hoursWorked': hoursWorked,
      'remarks': remarks,
      'employeeName': employeeName,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ReportEntity.fromMap(Map<String, dynamic> map) {
    return ReportEntity(
      id: map['id'],
      title: map['title'],
      date: DateTime.parse(map['date']),
      workSummary: map['workSummary'],
      tasksCompleted: map['tasksCompleted'],
      hoursWorked: (map['hoursWorked'] as num).toDouble(),
      remarks: map['remarks'],
      employeeName: map['employeeName'],
      status: ReportStatus.values.byName(map['status']),
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
