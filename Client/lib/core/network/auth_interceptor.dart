import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_endpoints.dart';
import '../storage/secure_storage_service.dart';
import '../constants/storage_keys.dart';
import '../../shared/providers/auth_state_provider.dart';

/// Auth interceptor — only activates when real backend is live.
/// During mock phase this interceptor is effectively bypassed because
/// no real HTTP requests are made.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._ref, this._dio);

  final Ref _ref;
  final Dio _dio;

  @override
  Future<void> onRequest(
      RequestOptions options,
      RequestInterceptorHandler handler,
      ) async {
    // Skip auth header for public endpoints
    if (_isPublicEndpoint(options.path)) {
      return handler.next(options);
    }

    final secureStorage = _ref.read(secureStorageServiceProvider);
    final token = await secureStorage.read(SecureStorageKeys.accessToken);

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err,
      ErrorInterceptorHandler handler,
      ) async {
    if (err.response?.statusCode == 401) {
      // Do NOT trigger logout if the 401 came from a login/auth endpoint itself.
      // Those 401s mean "wrong credentials", not "session expired".
      final isAuthEndpoint = _isPublicEndpoint(err.requestOptions.path);
      if (!isAuthEndpoint) {
        try {
          final authNotifier = _ref.read(authStateProvider.notifier);
          authNotifier.logout();
        } catch (e) {
          // Ignore logout errors during interceptor
        }
      }
    }
    return handler.next(err);
  }

  bool _isPublicEndpoint(String path) {
    return path.contains(ApiEndpoints.login) ||
        path.contains(ApiEndpoints.sendOtp) ||
        path.contains(ApiEndpoints.verifyOtp) ||
        path.contains(ApiEndpoints.refreshToken);
  }
}