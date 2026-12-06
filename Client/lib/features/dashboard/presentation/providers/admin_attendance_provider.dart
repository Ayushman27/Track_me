import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/attendance_day_model.dart';
import '../../data/repositories/attendance_repository.dart';

class AdminAttendanceRecord {
  final String employeeId;
  final String firstName;
  final String lastName;
  final String? phoneNumber;
  final AttendanceDayModel attendanceModel;

  AdminAttendanceRecord({
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    this.phoneNumber,
    required this.attendanceModel,
  });

  String get fullName => '$firstName $lastName';
}

// Key is the date (normalized to midnight), value is a list of records for that day
class AdminAttendanceHistoryNotifier extends AsyncNotifier<Map<DateTime, List<AdminAttendanceRecord>>> {
  @override
  Future<Map<DateTime, List<AdminAttendanceRecord>>> build() async {
    return _fetchAdminHistory();
  }

  Future<Map<DateTime, List<AdminAttendanceRecord>>> _fetchAdminHistory() async {
    final repo = ref.read(attendanceRepositoryProvider);
    final historyData = await repo.getAdminHistory();

    final Map<DateTime, List<AdminAttendanceRecord>> result = {};

    for (final item in historyData) {
      final employeeData = item['employee'] ?? {};
      final employeeId = employeeData['id'] ?? '';
      final firstName = employeeData['firstName'] ?? 'Unknown';
      final lastName = employeeData['lastName'] ?? '';
      final phoneNumber = employeeData['phoneNumber'];

      final baseModel = AttendanceDayModel.fromJson(item);
      final dateOnly = DateTime(baseModel.date.year, baseModel.date.month, baseModel.date.day);

      final record = AdminAttendanceRecord(
        employeeId: employeeId,
        firstName: firstName,
        lastName: lastName,
        phoneNumber: phoneNumber,
        attendanceModel: baseModel,
      );

      if (!result.containsKey(dateOnly)) {
        result[dateOnly] = [];
      }
      
      // Prevent duplicates if a user clocks in multiple times on the same day (similar to employee provider logic)
      final existingIndex = result[dateOnly]!.indexWhere((r) => r.employeeId == employeeId);
      if (existingIndex >= 0) {
        final existingRecord = result[dateOnly]![existingIndex].attendanceModel;
        final mergedClockIn = baseModel.clockIn ?? existingRecord.clockIn;
        final mergedClockOut = existingRecord.clockOut ?? baseModel.clockOut;
        final mergedCompletedTasks = existingRecord.completedTasks > baseModel.completedTasks 
            ? existingRecord.completedTasks 
            : baseModel.completedTasks;
        final mergedTotalTasks = existingRecord.totalTasks > baseModel.totalTasks 
            ? existingRecord.totalTasks 
            : baseModel.totalTasks;

        AttendanceStatus mergedStatus = AttendanceStatus.absent;
        if (mergedClockIn != null) {
          if (mergedClockOut != null && (mergedTotalTasks == 0 || mergedCompletedTasks >= mergedTotalTasks)) {
            mergedStatus = AttendanceStatus.full;
          } else {
            mergedStatus = AttendanceStatus.partial;
          }
        }

        result[dateOnly]![existingIndex] = AdminAttendanceRecord(
          employeeId: employeeId,
          firstName: firstName,
          lastName: lastName,
          phoneNumber: phoneNumber,
          attendanceModel: existingRecord.copyWith(
            clockIn: mergedClockIn,
            clockOut: mergedClockOut,
            completedTasks: mergedCompletedTasks,
            totalTasks: mergedTotalTasks,
            status: mergedStatus,
          ),
        );
      } else {
        result[dateOnly]!.add(record);
      }
    }

    return result;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchAdminHistory());
  }
}

final adminAttendanceHistoryProvider = AsyncNotifierProvider<AdminAttendanceHistoryNotifier, Map<DateTime, List<AdminAttendanceRecord>>>(() {
  return AdminAttendanceHistoryNotifier();
});
