import '../repositories/auth_repository.dart';

/// Logout use-case — clears session both locally and on the backend.
class LogoutUseCase {
  const LogoutUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() async {
    await _repository.logout();
  }
}
