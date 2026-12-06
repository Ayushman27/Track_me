import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import 'auth_interceptor.dart';
import 'logging_interceptor.dart';
import 'network_environment.dart';

/// Singleton Dio client exposed via Riverpod.
/// All features obtain HTTP access through this provider.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref);
});

class ApiClient {
  ApiClient(this._ref) {
    _init();
  }

  final Ref _ref;
  late final Dio _dio;

  Dio get dio => _dio;

  void _init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: NetworkEnvironment.baseUrl + AppConstants.apiVersion,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        sendTimeout: AppConstants.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'X-App-Version': AppConstants.appVersion,
        },
      ),
    );

    // Interceptors — order matters: logging wraps auth
    _dio.interceptors.addAll([
      AuthInterceptor(_ref, _dio),
      LoggingInterceptor(),
    ]);
  }
}
