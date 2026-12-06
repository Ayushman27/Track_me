import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../datasources/attendance_remote_datasource.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepositoryImpl(ref.read(attendanceRemoteDatasourceProvider));
});

class TodayAttendanceStatus {
  final bool isClockedIn;
  final bool isClockedOut;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;

  const TodayAttendanceStatus({
    required this.isClockedIn,
    required this.isClockedOut,
    this.checkInTime,
    this.checkOutTime,
  });

  factory TodayAttendanceStatus.fromJson(Map<String, dynamic> json) {
    final record = json['record'] as Map<String, dynamic>?;
    return TodayAttendanceStatus(
      isClockedIn: json['clockedIn'] as bool? ?? false,
      isClockedOut: json['clockedOut'] as bool? ?? false,
      checkInTime: record != null && record['checkInTime'] != null
          ? DateTime.tryParse(record['checkInTime'].toString())?.toLocal()
          : null,
      checkOutTime: record != null && record['checkOutTime'] != null
          ? DateTime.tryParse(record['checkOutTime'].toString())?.toLocal()
          : null,
    );
  }
}

abstract class AttendanceRepository {
  Future<Map<String, dynamic>> checkIn({
    required double latitude,
    required double longitude,
    required String selfieUrl,
  });

  Future<Map<String, dynamic>> checkOut({
    required double latitude,
    required double longitude,
    required String selfieUrl,
  });

  Future<TodayAttendanceStatus> getTodayStatus();

  Future<List<Map<String, dynamic>>> getHistory();

  Future<List<Map<String, dynamic>>> getAdminHistory();
}

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._datasource);
  final AttendanceRemoteDatasource _datasource;

  @override
  Future<Map<String, dynamic>> checkIn({
    required double latitude,
    required double longitude,
    required String selfieUrl,
  }) {
    return _datasource.checkIn(
      latitude: latitude,
      longitude: longitude,
      selfieUrl: selfieUrl,
    );
  }

  @override
  Future<Map<String, dynamic>> checkOut({
    required double latitude,
    required double longitude,
    required String selfieUrl,
  }) {
    return _datasource.checkOut(
      latitude: latitude,
      longitude: longitude,
      selfieUrl: selfieUrl,
    );
  }

  @override
  Future<TodayAttendanceStatus> getTodayStatus() async {
    final data = await _datasource.getTodayStatus();
    return TodayAttendanceStatus.fromJson(data);
  }

  @override
  Future<List<Map<String, dynamic>>> getHistory() async {
    final data = await _datasource.getHistory();
    return data.cast<Map<String, dynamic>>();
  }

  @override
  Future<List<Map<String, dynamic>>> getAdminHistory() async {
    final data = await _datasource.getAdminHistory();
    return data.cast<Map<String, dynamic>>();
  }
}
