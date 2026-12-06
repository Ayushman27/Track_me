import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum TaskStatus {
  pending(AppColors.warning, Icons.pending_rounded, 'Pending'),
  inProgress(AppColors.info, Icons.sync_rounded, 'In Progress'),
  completed(AppColors.success, Icons.check_circle_rounded, 'Completed'),
  rejected(AppColors.error, Icons.cancel_rounded, 'Rejected'),
  approved(AppColors.success, Icons.thumb_up_rounded, 'Approved'),
  overdue(AppColors.error, Icons.timer_off_rounded, 'Overdue');

  final Color color;
  final IconData icon;
  final String label;
  const TaskStatus(this.color, this.icon, this.label);
}

enum TaskPriority {
  low(AppColors.success, 'Low'),
  medium(AppColors.warning, 'Medium'),
  high(AppColors.error, 'High');

  final Color color;
  final String label;
  const TaskPriority(this.color, this.label);
}

enum TaskType {
  assigned('Assigned Task', Icons.assignment_ind_rounded),
  personal('Personal Task', Icons.person_rounded);

  final String label;
  final IconData icon;
  const TaskType(this.label, this.icon);
}

class TaskModel {
  final String id;
  final String title;
  final String description;
  final DateTime assignedDate;
  final DateTime dueDate;
  final DateTime? completedDate;
  final DateTime lastUpdated;
  final TaskStatus status;
  final TaskPriority priority;
  final TaskType type;
  final String category;
  final String assignedBy;
  final String assignedTo;
  final String? assignedToName;
  final String? remarks;
  final bool isCarryForward;
  final double progress;
  final String? locationName;
  final String? locationLink;
  final double? locationLatitude;
  final double? locationLongitude;
  final List<String> attachments;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.assignedDate,
    required this.dueDate,
    this.completedDate,
    required this.lastUpdated,
    required this.status,
    required this.priority,
    required this.type,
    required this.category,
    required this.assignedBy,
    required this.assignedTo,
    this.assignedToName,
    this.remarks,
    this.isCarryForward = false,
    this.progress = 0.0,
    this.locationName,
    this.locationLink,
    this.locationLatitude,
    this.locationLongitude,
    this.attachments = const [],
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    TaskStatus mapStatus(String? s) {
      switch (s) {
        case 'IN_PROGRESS':
          return TaskStatus.inProgress;
        case 'COMPLETED':
          return TaskStatus.completed;
        case 'APPROVED':
          return TaskStatus.approved;
        case 'REJECTED':
          return TaskStatus.rejected;
        case 'PENDING':
        default:
          return TaskStatus.pending;
      }
    }

    TaskPriority mapPriority(String? p) {
      switch (p) {
        case 'HIGH':
        case 'CRITICAL':
          return TaskPriority.high;
        case 'LOW':
          return TaskPriority.low;
        case 'MEDIUM':
        default:
          return TaskPriority.medium;
      }
    }

    final assignedToObj = json['assignedTo'] as Map<String, dynamic>?;
    final createdByObj = json['createdBy'] as Map<String, dynamic>?;

    String formatName(Map<String, dynamic>? obj) {
      if (obj == null) return 'Unknown';
      return '${obj['firstName']} ${obj['lastName']}'.trim();
    }

    return TaskModel(
      id: json['id'] ?? '',
      title: json['title'] ?? 'Untitled',
      description: json['description'] ?? '',
      assignedDate: json['createdAt'] != null
          ? DateTime.parse(json['createdAt']).toLocal()
          : DateTime.now(),
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate']).toLocal()
          : DateTime.now().add(const Duration(days: 1)),
      lastUpdated: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt']).toLocal()
          : DateTime.now(),
      status: mapStatus(json['status']),
      priority: mapPriority(json['priority']),
      type: json['assignedToId'] == json['createdById']
          ? TaskType.personal
          : TaskType.assigned,
      category: 'General', // Backend doesn't have a category field yet
      assignedBy: formatName(createdByObj),
      assignedTo: json['assignedToId'] ?? 'Unknown',
      assignedToName: formatName(assignedToObj),
      progress: json['status'] == 'COMPLETED' || json['status'] == 'APPROVED'
          ? 1.0
          : (json['status'] == 'IN_PROGRESS' ? 0.5 : 0.0),
      locationName: json['locationName'],
      locationLink: json['locationLink'],
      locationLatitude: json['locationLatitude'] != null ? (json['locationLatitude'] as num).toDouble() : null,
      locationLongitude: json['locationLongitude'] != null ? (json['locationLongitude'] as num).toDouble() : null,
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((e) {
                if (e is String) return e;
                if (e is Map) return (e['fileUrl'] ?? e['url'] ?? '').toString();
                return e.toString();
              })
              .where((s) => s.isNotEmpty)
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    String unmapPriority(TaskPriority p) {
      switch (p) {
        case TaskPriority.high:
          return 'HIGH';
        case TaskPriority.low:
          return 'LOW';
        case TaskPriority.medium:
          return 'MEDIUM';
      }
    }

    String unmapStatus(TaskStatus s) {
      switch (s) {
        case TaskStatus.completed:
          return 'COMPLETED';
        case TaskStatus.approved:
          return 'APPROVED';
        case TaskStatus.rejected:
          return 'REJECTED';
        case TaskStatus.inProgress:
          return 'IN_PROGRESS';
        case TaskStatus.overdue:
        case TaskStatus.pending:
          return 'PENDING';
      }
    }

    return {
      'title': title,
      'description': description,
      'priority': unmapPriority(priority),
      'status': unmapStatus(status),
      'assignedToId': assignedTo,
      'dueDate': dueDate.toUtc().toIso8601String(),
      if (locationName != null) 'locationName': locationName,
      if (locationLink != null) 'locationLink': locationLink,
      if (locationLatitude != null) 'locationLatitude': locationLatitude,
      if (locationLongitude != null) 'locationLongitude': locationLongitude,
      if (attachments.isNotEmpty)
        'attachments': attachments.map((url) => {'fileUrl': url}).toList(),
    };
  }

  bool get isOverdue =>
      status != TaskStatus.completed &&
      status != TaskStatus.approved &&
      status != TaskStatus.rejected &&
      DateTime.now().isAfter(dueDate);

  TaskStatus get effectiveStatus {
    if (status == TaskStatus.completed) return TaskStatus.completed;
    if (status == TaskStatus.approved) return TaskStatus.approved;
    if (status == TaskStatus.rejected) return TaskStatus.rejected;
    if (isOverdue) return TaskStatus.overdue;
    return status;
  }

  TaskModel copyWith({
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    TaskType? type,
    DateTime? dueDate,
    DateTime? completedDate,
    DateTime? lastUpdated,
    String? category,
    String? remarks,
    bool? isCarryForward,
    double? progress,
    String? locationName,
    String? locationLink,
    double? locationLatitude,
    double? locationLongitude,
    List<String>? attachments,
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedDate: assignedDate,
      dueDate: dueDate ?? this.dueDate,
      completedDate: completedDate ?? this.completedDate,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      type: type ?? this.type,
      category: category ?? this.category,
      assignedBy: assignedBy,
      assignedTo: assignedTo,
      assignedToName: assignedToName,
      remarks: remarks ?? this.remarks,
      isCarryForward: isCarryForward ?? this.isCarryForward,
      progress: progress ?? this.progress,
      locationName: locationName ?? this.locationName,
      locationLink: locationLink ?? this.locationLink,
      locationLatitude: locationLatitude ?? this.locationLatitude,
      locationLongitude: locationLongitude ?? this.locationLongitude,
      attachments: attachments ?? this.attachments,
    );
  }
}
