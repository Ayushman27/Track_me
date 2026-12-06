import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/work_log_model.dart';
import 'dashboard_provider.dart';
import 'attendance_controller.dart';
import 'package:intl/intl.dart';

final workLogProvider = Provider<List<WorkLogModel>>((ref) {
  final dashboardAsync = ref.watch(employeeDashboardProvider);
  final attendanceAsync = ref.watch(attendanceControllerProvider);

  final baseLogs = dashboardAsync.when(
    data: (dashboard) => dashboard.workLogs,
    loading: () => <WorkLogModel>[],
    error: (_, __) => <WorkLogModel>[],
  );

  if (baseLogs.isNotEmpty) return baseLogs;

  final logs = <WorkLogModel>[];
  attendanceAsync.whenData((status) {
    if (status.checkInTime != null) {
      final inTimeStr = DateFormat('hh:mm a').format(status.checkInTime!);
      logs.add(WorkLogModel(
        id: 'local-clock-in',
        timestamp: status.checkInTime!,
        title: 'Clock In',
        description: 'Clocked in at $inTimeStr',
        type: 'CLOCK_IN',
      ));
    }
    if (status.checkOutTime != null) {
      final outTimeStr = DateFormat('hh:mm a').format(status.checkOutTime!);
      logs.add(WorkLogModel(
        id: 'local-clock-out',
        timestamp: status.checkOutTime!,
        title: 'Clock Out',
        description: 'Clocked out at $outTimeStr',
        type: 'CLOCK_OUT',
      ));
    }
  });

  return logs;
});

final workMetricsProvider = Provider<DailyWorkMetrics>((ref) {
  final dashboardAsync = ref.watch(employeeDashboardProvider);
  final attendanceAsync = ref.watch(attendanceControllerProvider);

  double todayHoursVal = 0.0;
  double yesterdayHoursVal = 0.0;
  double avgWeekHoursVal = 0.0;
  double pctChangeVal = 0.0;

  dashboardAsync.whenData((dashboard) {
    todayHoursVal = dashboard.todayWorkingHours;
    yesterdayHoursVal = dashboard.yesterdayWorkingHours;
    avgWeekHoursVal = dashboard.avgWeekHours;
    pctChangeVal = dashboard.percentageChange;
  });

  attendanceAsync.whenData((status) {
    if (status.checkInTime != null) {
      final endTime = status.checkOutTime ?? DateTime.now();
      final diffMins = endTime.difference(status.checkInTime!).inMinutes;
      final activeHours = (diffMins / 60.0);
      if (activeHours > todayHoursVal) {
        todayHoursVal = activeHours;
      }
    }
  });

  return DailyWorkMetrics(
    todayHours: _formatHours(todayHoursVal),
    yesterdayHours: _formatHours(yesterdayHoursVal),
    avgWeekHours: _formatHours(avgWeekHoursVal),
    percentageChange: pctChangeVal,
  );
});

String _formatHours(double hours) {
  if (hours < 0) hours = 0;
  int h = hours.floor();
  int m = ((hours - h) * 60).round();
  return '${h}h ${m.toString().padLeft(2, '0')}m';
}
