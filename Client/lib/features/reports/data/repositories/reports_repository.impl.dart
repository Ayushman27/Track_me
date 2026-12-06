import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/report_entity.dart';
import '../datasources/reports_remote_datasource.dart';
import '../models/report_model.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepositoryImpl(ref.read(reportsRemoteDatasourceProvider));
});

abstract class ReportsRepository {
  Future<List<ReportEntity>> getReports({String? status});
  Future<ReportEntity> getReportById(String id);
  Future<ReportEntity> createReport(ReportEntity report);
  Future<ReportEntity> updateReport(String id, ReportEntity report);
  Future<void> deleteReport(String id);
  
  // Admin methods
  Future<List<ReportEntity>> getAdminReports({String? status});
  Future<ReportEntity> approveReport(String id);
  Future<ReportEntity> rejectReport(String id);
}

class ReportsRepositoryImpl implements ReportsRepository {
  final ReportsRemoteDatasource _datasource;

  ReportsRepositoryImpl(this._datasource);

  @override
  Future<List<ReportEntity>> getReports({String? status}) async {
    final models = await _datasource.getReports(status: status);
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<ReportEntity> getReportById(String id) async {
    final model = await _datasource.getReportById(id);
    return model.toEntity();
  }

  @override
  Future<ReportEntity> createReport(ReportEntity report) async {
    final model = await _datasource.createReport(ReportModel.fromEntity(report));
    return model.toEntity();
  }

  @override
  Future<ReportEntity> updateReport(String id, ReportEntity report) async {
    final model = await _datasource.updateReport(id, ReportModel.fromEntity(report));
    return model.toEntity();
  }

  @override
  Future<void> deleteReport(String id) async {
    await _datasource.deleteReport(id);
  }

  @override
  Future<List<ReportEntity>> getAdminReports({String? status}) async {
    final models = await _datasource.getAdminReports(status: status);
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<ReportEntity> approveReport(String id) async {
    final model = await _datasource.approveReport(id);
    return model.toEntity();
  }

  @override
  Future<ReportEntity> rejectReport(String id) async {
    final model = await _datasource.rejectReport(id);
    return model.toEntity();
  }
}
