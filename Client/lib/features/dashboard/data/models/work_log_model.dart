class WorkLogModel {
  final String id;
  final DateTime timestamp;
  final String title;
  final String description;
  final String type;

  WorkLogModel({
    required this.id,
    required this.timestamp,
    required this.title,
    required this.description,
    required this.type,
  });

  factory WorkLogModel.fromJson(Map<String, dynamic> json) {
    final rawTime = json['timestamp'] ?? json['time'] ?? json['createdAt'];
    return WorkLogModel(
      id: (json['id'] ?? '').toString(),
      timestamp: rawTime != null ? (DateTime.tryParse(rawTime.toString())?.toLocal() ?? DateTime.now()) : DateTime.now(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
    );
  }
}

class DailyWorkMetrics {
  final String todayHours;
  final String yesterdayHours;
  final String avgWeekHours;
  final double percentageChange;

  DailyWorkMetrics({
    required this.todayHours,
    required this.yesterdayHours,
    required this.avgWeekHours,
    required this.percentageChange,
  });
}
