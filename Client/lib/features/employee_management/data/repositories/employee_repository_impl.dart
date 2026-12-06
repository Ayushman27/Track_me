import '../../domain/entities/employee_entity.dart';
import '../../domain/repositories/employee_repository.dart';
import '../datasources/employee_remote_datasource.dart';
import '../models/employee_model.dart';

class EmployeeRepositoryImpl implements EmployeeRepository {
  final EmployeeRemoteDataSource remoteDataSource;

  EmployeeRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<EmployeeEntity>> getEmployees({
    String? roleName,
    String? managerId,
    String? department,
    String? search,
  }) async {
    return await remoteDataSource.getEmployees(
      roleName: roleName,
      managerId: managerId,
      department: department,
      search: search,
    );
  }

  @override
  Future<EmployeeEntity> getEmployeeById(String id) async {
    return await remoteDataSource.getEmployeeById(id);
  }

  @override
  Future<EmployeeEntity> createEmployee(EmployeeModel employee, {String? password}) async {
    return await remoteDataSource.createEmployee(employee, password: password);
  }

  @override
  Future<EmployeeEntity> updateEmployee(String id, Map<String, dynamic> data) async {
    return await remoteDataSource.updateEmployee(id, data);
  }

  @override
  Future<void> deleteEmployee(String id) async {
    await remoteDataSource.deleteEmployee(id);
  }

  @override
  Future<EmployeeEntity> restoreEmployee(String id) async {
    return await remoteDataSource.restoreEmployee(id);
  }
}
