import '../../domain/entities/employee_entity.dart';

class EmployeeModel extends EmployeeEntity {
  EmployeeModel({
    required super.id,
    required super.employeeId,
    required super.firstName,
    required super.lastName,
    required super.email,
    required super.phoneNumber,
    required super.department,
    required super.designation,
    required super.role,
    required super.isActive,
    required super.createdAt,
    required super.updatedAt,
    super.managerId,
    super.managerName,
    super.status,
    super.currentLocation,
    super.taskProgress,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    return EmployeeModel(
      id: json['id'] ?? '',
      employeeId: json['employeeId'] ?? json['id'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      department: json['department'] ?? 'N/A',
      designation: json['designation'] ?? 'N/A',
      role: json['role']?['name'] ?? 'EMPLOYEE',
      isActive: json['isActive'] ?? true,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']).toLocal() 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']).toLocal() 
          : DateTime.now(),
      managerId: json['managerId'],
      managerName: json['manager'] != null 
          ? '${json['manager']['firstName']} ${json['manager']['lastName']}'.trim()
          : null,
      status: (json['isActive'] ?? true) ? EmployeeStatus.available : EmployeeStatus.offline,
      currentLocation: json['currentLocation'],
      taskProgress: (json['taskProgress'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'department': department,
      'designation': designation,
      'roleName': role,
      'managerId': managerId,
      'isActive': isActive,
    };
  }
}
