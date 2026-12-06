import '../entities/employee_entity.dart';
import '../../data/models/employee_model.dart';

abstract class EmployeeRepository {
  Future<List<EmployeeEntity>> getEmployees({
    String? roleName,
    String? managerId,
    String? department,
    String? search,
  });
  
  Future<EmployeeEntity> getEmployeeById(String id);
  
  Future<EmployeeEntity> createEmployee(EmployeeModel employee, {String? password});
  
  Future<EmployeeEntity> updateEmployee(String id, Map<String, dynamic> data);
  
  Future<void> deleteEmployee(String id);
  
  Future<EmployeeEntity> restoreEmployee(String id);
}
