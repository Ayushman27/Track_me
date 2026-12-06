import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/employee_dashboard_model.dart';
import '../../data/models/admin_dashboard_model.dart';
import '../../data/repositories/dashboard_repository.dart';

final employeeDashboardProvider = AsyncNotifierProvider<EmployeeDashboardNotifier, EmployeeDashboardModel>(() {
  return EmployeeDashboardNotifier();
});

class EmployeeDashboardNotifier extends AsyncNotifier<EmployeeDashboardModel> {
  @override
  Future<EmployeeDashboardModel> build() async {
    return _fetch();
  }

  Future<EmployeeDashboardModel> _fetch() async {
    final repository = ref.read(dashboardRepositoryProvider);
    return repository.getEmployeeDashboard();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }
}

final adminDashboardProvider = AsyncNotifierProvider.autoDispose<AdminDashboardNotifier, AdminDashboardModel>(() {
  return AdminDashboardNotifier();
});

class AdminDashboardNotifier extends AutoDisposeAsyncNotifier<AdminDashboardModel> {
  @override
  Future<AdminDashboardModel> build() async {
    return _fetch();
  }

  Future<AdminDashboardModel> _fetch() async {
    final repository = ref.read(dashboardRepositoryProvider);
    return repository.getAdminDashboard();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }
}

final auditLogsProvider = AsyncNotifierProvider.autoDispose<AuditLogsNotifier, List<RecentActivity>>(() {
  return AuditLogsNotifier();
});

class AuditLogsNotifier extends AutoDisposeAsyncNotifier<List<RecentActivity>> {
  @override
  Future<List<RecentActivity>> build() async {
    return _fetch();
  }

  Future<List<RecentActivity>> _fetch() async {
    final repository = ref.read(dashboardRepositoryProvider);
    return repository.getAuditLogs();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }
}
