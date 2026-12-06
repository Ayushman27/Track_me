import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/enums/user_role.dart';
import '../../domain/entities/auth_token_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.read(authRemoteDatasourceProvider));
});

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._datasource);

  // Typed as dynamic so swapping mock ↔ remote only requires changing the import above
  final dynamic _datasource;

  @override
  Future<(AuthTokenEntity, UserEntity)?> login({
    required String phoneNumber,
    required String password,
  }) async {
    final model = await _datasource.login(
      phoneNumber: phoneNumber,
      password: password,
    );
    return (
      model.toTokenEntity() as AuthTokenEntity,
      model.toUserEntity() as UserEntity
    );
  }

  @override
  Future<void> signup({
    required String phoneNumber,
    required String firstName,
    required String lastName,
    required String password,
    String? email,
  }) async {
    await _datasource.signup(
      phoneNumber: phoneNumber,
      firstName: firstName,
      lastName: lastName,
      password: password,
      email: email,
    );
  }

  @override
  Future<void> requestOtp({required String phoneNumber}) async {
    await _datasource.requestOtp(phoneNumber: phoneNumber);
  }

  @override
  Future<(AuthTokenEntity, UserEntity)?> verifyOtp({
    required String phoneNumber,
    required String otpCode,
    UserRole? role,
  }) async {
    final model = await _datasource.verifyOtp(
      phoneNumber: phoneNumber,
      otpCode: otpCode,
      role: role?.name,
    );
    return (
      model.toTokenEntity() as AuthTokenEntity,
      model.toUserEntity() as UserEntity
    );
  }

  @override
  Future<AuthTokenEntity?> refreshToken({required String refreshToken}) async {
    return null; // Handled by AuthInterceptor when real network layer is active
  }

  @override
  Future<void> logout() async {
    await _datasource.logout();
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    try {
      final model = await _datasource.getProfile();
      return model.toEntity();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _datasource.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
