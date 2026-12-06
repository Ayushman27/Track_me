import '../../../../core/errors/failure.dart';
import '../entities/auth_token_entity.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

/// AUTH-002: Login use-case
/// Returns a record of (tokens, user) or throws [Failure] on error.
class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<(AuthTokenEntity, UserEntity)> call({
    required String phoneNumber,
    required String password,
  }) async {
    if (phoneNumber.trim().isEmpty) {
      throw const BusinessFailure(message: 'Phone number is required.');
    }
    if (password.isEmpty) {
      throw const BusinessFailure(message: 'Password is required.');
    }

    final result = await _repository.login(
      phoneNumber: phoneNumber.trim(),
      password: password,
    );

    if (result == null) {
      throw const AuthFailure(message: 'Invalid credentials.');
    }

    return result;
  }
}
