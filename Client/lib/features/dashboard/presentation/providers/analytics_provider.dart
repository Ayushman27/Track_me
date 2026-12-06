import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/dashboard_repository.dart';
import 'dashboard_provider.dart';

/// Productivity Provider - Backend Driven
final productivityProvider = AsyncNotifierProvider<ProductivityNotifier, Map<String, dynamic>>(() {
  return ProductivityNotifier();
});

class ProductivityNotifier extends AsyncNotifier<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> build() async {
    // Watch relevant providers to trigger auto-refresh when they change
    ref.watch(employeeDashboardProvider);

    return _fetch();
  }

  Future<Map<String, dynamic>> _fetch() async {
    final repository = ref.read(dashboardRepositoryProvider);
    return repository.getEmployeeProductivity();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }
}

/// Individual Employee Productivity Provider
final employeeProductivityProvider = AsyncNotifierProvider.family<EmployeeProductivityNotifier, Map<String, dynamic>, String>(() {
  return EmployeeProductivityNotifier();
});

class EmployeeProductivityNotifier extends FamilyAsyncNotifier<Map<String, dynamic>, String> {
  @override
  Future<Map<String, dynamic>> build(String arg) async {
    return _fetch(arg);
  }

  Future<Map<String, dynamic>> _fetch(String employeeId) async {
    final repository = ref.read(dashboardRepositoryProvider);
    return repository.getEmployeeProductivity(employeeId: employeeId);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch(arg));
  }
}

/// Analytics Provider - For Admin/HR Dashboard (Backend Driven)
final adminAnalyticsProvider = AsyncNotifierProvider<AdminAnalyticsNotifier, Map<String, dynamic>>(() {
  return AdminAnalyticsNotifier();
});

class AdminAnalyticsNotifier extends AsyncNotifier<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> build() async {
    ref.watch(adminDashboardProvider);
    return _fetch();
  }

  Future<Map<String, dynamic>> _fetch() async {
    final repository = ref.read(dashboardRepositoryProvider);
    return repository.getAdminAnalytics();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }
}
