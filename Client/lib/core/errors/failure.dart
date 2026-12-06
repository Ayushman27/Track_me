import 'app_exception.dart';

/// Failure is the domain-layer representation of an error.
/// Use-cases return [Failure] — never [AppException] — to keep domain pure.
sealed class Failure {
  const Failure({required this.message, this.code});

  final String message;
  final String? code;

  /// Convenience factory: convert [AppException] → [Failure]
  static Failure fromException(AppException e) {
    return switch (e) {
      UnauthorizedException() => AuthFailure(message: e.message),
      ForbiddenException() => const AuthFailure(message: 'Access denied.'),
      NetworkException() => NetworkFailure(message: e.message),
      NoInternetException() => const NetworkFailure(message: 'No internet connection.'),
      ServerException() => ServerFailure(message: e.message),
      ValidationException() => ValidationFailure(message: e.message, fieldErrors: e.fieldErrors),
      OtpException() => OtpFailure(message: e.message),
      BusinessException() => BusinessFailure(message: e.message),
      _ => const UnknownFailure(),
    };
  }
}

class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.code = 'NETWORK'});
}

class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code = 'AUTH'});
}

class ServerFailure extends Failure {
  const ServerFailure({super.message = 'Server error occurred.', super.code = 'SERVER'});
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, this.fieldErrors, super.code = 'VALIDATION'});
  final Map<String, String>? fieldErrors;
}

class OtpFailure extends Failure {
  const OtpFailure({required super.message, super.code = 'OTP'});
}

class BusinessFailure extends Failure {
  const BusinessFailure({required super.message, super.code = 'BUSINESS'});
}

class UnknownFailure extends Failure {
  const UnknownFailure({super.message = 'An unexpected error occurred.', super.code = 'UNKNOWN'});
}
