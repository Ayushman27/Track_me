import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_service.dart';
import '../../../../core/constants/api_endpoints.dart';
import 'package:dio/dio.dart';

final attendanceRemoteDatasourceProvider =
    Provider<AttendanceRemoteDatasource>((ref) {
  return AttendanceRemoteDatasource(ref.read(apiServiceProvider));
});

class AttendanceRemoteDatasource {
  AttendanceRemoteDatasource(this._apiService);

  final ApiService _apiService;

  Future<Map<String, dynamic>> checkIn({
    required double latitude,
    required double longitude,
    required String selfieUrl,
    String? remarks,
  }) async {
    try {
      final response = await _apiService.post(
        ApiEndpoints.checkIn,
        data: {
          'checkInLatitude': latitude,
          'checkInLongitude': longitude,
          'checkInSelfieUrl': selfieUrl,
          if (remarks != null) 'remarks': remarks,
        },
      );
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<Map<String, dynamic>> checkOut({
    required double latitude,
    required double longitude,
    required String selfieUrl,
    String? remarks,
  }) async {
    try {
      final response = await _apiService.post(
        ApiEndpoints.checkOut,
        data: {
          'checkOutLatitude': latitude,
          'checkOutLongitude': longitude,
          'checkOutSelfieUrl': selfieUrl,
          if (remarks != null) 'remarks': remarks,
        },
      );
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<Map<String, dynamic>> getTodayStatus() async {
    try {
      final response = await _apiService.get(ApiEndpoints.attendanceToday);
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<List<dynamic>> getHistory() async {
    try {
      final response = await _apiService.get(ApiEndpoints.attendanceHistory);
      return response.data['data'] as List<dynamic>;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<List<dynamic>> getAdminHistory() async {
    try {
      final response = await _apiService.get(ApiEndpoints.adminAttendanceHistory);
      return response.data['data'] as List<dynamic>;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Exception _handleDioException(DioException e) {
    if (e.response != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic> && data['message'] != null) {
        return Exception(data['message']);
      }
    }
    return Exception(e.message ?? 'An unknown error occurred');
  }
}
