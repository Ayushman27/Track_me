import '../repositories/auth_repository.dart';

class SignupUseCase {
  const SignupUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> call({
    required String phoneNumber,
    required String firstName,
    required String lastName,
    required String password,
    String? email,
  }) async {
    await _repository.signup(
      phoneNumber: phoneNumber,
      firstName: firstName,
      lastName: lastName,
      password: password,
      email: email,
    );
  }
}
