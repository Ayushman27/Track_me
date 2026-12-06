import '../../../../shared/enums/user_role.dart';
import '../entities/auth_token_entity.dart';
import '../entities/user_entity.dart';

/// Contract that the data layer [AuthRepositoryImpl] must satisfy.
/// Use-cases depend only on this abstract class — never on the impl.
abstract class AuthRepository {
  /// AUTH-002: Login with phone + password → returns token pair
  Future<(AuthTokenEntity, UserEntity)?> login({
    required String phoneNumber,
    required String password,
  });

  /// AUTH-004: Admin Signup
  Future<void> signup({
    required String phoneNumber,
    required String firstName,
    required String lastName,
    required String password,
    String? email,
  });

  /// AUTH-001: Request OTP for registration/verification
  Future<void> requestOtp({required String phoneNumber});

  /// AUTH-001: Verify OTP code
  Future<(AuthTokenEntity, UserEntity)?> verifyOtp({
    required String phoneNumber,
    required String otpCode,
    UserRole? role,
  });

  /// AUTH-003: Proactive token refresh
  Future<AuthTokenEntity?> refreshToken({required String refreshToken});

  /// Logout — invalidates token on backend and clears local storage
  Future<void> logout();

  /// Returns the current user profile from local cache or API
  Future<UserEntity?> getCurrentUser();

  /// Changes user password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
