import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/organization_settings.dart';
import '../../domain/entities/notification_settings.dart';
import 'package:latlong2/latlong.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../data/models/organization_settings_model.dart';
import '../../data/models/notification_settings_model.dart';

class OrganizationSettingsNotifier extends StateNotifier<OrganizationSettings> {
  final Ref _ref;

  OrganizationSettingsNotifier(this._ref) : super(_defaultSettings) {
    loadSettings();
  }

  static final _defaultSettings = OrganizationSettings(
    name: 'Humantech Solutions',
    address: 'Sector 21, Noida, Uttar Pradesh',
    coordinates: const LatLng(28.5700, 77.3200),
    geofenceRadius: 200,
    workingDays: [1, 2, 3, 4, 5],
    officeStartTime: '09:00',
    officeEndTime: '18:00',
    breakStartTime: '13:00',
    breakEndTime: '14:00',
    timeZone: 'IST',
    holidays: [],
  );

  Future<void> loadSettings() async {
    try {
      final repository = _ref.read(dashboardRepositoryProvider);
      final json = await repository.getSettings();
      state = OrganizationSettingsModel.fromJson(json);
      
      // Also update notification settings since they come from the same endpoint
      _ref.read(notificationSettingsProvider.notifier).updateFromBackend(json);
    } catch (e) {
      print('Failed to load settings: $e');
    }
  }

  Future<void> updateSettings(OrganizationSettings settings) async {
    try {
      state = settings;
      final repository = _ref.read(dashboardRepositoryProvider);
      final model = OrganizationSettingsModel(
        name: settings.name,
        address: settings.address,
        coordinates: settings.coordinates,
        geofenceRadius: settings.geofenceRadius,
        workingDays: settings.workingDays,
        officeStartTime: settings.officeStartTime,
        officeEndTime: settings.officeEndTime,
        breakStartTime: settings.breakStartTime,
        breakEndTime: settings.breakEndTime,
        timeZone: settings.timeZone,
        holidays: settings.holidays,
      );
      await repository.updateSettings(model.toJson());
    } catch (e) {
      print('Failed to update settings: $e');
    }
  }
}

final organizationSettingsProvider = StateNotifierProvider<OrganizationSettingsNotifier, OrganizationSettings>((ref) {
  return OrganizationSettingsNotifier(ref);
});

class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  final Ref _ref;

  NotificationSettingsNotifier(this._ref) : super(_defaultSettings);

  static final _defaultSettings = NotificationSettings(
    attendanceNotifications: true,
    taskNotifications: true,
    reportNotifications: true,
    systemNotifications: true,
    pushNotificationsEnabled: true,
  );

  void updateFromBackend(Map<String, dynamic> json) {
    state = NotificationSettingsModel.fromJson(json);
  }

  Future<void> updateSettings(NotificationSettings settings) async {
    try {
      state = settings;
      final repository = _ref.read(dashboardRepositoryProvider);
      final model = NotificationSettingsModel(
        attendanceNotifications: settings.attendanceNotifications,
        taskNotifications: settings.taskNotifications,
        reportNotifications: settings.reportNotifications,
        systemNotifications: settings.systemNotifications,
        pushNotificationsEnabled: settings.pushNotificationsEnabled,
      );
      await repository.updateSettings(model.toJson());
    } catch (e) {
      print('Failed to update notification settings: $e');
    }
  }
  
  void toggleAttendance(bool value) => updateSettings(state.copyWith(attendanceNotifications: value));
  void toggleTasks(bool value) => updateSettings(state.copyWith(taskNotifications: value));
  void toggleReports(bool value) => updateSettings(state.copyWith(reportNotifications: value));
  void toggleSystem(bool value) => updateSettings(state.copyWith(systemNotifications: value));
  void togglePush(bool value) => updateSettings(state.copyWith(pushNotificationsEnabled: value));
}

final notificationSettingsProvider = StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>((ref) {
  return NotificationSettingsNotifier(ref);
});
