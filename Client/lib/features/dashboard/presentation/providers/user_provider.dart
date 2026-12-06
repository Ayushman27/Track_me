import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../auth/domain/entities/user_entity.dart';

final userProfileProvider = Provider<UserEntity>((ref) {
  final auth = ref.watch(authStateProvider);

  if (auth.role == UserRole.admin) {
    return UserEntity(
      id: auth.userId ?? 'mock-admin-001',
      phoneNumber: auth.phoneNumber ?? '9999999999',
      role: UserRole.admin,
      name: auth.name ?? 'Admin User',
      email: auth.email ?? 'admin@humantech.io',
      department: auth.department ?? 'Administration',
      designation: auth.designation ?? 'System Administrator',
      profileImageUrl: auth.profileImageUrl,
      isActive: auth.isActive,
    );
  }

  return UserEntity(
    id: auth.userId ?? 'mock-emp-001',
    phoneNumber: auth.phoneNumber ?? '8888888888',
    role: auth.role ?? UserRole.employee,
    name: auth.name ?? 'Employee User',
    email: auth.email,
    department: auth.department ?? 'Operations',
    designation: auth.designation ?? 'Strategic Associate',
    profileImageUrl: auth.profileImageUrl,
    isActive: auth.isActive,
  );
});
