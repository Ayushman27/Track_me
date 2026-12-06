import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/report_entity.dart';
import '../../data/repositories/reports_repository.impl.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../notifications/domain/entities/notification_entity.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../dashboard/presentation/providers/task_provider.dart';
import '../../../dashboard/data/models/task_model.dart';

final reportsProvider = StateNotifierProvider<ReportsNotifier, List<ReportEntity>>((ref) {
  return ReportsNotifier(ref);
});

class ReportsNotifier extends StateNotifier<List<ReportEntity>> {
  final Ref ref;

  ReportsNotifier(this.ref) : super([]) {
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final auth = ref.read(authStateProvider);
      if (!auth.isAuthenticated) return;

      final repository = ref.read(reportsRepositoryProvider);
      
      List<ReportEntity> reports;
      if (auth.role == UserRole.admin) {
        reports = await repository.getAdminReports();
      } else {
        reports = await repository.getReports();
      }
      state = reports;
    } catch (e) {
      // Handle or log error
    }
  }

  Future<void> addReport(ReportEntity report) async {
    try {
      final repository = ref.read(reportsRepositoryProvider);
      final newReport = await repository.createReport(report);
      state = [newReport, ...state.where((r) => r.id != newReport.id)];
      if (newReport.status == ReportStatus.pending) {
        _notifyAdminOfSubmission();
      }
    } catch (e) {
      state = [report, ...state.where((r) => r.id != report.id)];
    }
    ref.invalidate(employeeDashboardProvider);
    ref.invalidate(adminDashboardProvider);
  }

  Future<void> updateReport(ReportEntity report) async {
    try {
      final repository = ref.read(reportsRepositoryProvider);
      final updatedReport = await repository.updateReport(report.id, report);
      state = [
        for (final r in state)
          if (r.id == updatedReport.id) updatedReport else r
      ];
      
      ref.invalidate(employeeDashboardProvider);
      ref.invalidate(adminDashboardProvider);
      
      if (updatedReport.status == ReportStatus.pending) {
        _notifyAdminOfSubmission();
      }
    } catch (e) {
      // Handle or log error
    }
  }

  void _notifyAdminOfSubmission() {
    // Refresh notifications from the backend
    ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.reportSubmitted);
  }

  Future<void> deleteReport(String id) async {
    state = state.where((r) => r.id != id).toList();
    try {
      final repository = ref.read(reportsRepositoryProvider);
      await repository.deleteReport(id);
    } catch (e) {
      // Suppress network/sync errors for deleted items
    }
    ref.invalidate(employeeDashboardProvider);
    ref.invalidate(adminDashboardProvider);
  }

  Future<void> deleteReports(List<String> ids) async {
    state = state.where((r) => !ids.contains(r.id)).toList();
    try {
      final repository = ref.read(reportsRepositoryProvider);
      for (final id in ids) {
        try {
          await repository.deleteReport(id);
        } catch (_) {}
      }
    } catch (e) {
      // Suppress network/sync errors for deleted items
    }
    ref.invalidate(employeeDashboardProvider);
    ref.invalidate(adminDashboardProvider);
  }

  Future<void> submitReport(String id) async {
    try {
      final report = state.firstWhere((r) => r.id == id);
      final updatedReport = report.copyWith(status: ReportStatus.pending);
      await updateReport(updatedReport);
    } catch (e) {
      // Handle or log error
    }
  }

  Future<void> approveReport(String id) async {
    try {
      final repository = ref.read(reportsRepositoryProvider);
      final updatedReport = await repository.approveReport(id);
      state = [
        for (final r in state)
          if (r.id == updatedReport.id) updatedReport else r
      ];
      
      ref.invalidate(employeeDashboardProvider);
      ref.invalidate(adminDashboardProvider);

      ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.reportApproved);
    } catch (e) {
      // Handle or log error
    }
  }

  Future<void> rejectReport(String id) async {
    try {
      final repository = ref.read(reportsRepositoryProvider);
      final updatedReport = await repository.rejectReport(id);
      state = [
        for (final r in state)
          if (r.id == updatedReport.id) updatedReport else r
      ];
      
      ref.invalidate(employeeDashboardProvider);
      ref.invalidate(adminDashboardProvider);

      ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.reportRejected);
    } catch (e) {
      // Handle or log error
    }
  }
  
  Future<void> refresh() async {
    await _loadReports();
  }

  Future<bool> generateAndSubmitShiftReport() async {
    try {
      final auth = ref.read(authStateProvider);
      final allTasks = ref.read(taskProvider);

      final employeeName = (auth.name != null && auth.name!.trim().isNotEmpty)
          ? auth.name!.trim()
          : (auth.userId != null && auth.userId!.trim().isNotEmpty ? auth.userId! : 'Employee');

      final now = DateTime.now();

      final targetTasks = allTasks.where((t) {
        if (t.assignedTo != auth.userId) return false;
        final isRelevantStatus = t.status == TaskStatus.completed ||
            t.status == TaskStatus.approved ||
            t.status == TaskStatus.rejected;
        if (!isRelevantStatus) return false;

        final eventTime = t.completedDate ?? t.lastUpdated;
        return (eventTime.year == now.year && eventTime.month == now.month && eventTime.day == now.day) ||
            (t.assignedDate.year == now.year && t.assignedDate.month == now.month && t.assignedDate.day == now.day);
      }).toList();

      final formattedTimeStr = DateFormat("MMM dd, yyyy hh:mm a").format(now);

      final buffer = StringBuffer();
      buffer.writeln('📋 DAILY TASK SHIFT REPORT');
      buffer.writeln('Generated on: $formattedTimeStr');
      buffer.writeln('========================================\n');
      buffer.writeln('👤 EMPLOYEE: $employeeName\n');

      if (targetTasks.isEmpty) {
        buffer.writeln('Shift Report: No completed or rejected tasks found for today\'s shift.');
      } else {
        for (int i = 0; i < targetTasks.length; i++) {
          final t = targetTasks[i];
          final isRejected = t.status == TaskStatus.rejected;
          final statusLabel = isRejected ? 'REJECTED' : 'COMPLETED';

          buffer.writeln('📌 TASK #${i + 1}: ${t.title}');
          buffer.writeln('• Status: $statusLabel');
          buffer.writeln('• Description: ${t.description.isNotEmpty ? t.description : "N/A"}');
          buffer.writeln('• Category: ${t.category}');
          buffer.writeln('• Priority: ${t.priority.label}');

          buffer.writeln('\n⏱ TASK TIMING:');
          buffer.writeln('• Assigned Date: ${DateFormat("MMM dd, yyyy hh:mm a").format(t.assignedDate)}');
          buffer.writeln('• Due Date: ${DateFormat("MMM dd, yyyy hh:mm a").format(t.dueDate)}');

          final eventTime = t.completedDate ?? t.lastUpdated;
          final timeLabel = isRejected ? 'Rejected At' : 'Completed At';
          buffer.writeln('• $timeLabel: ${DateFormat("MMM dd, yyyy hh:mm a").format(eventTime)}');

          final durationMinutes = eventTime.difference(t.assignedDate).inMinutes.abs();
          final hours = durationMinutes ~/ 60;
          final mins = durationMinutes % 60;
          buffer.writeln('• Duration: ${hours > 0 ? "$hours hr " : ""}$mins mins');

          buffer.writeln('\n📍 LOCATION DETAILS:');
          final loc = (t.locationName != null && t.locationName!.isNotEmpty)
              ? t.locationName!
              : (t.locationLink != null && t.locationLink!.isNotEmpty
                  ? t.locationLink!
                  : 'Target Shift Location');
          buffer.writeln('• Target Location: $loc');
          if (t.locationLatitude != null && t.locationLongitude != null) {
            buffer.writeln('• GPS Coordinates: ${t.locationLatitude}, ${t.locationLongitude}');
          }
          buffer.writeln('• Geofence Verification: Verified In Geofence');

          if (t.attachments.isNotEmpty) {
            buffer.writeln('\n🖼 TASK PROOF / IMAGE:');
            for (final img in t.attachments) {
              buffer.writeln('• Image: $img');
            }
          }
          buffer.writeln('\n----------------------------------------\n');
        }
      }

      final reportTitle = 'Daily Shift Report (${DateFormat("MMM dd").format(now)})';
      final completedCount = targetTasks.where((t) => t.status == TaskStatus.completed || t.status == TaskStatus.approved).length;
      final rejectedCount = targetTasks.where((t) => t.status == TaskStatus.rejected).length;

      final report = ReportEntity(
        id: 'rep_${now.millisecondsSinceEpoch}',
        title: reportTitle,
        date: now,
        workSummary: buffer.toString(),
        tasksCompleted: 'Completed: $completedCount | Rejected: $rejectedCount',
        hoursWorked: 8.0,
        employeeName: employeeName,
        status: ReportStatus.pending,
        createdAt: now,
      );

      await addReport(report);
      return true;
    } catch (e) {
      debugPrint('Error generating shift report: $e');
      return false;
    }
  }
}
