import 'package:dio/dio.dart';
import '../models/employee_model.dart';

abstract class EmployeeRemoteDataSource {
  Future<List<EmployeeModel>> getEmployees({
    String? roleName,
    String? managerId,
    String? department,
    String? search,
  });
  
  Future<EmployeeModel> getEmployeeById(String id);
  
  Future<EmployeeModel> createEmployee(EmployeeModel employee, {String? password});
  
  Future<EmployeeModel> updateEmployee(String id, Map<String, dynamic> data);
  
  Future<void> deleteEmployee(String id);
  
  Future<EmployeeModel> restoreEmployee(String id);
}

class EmployeeRemoteDataSourceImpl implements EmployeeRemoteDataSource {
  final Dio dio;

  EmployeeRemoteDataSourceImpl(this.dio);

  @override
  Future<List<EmployeeModel>> getEmployees({
    String? roleName,
    String? managerId,
    String? department,
    String? search,
  }) async {
    final response = await dio.get('/admin/users', queryParameters: {
      if (roleName != null) 'roleName': roleName,
      if (managerId != null) 'managerId': managerId,
      if (department != null) 'department': department,
      if (search != null) 'search': search,
    });

    final rawData = response.data['data'];
    final List data = (rawData is Map) ? (rawData['users'] ?? []) : (rawData ?? []);
    
    return data.map((json) => EmployeeModel.fromJson(json)).toList();
  }

  @override
  Future<EmployeeModel> getEmployeeById(String id) async {
    final response = await dio.get('/admin/users/$id');
    return EmployeeModel.fromJson(response.data['data']);
  }

  @override
  Future<EmployeeModel> createEmployee(EmployeeModel employee, {String? password}) async {
    final data = employee.toJson();
    if (password != null) {
      data['password'] = password;
    }
    final response = await dio.post('/admin/users', data: data);
    return EmployeeModel.fromJson(response.data['data']);
  }

  @override
  Future<EmployeeModel> updateEmployee(String id, Map<String, dynamic> data) async {
    final response = await dio.patch('/admin/users/$id', data: data);
    return EmployeeModel.fromJson(response.data['data']);
  }

  @override
  Future<void> deleteEmployee(String id) async {
    await dio.delete('/admin/users/$id');
  }

  @override
  Future<EmployeeModel> restoreEmployee(String id) async {
    final response = await dio.patch('/admin/users/$id/restore');
    return EmployeeModel.fromJson(response.data['data']);
  }
}
