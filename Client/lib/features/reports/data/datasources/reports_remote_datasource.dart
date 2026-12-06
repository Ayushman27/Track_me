import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/api_service.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/report_model.dart';

final reportsRemoteDatasourceProvider = Provider<ReportsRemoteDatasource>((ref) {
  return ReportsRemoteDatasource(ref.read(apiServiceProvider));
});

class ReportsRemoteDatasource {
  final ApiService _apiService;

  ReportsRemoteDatasource(this._apiService);

  Future<List<ReportModel>> getReports({String? status}) async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.reports,
        queryParameters: status != null ? {'status': status} : null,
      );
      final List<dynamic> data = response.data['data']['reports'];
      return data.map((json) => ReportModel.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<ReportModel> getReportById(String id) async {
    try {
      final response = await _apiService.get(ApiEndpoints.employeeReportById(id));
      return ReportModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<ReportModel> createReport(ReportModel report) async {
    try {
      final response = await _apiService.post(
        ApiEndpoints.reports,
        data: report.toJson(),
      );
      return ReportModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<ReportModel> updateReport(String id, ReportModel report) async {
    try {
      final response = await _apiService.put(
        ApiEndpoints.employeeReportById(id),
        data: report.toJson(),
      );
      return ReportModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<void> deleteReport(String id) async {
    try {
      await _apiService.delete(ApiEndpoints.employeeReportById(id));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 403) {
        try {
          await _apiService.delete('/admin/reports/$id');
        } catch (_) {}
      } else {
        throw _handleDioException(e);
      }
    }
  }

  Future<List<ReportModel>> getAdminReports({String? status}) async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.adminReports,
        queryParameters: status != null ? {'status': status} : null,
      );
      final List<dynamic> data = response.data['data']['reports'];
      return data.map((json) => ReportModel.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<ReportModel> approveReport(String id) async {
    try {
      final response = await _apiService.patch(
        '${ApiEndpoints.adminReportById(id)}/approve',
      );
      return ReportModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<ReportModel> rejectReport(String id) async {
    try {
      final response = await _apiService.patch(
        '${ApiEndpoints.adminReportById(id)}/reject',
      );
      return ReportModel.fromJson(response.data['data']);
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
