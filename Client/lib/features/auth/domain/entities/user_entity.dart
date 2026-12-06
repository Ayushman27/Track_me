import '../../../../shared/enums/user_role.dart';

/// Pure domain entity — no JSON serialization here.
/// Serialization lives in the data layer model.
class UserEntity {
  const UserEntity({
    required this.id,
    required this.phoneNumber,
    required this.role,
    this.businessId,
    this.email,
    this.name,
    this.profileImageUrl,
    this.department,
    this.designation,
    this.isActive = true,
  });

  final String id;
  final String phoneNumber;
  final UserRole role;
  final String? businessId;
  final String? email;
  final String? name;
  final String? profileImageUrl;
  final String? department;
  final String? designation;
  final bool isActive;
}
