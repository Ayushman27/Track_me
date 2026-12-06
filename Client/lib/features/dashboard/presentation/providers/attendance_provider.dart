import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/attendance_day_model.dart';
import '../../data/repositories/attendance_repository.dart';

class AttendanceDataNotifier extends AsyncNotifier<Map<DateTime, AttendanceDayModel>> {
  @override
  Future<Map<DateTime, AttendanceDayModel>> build() async {
    return _fetchHistory();
  }

  Future<Map<DateTime, AttendanceDayModel>> _fetchHistory() async {
    final repo = ref.read(attendanceRepositoryProvider);
    final historyData = await repo.getHistory();
    
    final Map<DateTime, AttendanceDayModel> result = {};
    for (final item in historyData) {
      final model = AttendanceDayModel.fromJson(item);
      final dateOnly = DateTime(model.date.year, model.date.month, model.date.day);
      
      if (result.containsKey(dateOnly)) {
        // historyData is sorted by attendanceDate desc, createdAt desc.
        // So the first record we saw was the LATEST session.
        // The current 'model' is an EARLIER session for the same day.
        final existing = result[dateOnly]!;
        
        final mergedClockIn = model.clockIn ?? existing.clockIn;
        final mergedClockOut = existing.clockOut ?? model.clockOut;
        final mergedCompletedTasks = existing.completedTasks > model.completedTasks 
            ? existing.completedTasks 
            : model.completedTasks;
        final mergedTotalTasks = existing.totalTasks > model.totalTasks 
            ? existing.totalTasks 
            : model.totalTasks;

        // Re-calculate status based on merged data
        AttendanceStatus mergedStatus = AttendanceStatus.absent;
        if (mergedClockIn != null) {
          if (mergedClockOut != null && (mergedTotalTasks == 0 || mergedCompletedTasks >= mergedTotalTasks)) {
            mergedStatus = AttendanceStatus.full;
          } else {
            mergedStatus = AttendanceStatus.partial;
          }
        }

        result[dateOnly] = existing.copyWith(
          clockIn: mergedClockIn,
          clockOut: mergedClockOut,
          completedTasks: mergedCompletedTasks,
          totalTasks: mergedTotalTasks,
          status: mergedStatus,
        );
      } else {
        result[dateOnly] = model;
      }
    }
    return result;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchHistory());
  }
}

final attendanceDataProvider = AsyncNotifierProvider<AttendanceDataNotifier, Map<DateTime, AttendanceDayModel>>(() {
  return AttendanceDataNotifier();
});

final attendanceStreakProvider = Provider<int>((ref) {
  final attendanceDataAsync = ref.watch(attendanceDataProvider);
  return attendanceDataAsync.when(
    data: (data) {
      if (data.isEmpty) return 0;
      
      final sortedDates = data.keys.toList()..sort((a, b) => b.compareTo(a));
      int streak = 0;
      final now = DateTime.now();
      DateTime checkDate = DateTime(now.year, now.month, now.day);
      
      // If no record for today or absent, streak might still be active from yesterday
      if (!data.containsKey(checkDate) || data[checkDate]!.status == AttendanceStatus.absent) {
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
      
      while (data.containsKey(checkDate) && data[checkDate]!.status != AttendanceStatus.absent) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
      return streak;
    },
    loading: () => 0,
    error: (_, __) => 0,
  );
});
