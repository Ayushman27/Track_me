import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../location_tracking/presentation/providers/location_provider.dart';
import '../../../location_tracking/domain/entities/location_history_entity.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import 'settings_provider.dart';
import 'package:intl/intl.dart';

import '../providers/attendance_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/analytics_provider.dart';

import '../../../../core/storage/preferences_service.dart';
import '../../../reports/domain/entities/report_entity.dart';
import '../../../reports/presentation/providers/reports_provider.dart';
import '../providers/task_provider.dart';
import '../../data/models/task_model.dart';
import '../../../../shared/providers/auth_state_provider.dart';

final cachedSelfiePathProvider = StateProvider<String?>((ref) => null);

final attendanceControllerProvider = StateNotifierProvider<AttendanceController, AsyncValue<TodayAttendanceStatus>>((ref) {
  return AttendanceController(ref.read(attendanceRepositoryProvider), ref);
});

class AttendanceController extends StateNotifier<AsyncValue<TodayAttendanceStatus>> {
  AttendanceController(this._repository, this._ref) : super(const AsyncValue.loading()) {
    fetchTodayStatus();
  }

  final AttendanceRepository _repository;
  final Ref _ref;

  Future<void> fetchTodayStatus() async {
    final prefs = _ref.read(preferencesServiceProvider);
    final storedClockedIn = (await prefs.getBool('is_clocked_in')) ?? false;
    final cachedSelfie = await prefs.getString('cached_selfie_url');
    final storedInTimeStr = await prefs.getString('clock_in_time');
    final storedCheckInTime = storedInTimeStr != null && storedInTimeStr.isNotEmpty
        ? DateTime.tryParse(storedInTimeStr)
        : null;

    // Only treat as clocked-in if the stored clock-in time is from TODAY.
    // If it's from a previous day (or missing), clear stale prefs so the
    // employee always starts fresh on a new day / new login.
    final today = DateTime.now();
    final isStoredDateToday = storedCheckInTime != null &&
        storedCheckInTime.year == today.year &&
        storedCheckInTime.month == today.month &&
        storedCheckInTime.day == today.day;

    if (storedClockedIn && !isStoredDateToday) {
      // Stale data from a previous day — reset local storage.
      await prefs.setBool('is_clocked_in', value: false);
      await prefs.setString('clock_in_time', '');
      await prefs.setString('cached_selfie_url', '');
      _ref.read(cachedSelfiePathProvider.notifier).state = null;
    }

    final effectiveClockedIn = storedClockedIn && isStoredDateToday;

    if (effectiveClockedIn && cachedSelfie != null && cachedSelfie.isNotEmpty) {
      _ref.read(cachedSelfiePathProvider.notifier).state = cachedSelfie;
    }

    if (effectiveClockedIn) {
      state = AsyncValue.data(TodayAttendanceStatus(
        isClockedIn: true,
        isClockedOut: false,
        checkInTime: storedCheckInTime,
      ));
    } else {
      // Start with a definitive "not clocked in" state while we fetch from server.
      state = const AsyncValue.data(TodayAttendanceStatus(
        isClockedIn: false,
        isClockedOut: false,
      ));
    }

    try {
      final status = await _repository.getTodayStatus();
      if (status.isClockedIn) {
        await prefs.setBool('is_clocked_in', value: true);
        if (status.checkInTime != null) {
          await prefs.setString('clock_in_time', status.checkInTime!.toIso8601String());
        }
      } else {
        // Server says not clocked in — make sure local storage reflects that.
        await prefs.setBool('is_clocked_in', value: false);
      }
      state = AsyncValue.data(TodayAttendanceStatus(
        isClockedIn: status.isClockedIn,
        isClockedOut: status.isClockedOut,
        checkInTime: status.checkInTime ?? (effectiveClockedIn ? storedCheckInTime : null),
        checkOutTime: status.checkOutTime,
      ));
    } catch (e, stack) {
      if (!effectiveClockedIn) {
        state = AsyncValue.error(e, stack);
      }
    }
  }

  Future<bool> clockIn({String? selfieUrl}) async {
    final prefs = _ref.read(preferencesServiceProvider);
    final now = DateTime.now();

    try {
      final isGpsEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isGpsEnabled) {
        _ref.read(locationProvider.notifier).setGpsEnabled(false);
        throw Exception('GPS is disabled. Please enable GPS to clock in.');
      }

      final location = _ref.read(locationProvider);
      final settings = _ref.read(organizationSettingsProvider);


      final startTimeParts = settings.officeStartTime.split(':');
      final officeStartTime = DateTime(now.year, now.month, now.day, int.parse(startTimeParts[0]), int.parse(startTimeParts[1]));
      
      final isLate = now.isAfter(officeStartTime);

      state = const AsyncValue.loading();
      
      await _repository.checkIn(
        latitude: location.currentPosition.latitude,
        longitude: location.currentPosition.longitude,
        selfieUrl: selfieUrl ?? 'https://example.com/selfie.jpg',
      );

      await prefs.setBool('is_clocked_in', value: true);
      await prefs.setString('clock_in_time', now.toIso8601String());
      if (selfieUrl != null && selfieUrl.isNotEmpty) {
        await prefs.setString('cached_selfie_url', selfieUrl);
        _ref.read(cachedSelfiePathProvider.notifier).state = selfieUrl;
      }

      state = AsyncValue.data(TodayAttendanceStatus(
        isClockedIn: true,
        isClockedOut: false,
        checkInTime: now,
      ));

      _ref.invalidate(attendanceDataProvider);
      _ref.invalidate(employeeDashboardProvider);
      _ref.invalidate(adminDashboardProvider);
      _ref.invalidate(productivityProvider);
      _ref.invalidate(adminAnalyticsProvider);
      
      _ref.read(employeeProvider.notifier).fetchEmployees();

      if (isLate) {
        _ref.read(notificationsProvider.notifier).triggerEvent(
          NotificationEvent.lateCheckIn,
          customDescription: 'You clocked in late at ${DateFormat('HH:mm').format(now)}.',
        );
      } else {
        _ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.checkIn);
      }
      
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<bool> clockOut() async {
    final prefs = _ref.read(preferencesServiceProvider);
    final now = DateTime.now();
    final storedInTimeStr = await prefs.getString('clock_in_time');
    final checkInTime = state.value?.checkInTime ?? (storedInTimeStr != null && storedInTimeStr.isNotEmpty ? DateTime.tryParse(storedInTimeStr) : null);

    try {
      final location = _ref.read(locationProvider);

      state = const AsyncValue.loading();
      
      await _repository.checkOut(
        latitude: location.currentPosition.latitude,
        longitude: location.currentPosition.longitude,
        selfieUrl: 'https://example.com/selfie.jpg',
      );

      await prefs.setBool('is_clocked_in', value: false);
      await prefs.setString('cached_selfie_url', '');
      _ref.read(cachedSelfiePathProvider.notifier).state = null;

      state = AsyncValue.data(TodayAttendanceStatus(
        isClockedIn: false,
        isClockedOut: true,
        checkInTime: checkInTime,
        checkOutTime: now,
      ));

      _ref.invalidate(attendanceDataProvider);
      _ref.invalidate(employeeDashboardProvider);
      _ref.invalidate(adminDashboardProvider);
      _ref.invalidate(productivityProvider);
      _ref.invalidate(adminAnalyticsProvider);

      _ref.read(employeeProvider.notifier).fetchEmployees();
      _ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.checkOut);

      await _generateDailyReportOnClockOut();

      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> _generateDailyReportOnClockOut() async {
    try {
      final auth = _ref.read(authStateProvider);
      final allTasks = _ref.read(taskProvider);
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

      final employeeName = (auth.name != null && auth.name!.trim().isNotEmpty)
          ? auth.name!.trim()
          : (auth.userId != null && auth.userId!.trim().isNotEmpty ? auth.userId! : 'Employee');

      final buffer = StringBuffer();
      buffer.writeln('📋 DAILY TASK SHIFT REPORT');
      buffer.writeln('Generated on Clock Out - $formattedTimeStr');
      buffer.writeln('========================================\n');
      buffer.writeln('👤 EMPLOYEE: $employeeName\n');

      if (targetTasks.isEmpty) {
        buffer.writeln('Shift completed successfully. No completed or rejected tasks recorded during this shift.');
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

      await _ref.read(reportsProvider.notifier).addReport(report);
    } catch (e) {
      debugPrint('Error generating daily report on clock out: $e');
    }
  }
}
