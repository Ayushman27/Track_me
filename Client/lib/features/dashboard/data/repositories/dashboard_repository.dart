import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../datasources/dashboard_remote_datasource.dart';
import '../models/employee_dashboard_model.dart';
import '../models/admin_dashboard_model.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.read(dashboardRemoteDatasourceProvider));
});

class DashboardRepository {
  final DashboardRemoteDatasource _datasource;

  DashboardRepository(this._datasource);

  Future<EmployeeDashboardModel> getEmployeeDashboard() {
    return _datasource.getEmployeeDashboard();
  }

  Future<AdminDashboardModel> getAdminDashboard() {
    return _datasource.getAdminDashboard();
  }

  Future<Map<String, dynamic>> getEmployeeProductivity({String? employeeId}) {
    return _datasource.getEmployeeProductivity(employeeId: employeeId);
  }

  Future<Map<String, dynamic>> getAdminAnalytics() {
    return _datasource.getAdminAnalytics();
  }

  Future<Map<String, dynamic>> getSettings() {
    return _datasource.getSettings();
  }

  Future<void> updateSettings(Map<String, dynamic> data) {
    return _datasource.updateSettings(data);
  }

  Future<List<RecentActivity>> getAuditLogs() {
    return _datasource.getAuditLogs();
  }

  Future<List<Map<String, dynamic>>> getWeeklyAttendanceHistory() {
    return _datasource.getWeeklyAttendanceHistory();
  }
}
