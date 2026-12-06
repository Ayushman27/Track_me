import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/models/auth_state.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../dashboard/presentation/providers/settings_provider.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, List<NotificationEntity>>((ref) {
  final authState = ref.watch(authStateProvider);
  final repository = ref.watch(notificationRepositoryProvider);
  return NotificationsNotifier(ref, authState, repository);
});

class NotificationsNotifier extends StateNotifier<List<NotificationEntity>> {
  NotificationsNotifier(this._ref, this._authState, this._repository) : super([]) {
    if (_authState.isAuthenticated) {
      fetchNotifications();
    }
  }

  final Ref _ref;
  final AuthState _authState;
  final NotificationRepository _repository;

  Future<void> fetchNotifications() async {
    if (!_authState.isAuthenticated) return;
    
    try {
      final notifications = await _repository.getNotifications();
      if (mounted) {
        state = notifications;
      }
    } catch (e) {
      // Keep existing state on error to avoid flickering to empty
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _repository.markAsRead(id);
      if (mounted) {
        state = [
          for (final n in state)
            if (n.id == id) n.copyWith(isRead: true) else n,
        ];
        _ref.invalidate(employeeDashboardProvider);
        _ref.invalidate(adminDashboardProvider);
      }
    } catch (e) {
      // Optional: show error toast
    }
  }

  Future<void> markAsUnread(String id) async {
    try {
      await _repository.markAsUnread(id);
      if (mounted) {
        state = [
          for (final n in state)
            if (n.id == id) n.copyWith(isRead: false) else n,
        ];
        _ref.invalidate(employeeDashboardProvider);
        _ref.invalidate(adminDashboardProvider);
      }
    } catch (e) {
      // Optional: show error toast
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _repository.markAllAsRead();
      if (mounted) {
        state = [
          for (final n in state) n.copyWith(isRead: true),
        ];
        _ref.invalidate(employeeDashboardProvider);
        _ref.invalidate(adminDashboardProvider);
      }
    } catch (e) {
      // Optional: show error toast
    }
  }

  Future<void> deleteNotification(String id) async {
    try {
      await _repository.deleteNotification(id);
      if (mounted) {
        state = state.where((n) => n.id != id).toList();
        _ref.invalidate(employeeDashboardProvider);
        _ref.invalidate(adminDashboardProvider);
      }
    } catch (e) {
      // Optional: show error toast
    }
  }

  Future<void> clearAll() async {
    // Clear local state if backend doesn't support bulk delete
    // For now, we'll just refresh
    await fetchNotifications();
  }

  // Notification Event Engine
  // Now simply refreshes from the backend to get the server-generated notification
  void triggerEvent(NotificationEvent event, {String? customTitle, String? customDescription}) {
    final settings = _ref.read(notificationSettingsProvider);
    
    // Determine category from event for settings check
    final category = _getCategoryForEvent(event);
    
    bool isEnabled = true;
    switch (category) {
      case NotificationCategory.attendance:
        isEnabled = settings.attendanceNotifications;
        break;
      case NotificationCategory.tasks:
        isEnabled = settings.taskNotifications;
        break;
      case NotificationCategory.reports:
        isEnabled = settings.reportNotifications;
        break;
      case NotificationCategory.system:
        isEnabled = settings.systemNotifications;
        break;
      default:
        isEnabled = true;
    }

    if (!isEnabled || !settings.pushNotificationsEnabled) return;

    // Small delay to ensure backend has finished processing the business event
    Future.delayed(const Duration(milliseconds: 800), () => fetchNotifications());
  }

  NotificationCategory _getCategoryForEvent(NotificationEvent event) {
    switch (event) {
      case NotificationEvent.checkIn:
      case NotificationEvent.checkOut:
      case NotificationEvent.lateCheckIn:
      case NotificationEvent.outsideOffice:
        return NotificationCategory.attendance;
      case NotificationEvent.taskAssigned:
      case NotificationEvent.taskCompleted:
      case NotificationEvent.taskStarted:
      case NotificationEvent.taskUpdated:
      case NotificationEvent.taskOverdue:
      case NotificationEvent.taskDeadlineApproaching:
        return NotificationCategory.tasks;
      case NotificationEvent.reportSubmitted:
      case NotificationEvent.reportApproved:
      case NotificationEvent.reportRejected:
        return NotificationCategory.reports;
      case NotificationEvent.maintenance:
      case NotificationEvent.passwordChanged:
      case NotificationEvent.gpsDisabled:
        return NotificationCategory.system;
      default:
        return NotificationCategory.general;
    }
  }
}

enum NotificationEvent {
  loginSuccess,
  passwordChanged,
  profileUpdated,
  checkIn,
  checkOut,
  lateCheckIn,
  attendanceCorrection,
  gpsDisabled,
  outsideOffice,
  taskAssigned,
  taskUpdated,
  taskStarted,
  taskCompleted,
  taskOverdue,
  taskDeadlineApproaching,
  draftSaved,
  reportSubmitted,
  reportApproved,
  reportRejected,
  employeeAdded,
  employeeUpdated,
  employeeStatusChanged,
  systemMessage,
  maintenance,
  organizationAnnouncement,
}

final notificationSearchProvider = StateProvider<String>((ref) => '');
final notificationFilterProvider = StateProvider<NotificationCategory?>((ref) => null);

final filteredNotificationsProvider = Provider<List<NotificationEntity>>((ref) {
  final allNotifications = ref.watch(notificationsProvider);
  final search = ref.watch(notificationSearchProvider).toLowerCase();
  final filter = ref.watch(notificationFilterProvider);
  
  return allNotifications.where((n) {
    final matchesSearch = n.title.toLowerCase().contains(search) || 
                         n.description.toLowerCase().contains(search);
    final matchesFilter = filter == null || n.category == filter;
    return matchesSearch && matchesFilter;
  }).toList()
    ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final filtered = ref.watch(filteredNotificationsProvider);
  return filtered.where((n) => !n.isRead).length;
});
