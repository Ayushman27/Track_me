import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import 'dart:convert';
import 'package:track_me/features/dashboard/data/models/task_model.dart';
import 'package:track_me/core/network/api_client.dart';
import 'package:track_me/core/constants/api_endpoints.dart';
import 'package:track_me/shared/providers/auth_state_provider.dart';
import 'package:track_me/shared/enums/user_role.dart';
import 'package:track_me/features/notifications/presentation/providers/notifications_provider.dart';

import 'package:track_me/features/dashboard/presentation/providers/attendance_provider.dart';
import 'package:track_me/features/dashboard/presentation/providers/dashboard_provider.dart';

import 'package:track_me/features/dashboard/presentation/providers/analytics_provider.dart';

class TaskNotifier extends StateNotifier<List<TaskModel>> {
  TaskNotifier(this.dio, this.role, this.userId, this.isAuthenticated, this.ref)
      : super([]) {
    if (isAuthenticated) {
      fetchTasks();
    }
  }

  final Dio dio;
  final UserRole? role;
  final String? userId;
  final bool isAuthenticated;
  final Ref ref;

  Future<void> fetchTasks() async {
    if (!isAuthenticated) return;
    try {
      final endpoint = (role == UserRole.admin)
          ? ApiEndpoints.adminTasks
          : ApiEndpoints.employeeTasks;
      final response = await dio.get(endpoint);
      final rawData = response.data['data'];
      final List data = (rawData is List) ? rawData : (rawData?['tasks'] ?? []);

      final fetched = data.map((e) => TaskModel.fromJson(e)).toList();
      state = fetched;
    } catch (e) {
      print('Failed to fetch tasks: $e');
    }
  }

  Future<void> addTask(TaskModel task) async {
    try {
      final endpoint = (role == UserRole.admin)
          ? ApiEndpoints.adminTasks
          : ApiEndpoints.employeeTasks;

      final assignedToId =
          (task.assignedTo == 'Unknown' || task.assignedTo.isEmpty)
              ? userId
              : task.assignedTo;

      final response = await dio.post(endpoint, data: {
        'title': task.title,
        'description': task.description,
        'priority': task.toJson()['priority'],
        'assignedToId': assignedToId,
        'dueDate': task.dueDate.toUtc().toIso8601String(),
        if (task.locationName != null && task.locationName!.isNotEmpty)
          'locationName': task.locationName,
        if (task.locationLink != null && task.locationLink!.isNotEmpty)
          'locationLink': task.locationLink,
      });

      if (response.statusCode == 201 || response.statusCode == 200) {
        await fetchTasks();
        ref.invalidate(employeeDashboardProvider);
        ref.invalidate(adminDashboardProvider);
        ref.invalidate(productivityProvider);
        ref.invalidate(adminAnalyticsProvider);
      } else {
        throw Exception('Failed to add task');
      }

      // Trigger Notifications
      // This will refresh notifications from the backend for the current user
      ref
          .read(notificationsProvider.notifier)
          .triggerEvent(NotificationEvent.taskAssigned);
    } catch (e) {
      print('Failed to add task: $e');
      // Local addition for simulation if API fails
      final newTask = task.copyWith(
        lastUpdated: DateTime.now(),
      );
      state = [newTask, ...state];

      ref.read(notificationsProvider.notifier).triggerEvent(
            NotificationEvent.taskAssigned,
            customTitle: 'New Task Assigned (Local): ${task.title}',
            customDescription:
                'A new task "${task.title}" has been assigned to you. (Sync pending)',
          );
    }
  }

  Future<void> updateTaskStatus(String id, TaskStatus status) async {
    try {
      String statusStr;
      switch (status) {
        case TaskStatus.completed:
          statusStr = 'COMPLETED';
          break;
        case TaskStatus.inProgress:
          statusStr = 'IN_PROGRESS';
          break;
        case TaskStatus.rejected:
          statusStr = 'REJECTED';
          break;
        case TaskStatus.approved:
          statusStr = 'APPROVED';
          break;
        default:
          statusStr = 'PENDING';
          break;
      }

      final endpoint = (role == UserRole.admin)
          ? '${ApiEndpoints.adminTasks}/$id/status'
          : ApiEndpoints.employeeTaskStatus(id);

      if (role == UserRole.employee || role == UserRole.manager) {
        await dio.patch(endpoint, data: {'status': statusStr});
      } else {
        await dio
            .put('${ApiEndpoints.adminTasks}/$id', data: {'status': statusStr});
      }
      await fetchTasks();
      ref.invalidate(attendanceDataProvider);
      ref.invalidate(employeeDashboardProvider);
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(productivityProvider);
      ref.invalidate(adminAnalyticsProvider);

      // Trigger Notification
      if (status == TaskStatus.completed) {
        ref
            .read(notificationsProvider.notifier)
            .triggerEvent(NotificationEvent.taskCompleted);
      } else if (status == TaskStatus.inProgress) {
        ref
            .read(notificationsProvider.notifier)
            .triggerEvent(NotificationEvent.taskStarted);
      }
    } catch (e) {
      print('Failed to update task status: $e');
      rethrow;
    }
  }

  void updateTaskProgress(String id, double progress) {
    state = [
      for (final task in state)
        if (task.id == id)
          task.copyWith(
            progress: progress,
            lastUpdated: DateTime.now(),
            status: progress == 1.0
                ? TaskStatus.completed
                : (progress > 0 ? TaskStatus.inProgress : TaskStatus.pending),
          )
        else
          task,
    ];
    ref.invalidate(attendanceDataProvider);
    ref.invalidate(employeeDashboardProvider);
    ref.invalidate(adminDashboardProvider);
  }

  Future<void> deleteTask(String id) async {
    try {
      final endpoint = (role == UserRole.admin)
          ? '${ApiEndpoints.adminTasks}/$id'
          : '${ApiEndpoints.employeeTasks}/$id';

      await dio.delete(endpoint);
      await fetchTasks();
      ref.invalidate(employeeDashboardProvider);
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(productivityProvider);
      ref.invalidate(adminAnalyticsProvider);
    } catch (e) {
      print('Failed to delete task: $e');
      state = state.where((task) => task.id != id).toList();
    }
  }

  Future<void> uploadTaskAttachment(String id, File file) async {
    final fileName = file.path.split(RegExp(r'[/\\]')).last;
    String? uploadedUrl;

    try {
      final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
      String mimeSubtype = 'jpeg';
      if (ext == 'png') mimeSubtype = 'png';
      if (ext == 'webp') mimeSubtype = 'webp';

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName,
          contentType: DioMediaType('image', mimeSubtype),
        ),
      });

      final uploadResponse = await dio.post(ApiEndpoints.upload, data: formData);
      if (uploadResponse.statusCode == 201 || uploadResponse.statusCode == 200) {
        dynamic rawData = uploadResponse.data;
        if (rawData is String) {
          try {
            rawData = jsonDecode(rawData);
          } catch (_) {}
        }

        if (rawData is Map) {
          final dataObj = rawData['data'] ?? rawData;
          if (dataObj is Map) {
            uploadedUrl = (dataObj['url'] ?? dataObj['fileUrl'] ?? dataObj['secure_url'])?.toString();
          } else if (dataObj is List && dataObj.isNotEmpty) {
            final first = dataObj.first;
            if (first is Map) {
              uploadedUrl = (first['url'] ?? first['fileUrl'] ?? first['secure_url'])?.toString();
            } else if (first is String) {
              uploadedUrl = first;
            }
          } else if (dataObj is String) {
            uploadedUrl = dataObj;
          }
        } else if (rawData is List && rawData.isNotEmpty) {
          final first = rawData.first;
          if (first is Map) {
            uploadedUrl = (first['url'] ?? first['fileUrl'] ?? first['secure_url'])?.toString();
          } else if (first is String) {
            uploadedUrl = first;
          }
        } else if (rawData is String) {
          uploadedUrl = rawData;
        }
      }
    } catch (e) {
      print('Network upload warning: $e');
    }

    uploadedUrl ??= file.path;

    try {
      final endpoint = (role == UserRole.admin)
          ? '${ApiEndpoints.adminTasks}/$id/attachments'
          : '${ApiEndpoints.employeeTasks}/$id/attachments';

      await dio.post(endpoint, data: {
        'fileUrl': uploadedUrl,
        'fileName': fileName,
      });
    } catch (_) {}

    final finalUrl = uploadedUrl;
    state = [
      for (final t in state)
        if (t.id == id)
          t.copyWith(attachments: [...t.attachments.where((a) => a != finalUrl), finalUrl])
        else
          t,
    ];
  }
}

final taskProvider =
    StateNotifierProvider<TaskNotifier, List<TaskModel>>((ref) {
  final dio = ref.watch(apiClientProvider).dio;
  final authState = ref.watch(authStateProvider);
  return TaskNotifier(
      dio, authState.role, authState.userId, authState.isAuthenticated, ref);
});

final pendingTasksCountProvider = Provider<int>((ref) {
  return ref
      .watch(taskProvider)
      .where((t) => t.effectiveStatus != TaskStatus.completed)
      .length;
});

final employeeTasksProvider =
    Provider.family<List<TaskModel>, String>((ref, employeeId) {
  return ref
      .watch(taskProvider)
      .where((t) => t.assignedTo == employeeId)
      .toList();
});

final employeeTaskStatsProvider =
    Provider.family<Map<String, dynamic>, String>((ref, employeeId) {
  final tasks = ref.watch(employeeTasksProvider(employeeId));
  final completed = tasks.where((t) => t.status == TaskStatus.completed).length;
  final pending = tasks.where((t) => t.status == TaskStatus.pending).length;
  final inProgress =
      tasks.where((t) => t.status == TaskStatus.inProgress).length;
  final overdue = tasks.where((t) => t.isOverdue).length;

  double avgProgress = 0;
  if (tasks.isNotEmpty) {
    avgProgress = tasks.fold(0.0, (sum, t) => sum + t.progress) / tasks.length;
  }

  return {
    'total': tasks.length,
    'completed': completed,
    'pending': pending,
    'inProgress': inProgress,
    'overdue': overdue,
    'avgProgress': avgProgress,
  };
});
