import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum EmployeeStatus {
  available(AppColors.success, 'Available'),
  working(AppColors.info, 'Working'),
  onLeave(AppColors.warning, 'On Leave'),
  absent(AppColors.error, 'Absent'),
  offline(AppColors.grey500, 'Offline'),
  outsideOffice(AppColors.warning, 'Outside Office'),
  locationDisabled(AppColors.error, 'GPS Disabled');

  final Color color;
  final String label;
  const EmployeeStatus(this.color, this.label);
}

class EmployeeEntity {
  final String id;
  final String employeeId;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String department;
  final String designation;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? managerId;
  final String? managerName;
  final EmployeeStatus status;
  final String? currentLocation;
  final double? taskProgress;

  EmployeeEntity({
    required this.id,
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.department,
    required this.designation,
    required this.role,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.managerId,
    this.managerName,
    this.status = EmployeeStatus.offline,
    this.currentLocation,
    this.taskProgress,
  });

  String get fullName => '$firstName $lastName'.trim();

  EmployeeEntity copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? phoneNumber,
    String? department,
    String? designation,
    String? role,
    bool? isActive,
    String? managerId,
    EmployeeStatus? status,
    String? currentLocation,
    double? taskProgress,
  }) {
    return EmployeeEntity(
      id: id,
      employeeId: employeeId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
      managerId: managerId ?? this.managerId,
      managerName: managerName,
      status: status ?? this.status,
      currentLocation: currentLocation ?? this.currentLocation,
      taskProgress: taskProgress ?? this.taskProgress,
    );
  }
}
