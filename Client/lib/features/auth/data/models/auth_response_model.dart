import '../../domain/entities/auth_token_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../shared/enums/user_role.dart';

/// JSON deserialisation for the login API response.
/// Maps raw backend JSON → domain entities.
class AuthResponseModel {
  const AuthResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final UserModel user;

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    return AuthResponseModel(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : DateTime.now().add(const Duration(hours: 24)),
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  AuthTokenEntity toTokenEntity() => AuthTokenEntity(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresAt: expiresAt,
      );

  UserEntity toUserEntity() => user.toEntity();
}

class UserModel {
  const UserModel({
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
  final String role;
  final String? businessId;
  final String? email;
  final String? name;
  final String? profileImageUrl;
  final String? department;
  final String? designation;
  final bool isActive;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      phoneNumber: json['phoneNumber'] as String,
      role: json['role'] as String? ?? 'employee',
      businessId: json['businessId'] as String?,
      email: json['email'] as String?,
      name: json['name'] as String? ??
          ((json['firstName'] != null || json['lastName'] != null)
              ? '${json['firstName'] ?? ''} ${json['lastName'] ?? ''}'.trim()
              : null),
      profileImageUrl: json['profileImageUrl'] as String?,
      department: json['department'] as String?,
      designation: json['designation'] as String?,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  UserEntity toEntity() => UserEntity(
        id: id,
        phoneNumber: phoneNumber,
        role: UserRole.fromString(role),
        businessId: businessId,
        email: email,
        name: name,
        profileImageUrl: profileImageUrl,
        department: department,
        designation: designation,
        isActive: isActive,
      );
}
