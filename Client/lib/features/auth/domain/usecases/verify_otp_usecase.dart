import '../../../../core/errors/failure.dart';
import '../../../../shared/enums/user_role.dart';
import '../entities/auth_token_entity.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

/// AUTH-001: OTP verification use-case
class VerifyOtpUseCase {
  const VerifyOtpUseCase(this._repository);

  final AuthRepository _repository;

  Future<(AuthTokenEntity, UserEntity)> call({
    required String phoneNumber,
    required String otpCode,
    UserRole? role,
  }) async {
    if (otpCode.length != 6) {
      throw const OtpFailure(message: 'OTP must be 6 digits.');
    }
    
    final result = await _repository.verifyOtp(
      phoneNumber: phoneNumber,
      otpCode: otpCode,
      role: role,
    );

    if (result == null) {
      throw const OtpFailure(message: 'OTP verification failed.');
    }

    return result;
  }
}
