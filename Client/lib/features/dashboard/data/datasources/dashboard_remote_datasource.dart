import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/api_service.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/employee_dashboard_model.dart';
import '../models/admin_dashboard_model.dart';

final dashboardRemoteDatasourceProvider = Provider<DashboardRemoteDatasource>((ref) {
  return DashboardRemoteDatasource(ref.read(apiServiceProvider));
});

class DashboardRemoteDatasource {
  final ApiService _apiService;

  DashboardRemoteDatasource(this._apiService);

  Future<EmployeeDashboardModel> getEmployeeDashboard() async {
    try {
      final response = await _apiService.get(ApiEndpoints.employeeDashboard);
      return EmployeeDashboardModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<AdminDashboardModel> getAdminDashboard() async {
    try {
      final response = await _apiService.get(ApiEndpoints.adminDashboard);
      return AdminDashboardModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<Map<String, dynamic>> getEmployeeProductivity({String? employeeId}) async {
    try {
      final Map<String, dynamic>? queryParams = (employeeId != null &&
              employeeId.trim().isNotEmpty &&
              employeeId != 'undefined' &&
              employeeId != 'null')
          ? {'userId': employeeId.trim()}
          : null;
      final response = await _apiService.get(ApiEndpoints.employeeProductivity, queryParameters: queryParams);
      return response.data['data'] ?? {};
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<Map<String, dynamic>> getAdminAnalytics() async {
    try {
      final response = await _apiService.get(ApiEndpoints.adminAnalytics);
      return response.data['data'];
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<Map<String, dynamic>> getSettings() async {
    try {
      final response = await _apiService.get(ApiEndpoints.settings);
      return response.data['data'];
    } on DioException catch (e) {
      try {
        final response = await _apiService.get(ApiEndpoints.adminSettings);
        return response.data['data'];
      } catch (_) {
        throw _handleDioException(e);
      }
    }
  }

  Future<void> updateSettings(Map<String, dynamic> data) async {
    try {
      await _apiService.patch(ApiEndpoints.adminSettings, data: data);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<List<RecentActivity>> getAuditLogs() async {
    try {
      final response = await _apiService.get(ApiEndpoints.adminAudit);
      final List rawData = response.data['data'] ?? [];
      return rawData.map((e) {
        final userObj = e['user'];
        final String firstName = userObj != null ? (userObj['firstName'] ?? '') : '';
        final String lastName = userObj != null ? (userObj['lastName'] ?? '') : '';
        final String userName = userObj != null ? '$firstName $lastName'.trim() : 'System';
        final rawId = (e['id'] ?? '').toString();
        final rawAction = (e['action'] ?? '').toString();
        final rawDetails = e['details']?.toString();
        final rawTime = e['createdAt'] ?? e['timestamp'] ?? e['time'];
        return RecentActivity(
          id: rawId,
          action: rawAction,
          details: rawDetails,
          timestamp: rawTime != null ? (DateTime.tryParse(rawTime.toString()) ?? DateTime.now()) : DateTime.now(),
          userName: userName.isNotEmpty ? userName : 'System',
        );
      }).toList();
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<List<Map<String, dynamic>>> getWeeklyAttendanceHistory() async {
    try {
      final now = DateTime.now();
      final weekStart = now.subtract(const Duration(days: 6));
      final startDate =
          '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
      final endDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final response = await _apiService.get(
        ApiEndpoints.adminAttendanceHistory,
        queryParameters: {'startDate': startDate, 'endDate': endDate},
      );
      final List rawData = response.data['data'] ?? [];
      return rawData.cast<Map<String, dynamic>>();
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
