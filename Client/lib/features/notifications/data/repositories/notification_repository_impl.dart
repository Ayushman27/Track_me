import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_datasource.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(ref.watch(notificationRemoteDatasourceProvider));
});

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDatasource _datasource;

  NotificationRepositoryImpl(this._datasource);

  @override
  Future<List<NotificationEntity>> getNotifications() async {
    final models = await _datasource.getNotifications();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<void> markAsRead(String id) async {
    await _datasource.markAsRead(id);
  }

  @override
  Future<void> markAsUnread(String id) async {
    await _datasource.markAsUnread(id);
  }

  @override
  Future<void> markAllAsRead() async {
    await _datasource.markAllAsRead();
  }

  @override
  Future<void> deleteNotification(String id) async {
    await _datasource.deleteNotification(id);
  }

  @override
  Future<void> registerFcmToken(String token) async {
    await _datasource.registerFcmToken(token);
  }
}
