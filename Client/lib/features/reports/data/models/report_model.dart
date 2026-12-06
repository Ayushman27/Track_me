import '../../domain/entities/report_entity.dart';

class ReportModel extends ReportEntity {
  ReportModel({
    required super.id,
    required super.title,
    required super.date,
    required super.workSummary,
    required super.tasksCompleted,
    required super.hoursWorked,
    super.remarks,
    required super.status,
    required super.createdAt,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'],
      title: json['title'] ?? '',
      date: DateTime.parse(json['reportDate'] ?? json['date'] ?? DateTime.now().toIso8601String()).toLocal(),
      workSummary: json['workSummary'] ?? '',
      tasksCompleted: json['description'] ?? '',
      hoursWorked: (json['hoursWorked'] as num?)?.toDouble() ?? 0.0,
      remarks: json['content'], // Mapping content to remarks
      status: _parseStatus(json['status']),
      // Prefer submissionDate for the "Submitted On" display if it exists, convert to local
      createdAt: DateTime.parse(json['submissionDate'] ?? json['createdAt'] ?? DateTime.now().toIso8601String()).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'reportDate': date.toUtc().toIso8601String(),
      'workSummary': workSummary,
      'description': tasksCompleted, 
      'content': remarks ?? '', // Ensure content is never null for backend
      'hoursWorked': hoursWorked,
      'isDraft': status == ReportStatus.draft,
    };
  }

  static ReportStatus _parseStatus(String? status) {
    switch (status?.toUpperCase()) {
      case 'DRAFT':
        return ReportStatus.draft;
      case 'SUBMITTED':
      case 'PENDING':
        return ReportStatus.pending;
      case 'APPROVED':
        return ReportStatus.approved;
      case 'REJECTED':
        return ReportStatus.rejected;
      default:
        return ReportStatus.draft;
    }
  }

  ReportEntity toEntity() {
    return ReportEntity(
      id: id,
      title: title,
      date: date,
      workSummary: workSummary,
      tasksCompleted: tasksCompleted,
      hoursWorked: hoursWorked,
      remarks: remarks,
      status: status,
      createdAt: createdAt,
    );
  }

  factory ReportModel.fromEntity(ReportEntity entity) {
    return ReportModel(
      id: entity.id,
      title: entity.title,
      date: entity.date,
      workSummary: entity.workSummary,
      tasksCompleted: entity.tasksCompleted,
      hoursWorked: entity.hoursWorked,
      remarks: entity.remarks,
      status: entity.status,
      createdAt: entity.createdAt,
    );
  }
}
