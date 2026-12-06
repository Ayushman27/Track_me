import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/auth_response_model.dart';

import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/constants/storage_keys.dart';

final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>((ref) {
  return AuthRemoteDatasource(
    ref.read(apiClientProvider).dio,
    ref.read(secureStorageServiceProvider),
  );
});

class AuthRemoteDatasource {
  const AuthRemoteDatasource(this._dio, this._storage);
  final Dio _dio;
  final SecureStorageService _storage;

  Future<AuthResponseModel> login({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.login,
        data: {'identifier': phoneNumber, 'password': password},
      );
      final responseData = response.data;
      final payload = responseData is Map && responseData.containsKey('data')
          ? responseData['data']
          : responseData;

      return AuthResponseModel.fromJson(payload as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  Future<void> signup({
    required String phoneNumber,
    required String firstName,
    required String lastName,
    required String password,
    String? email,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.signup,
        data: {
          'phoneNumber': phoneNumber,
          'firstName': firstName,
          'lastName': lastName,
          'password': password,
          if (email != null && email.isNotEmpty) 'email': email,
        },
      );
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  Future<void> requestOtp({required String phoneNumber}) async {
    try {
      await _dio.post(
        ApiEndpoints.sendOtp,
        data: {'phoneNumber': phoneNumber},
      );
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  Future<AuthResponseModel> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.verifyOtp,
        data: {'phoneNumber': phoneNumber, 'code': otpCode},
      );
      final responseData = response.data;
      final payload = responseData is Map && responseData.containsKey('data')
          ? responseData['data']
          : responseData;

      return AuthResponseModel.fromJson(payload as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _storage.read(SecureStorageKeys.refreshToken);
      if (refreshToken != null) {
        await _dio.post(ApiEndpoints.logout, data: {'refreshToken': refreshToken});
      } else {
        await _dio.post(ApiEndpoints.logout);
      }
    } catch (_) {
      // Best-effort — we always clear local session even if network fails
    }
  }

  Future<UserModel> getProfile() async {
    try {
      final response = await _dio.get(ApiEndpoints.profile);
      final responseData = response.data;
      final payload = responseData is Map && responseData.containsKey('data')
          ? responseData['data']
          : responseData;

      return UserModel.fromJson(payload as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.changePassword,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  Never _handleDioException(DioException e) {
    final statusCode = e.response?.statusCode;
    String? message;

    final data = e.response?.data;
    if (data is Map) {
      message = data['message']?.toString();
    } else if (data is String) {
      message = data;
    }

    throw switch (statusCode) {
      401 => UnauthorizedException(
          message: (message != null && message.toLowerCase().contains('invalid credentials'))
              ? 'Invalid credentials, please check again.'
              : (message ?? 'Invalid credentials, please check again.')),
      403 => const ForbiddenException(),
      404 => NotFoundException(message: message ?? 'Account not registered. Please check phone number or register.'),
      422 => ValidationException(message: message ?? 'Validation failed.'),
      500 => ServerException(message: message ?? 'A server error occurred. Please try again.'),
      _ when e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout
          => const NoInternetException(),
      _ => NetworkException(message: message ?? 'Network error.', statusCode: statusCode),
    };
  }
}
