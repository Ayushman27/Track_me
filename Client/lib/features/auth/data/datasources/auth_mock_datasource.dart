import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/auth_response_model.dart';
import '../../../../core/errors/app_exception.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TEMPORARY MOCK DATASOURCE
// Replace this file with auth_remote_datasource.dart when the backend is live.
// The provider name [authRemoteDatasourceProvider] stays the same so the
// repository layer requires zero changes on that day.
// ─────────────────────────────────────────────────────────────────────────────

final authRemoteDatasourceProvider = Provider<AuthMockDatasource>((ref) {
  return AuthMockDatasource();
});

/// Hard-coded credentials for UI development phase.
/// Admin:    9999999999 / admin123
/// Employee: 8888888888 / employee123
class AuthMockDatasource {
  static const _mockOtp = '123456';

  static const _users = {
    '9999999999': _MockUser(
      id: 'mock-admin-001',
      phone: '9999999999',
      password: 'admin123',
      role: 'admin',
      name: 'Admin User',
      email: 'admin@humantech.io',
    ),
    '8888888888': _MockUser(
      id: 'mock-emp-001',
      phone: '8888888888',
      password: 'employee123',
      role: 'employee',
      name: 'John Employee',
      email: 'john@humantech.io',
    ),
  };

  Future<AuthResponseModel> login({
    required String phoneNumber,
    required String password,
  }) async {
    // Simulate network latency for realistic UX testing
    await Future.delayed(const Duration(milliseconds: 800));

    final user = _users[phoneNumber];

    if (user == null || user.password != password) {
      throw const UnauthorizedException();
    }

    return AuthResponseModel(
      accessToken: 'mock_access_token_${user.id}',
      refreshToken: 'mock_refresh_token_${user.id}',
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      user: UserModel(
        id: user.id,
        phoneNumber: user.phone,
        role: user.role,
        name: user.name,
        email: user.email,
        isActive: true,
      ),
    );
  }

  Future<void> requestOtp({required String phoneNumber}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    // Mock: OTP is always 123456, no real SMS sent
  }

  Future<AuthResponseModel> verifyOtp({
    required String phoneNumber,
    required String otpCode,
    String? role,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    
    if (otpCode != _mockOtp) {
      throw const UnauthorizedException(message: 'Invalid OTP code.');
    }

    final trimmedPhone = phoneNumber.trim();
    final user = _users[trimmedPhone];
    
    if (user == null) {
      // For mock purposes, if phone isn't in our hardcoded list, we'll treat it as a new user
      // and use the provided role (or default to employee)
      return AuthResponseModel(
        accessToken: 'mock_access_token_new',
        refreshToken: 'mock_refresh_token_new',
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
        user: UserModel(
          id: 'mock-new-user',
          phoneNumber: trimmedPhone,
          role: role ?? 'employee',
          name: 'New User',
          email: 'new@humantech.io',
          isActive: true,
        ),
      );
    }

    return AuthResponseModel(
      accessToken: 'mock_access_token_${user.id}',
      refreshToken: 'mock_refresh_token_${user.id}',
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      user: UserModel(
        id: user.id,
        phoneNumber: user.phone,
        role: user.role,
        name: user.name,
        email: user.email,
        isActive: true,
      ),
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 200));
    // No-op for mock
  }
}

class _MockUser {
  const _MockUser({
    required this.id,
    required this.phone,
    required this.password,
    required this.role,
    required this.name,
    required this.email,
  });
  final String id;
  final String phone;
  final String password;
  final String role;
  final String name;
  final String email;
}