/// Base class for all application-layer exceptions in Track_me.
/// Features catch [AppException] subtypes rather than raw [DioException].
sealed class AppException implements Exception {
  const AppException({required this.message, this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// HTTP / network failures
class NetworkException extends AppException {
  const NetworkException({required super.message, super.code, this.statusCode});
  final int? statusCode;
}

/// 401 Unauthorized — token expired or invalid
class UnauthorizedException extends AppException {
  const UnauthorizedException({super.message = 'Session expired. Please log in again.', super.code = '401'});
}

/// 403 Forbidden — insufficient permissions
class ForbiddenException extends AppException {
  const ForbiddenException({super.message = 'You do not have permission to perform this action.', super.code = '403'});
}

/// 404 Not Found
class NotFoundException extends AppException {
  const NotFoundException({required super.message, super.code = '404'});
}

/// 422 Validation errors from backend
class ValidationException extends AppException {
  const ValidationException({required super.message, this.fieldErrors, super.code = '422'});
  final Map<String, String>? fieldErrors;
}

/// 500 / backend crash
class ServerException extends AppException {
  const ServerException({super.message = 'A server error occurred. Please try again.', super.code = '500'});
}

/// Device has no internet connectivity
class NoInternetException extends AppException {
  const NoInternetException({super.message = 'No internet connection. Please check your network.', super.code = 'NO_INTERNET'});
}

/// Business rule violations on the client side
class BusinessException extends AppException {
  const BusinessException({required super.message, super.code});
}

/// OTP-specific error
class OtpException extends AppException {
  const OtpException({required super.message, super.code = 'OTP_ERROR'});
}

/// Unknown / unclassified error
class UnknownException extends AppException {
  const UnknownException({super.message = 'An unexpected error occurred.', super.code = 'UNKNOWN'});
}
