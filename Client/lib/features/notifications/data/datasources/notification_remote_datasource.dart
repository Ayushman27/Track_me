import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../models/notification_model.dart';

final notificationRemoteDatasourceProvider = Provider<NotificationRemoteDatasource>((ref) {
  final authState = ref.watch(authStateProvider);
  return NotificationRemoteDatasource(
    ref.read(apiClientProvider).dio,
    authState.role ?? UserRole.employee,
  );
});

class NotificationRemoteDatasource {
  final Dio _dio;
  final UserRole _role;

  NotificationRemoteDatasource(this._dio, this._role);

  bool get _isAdmin => _role == UserRole.admin;

  String get _baseUrl => _isAdmin ? ApiEndpoints.adminNotifications : ApiEndpoints.employeeNotifications;

  Future<List<NotificationModel>> getNotifications() async {
    final response = await _dio.get(_baseUrl);
    final List<dynamic> data = response.data['data'];
    return data.map((json) => NotificationModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<void> markAsRead(String id) async {
    final url = _isAdmin ? ApiEndpoints.adminNotificationRead(id) : ApiEndpoints.employeeNotificationRead(id);
    await _dio.patch(url);
  }

  Future<void> markAsUnread(String id) async {
    final url = _isAdmin ? ApiEndpoints.adminNotificationUnread(id) : ApiEndpoints.employeeNotificationUnread(id);
    await _dio.patch(url);
  }

  Future<void> markAllAsRead() async {
    final url = _isAdmin ? ApiEndpoints.adminNotificationsReadAll : ApiEndpoints.employeeNotificationsReadAll;
    await _dio.patch(url);
  }

  Future<void> deleteNotification(String id) async {
    await _dio.delete('$_baseUrl/$id');
  }

  Future<void> registerFcmToken(String token) async {
    final url = _isAdmin ? ApiEndpoints.adminRegisterFcmToken : ApiEndpoints.employeeRegisterFcmToken;
    await _dio.post(url, data: {
      'deviceToken': token,
      'deviceInfo': 'Mobile Device',
    });
  }
}
