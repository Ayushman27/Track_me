import '../enums/user_role.dart';

/// Immutable auth state held in [AuthStateNotifier].
class AuthState {
  const AuthState({
    this.isAuthenticated = false,
    this.isInitialized = false,
    this.userId,
    this.businessId,
    this.role,
    this.accessToken,
    this.name,
    this.email,
    this.phoneNumber,
    this.department,
    this.designation,
    this.profileImageUrl,
    this.isActive = true,
    this.isLocked = false,
  });

  final bool isAuthenticated;
  final bool isInitialized;
  final String? userId;
  final String? businessId;
  final UserRole? role;
  final String? accessToken;
  final String? name;
  final String? email;
  final String? phoneNumber;
  final String? department;
  final String? designation;
  final String? profileImageUrl;
  final bool isActive;
  final bool isLocked;

  static const AuthState unauthenticated = AuthState(isInitialized: true, isLocked: false);
  static const AuthState initial = AuthState(isInitialized: false, isLocked: false);

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isInitialized,
    String? userId,
    String? businessId,
    UserRole? role,
    String? accessToken,
    String? name,
    String? email,
    String? phoneNumber,
    String? department,
    String? designation,
    String? profileImageUrl,
    bool? isActive,
    bool? isLocked,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isInitialized: isInitialized ?? this.isInitialized,
      userId: userId ?? this.userId,
      businessId: businessId ?? this.businessId,
      role: role ?? this.role,
      accessToken: accessToken ?? this.accessToken,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isActive: isActive ?? this.isActive,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}
