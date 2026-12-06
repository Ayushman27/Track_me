import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/employee_remote_datasource.dart';
import '../../data/repositories/employee_repository_impl.dart';
import '../../domain/entities/employee_entity.dart';
import '../../domain/repositories/employee_repository.dart';
import '../../data/models/employee_model.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../dashboard/presentation/providers/task_provider.dart';
import '../../../dashboard/data/models/task_model.dart';

import '../../../dashboard/presentation/providers/analytics_provider.dart';

final employeeRemoteDataSourceProvider = Provider<EmployeeRemoteDataSource>((ref) {
  return EmployeeRemoteDataSourceImpl(ref.watch(apiClientProvider).dio);
});

final employeeRepositoryProvider = Provider<EmployeeRepository>((ref) {
  return EmployeeRepositoryImpl(ref.watch(employeeRemoteDataSourceProvider));
});

class EmployeeNotifier extends StateNotifier<List<EmployeeEntity>> {
  final EmployeeRepository repository;
  final Ref ref;

  EmployeeNotifier(this.repository, this.ref) : super([]) {
    final authState = ref.watch(authStateProvider);
    if (authState.isAuthenticated && (authState.role == UserRole.admin || authState.role == UserRole.manager)) {
      fetchEmployees();
    }
  }

  Future<void> fetchEmployees({String? search}) async {
    try {
      final employees = await repository.getEmployees(search: search);
      state = employees;
    } catch (e) {
      print('Failed to fetch employees: $e');
    }
  }

  Future<void> addEmployee(EmployeeModel employee, {String? password}) async {
    try {
      await repository.createEmployee(employee, password: password);
      await fetchEmployees();
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(adminAnalyticsProvider);
      
      ref.read(notificationsProvider.notifier).triggerEvent(
        NotificationEvent.employeeAdded,
        customDescription: 'A new employee, ${employee.firstName} ${employee.lastName}, has been added to the ${employee.department} department.',
      );
    } catch (e) {
      print('Failed to add employee: $e');
      rethrow;
    }
  }

  Future<void> updateEmployee(String id, Map<String, dynamic> data) async {
    try {
      await repository.updateEmployee(id, data);
      await fetchEmployees();
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(adminAnalyticsProvider);
    } catch (e) {
      print('Failed to update employee: $e');
      rethrow;
    }
  }

  Future<void> deleteEmployee(String id) async {
    try {
      await repository.deleteEmployee(id);
      await fetchEmployees();
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(adminAnalyticsProvider);
    } catch (e) {
      print('Failed to delete employee: $e');
      rethrow;
    }
  }
}

final employeeProvider = StateNotifierProvider<EmployeeNotifier, List<EmployeeEntity>>((ref) {
  return EmployeeNotifier(ref.watch(employeeRepositoryProvider), ref);
});

final filteredEmployeesProvider = Provider.family<List<EmployeeEntity>, String>((ref, query) {
  final employees = ref.watch(employeesWithTaskStatusProvider);
  if (query.isEmpty) return employees;
  
  final lowercaseQuery = query.toLowerCase();
  return employees.where((e) {
    return e.fullName.toLowerCase().contains(lowercaseQuery) ||
           e.employeeId.toLowerCase().contains(lowercaseQuery) ||
           e.department.toLowerCase().contains(lowercaseQuery) ||
           e.phoneNumber.contains(lowercaseQuery);
  }).toList();
});

final employeesWithTaskStatusProvider = Provider<List<EmployeeEntity>>((ref) {
  final employees = ref.watch(employeeProvider);
  final tasks = ref.watch(taskProvider);

  return employees.map((emp) {
    final empTasks = tasks.where((t) => t.assignedTo == emp.id).toList();
    final hasActiveTask = empTasks.any((t) => t.status == TaskStatus.inProgress);
    
    if (hasActiveTask && emp.status == EmployeeStatus.available) {
      return emp.copyWith(status: EmployeeStatus.working);
    }
    return emp;
  }).toList();
});

final employeeStatsProvider = Provider<Map<String, int>>((ref) {
  final employees = ref.watch(employeesWithTaskStatusProvider);
  return {
    'total': employees.length,
    'working': employees.where((e) => e.status == EmployeeStatus.working).length,
    'available': employees.where((e) => e.status == EmployeeStatus.available).length,
    'onLeave': employees.where((e) => e.status == EmployeeStatus.onLeave).length,
    'absent': employees.where((e) => e.status == EmployeeStatus.absent).length,
    'outsideOffice': employees.where((e) => e.status == EmployeeStatus.outsideOffice).length,
    'gpsDisabled': employees.where((e) => e.status == EmployeeStatus.locationDisabled).length,
  };
});
