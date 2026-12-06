import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/task_provider.dart';
import '../providers/attendance_controller.dart';
import '../../data/models/task_model.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class TaskDetailsScreen extends ConsumerStatefulWidget {
  final String taskId;
  const TaskDetailsScreen({super.key, required this.taskId});

  @override
  ConsumerState<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends ConsumerState<TaskDetailsScreen> {
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _checkLostImage();
  }

  Future<void> _checkLostImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final LostDataResponse response = await picker.retrieveLostData();
      if (response.isEmpty) return;
      if (response.file != null) {
        setState(() => _isUploading = true);
        await ref
            .read(taskProvider.notifier)
            .uploadTaskAttachment(widget.taskId, File(response.file!.path));
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _showImageSourcePicker(LanguageNotifier langNotifier) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.surfaceDark
          : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              langNotifier.translate('select_attachment_source'),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: AppColors.primary),
              title: Text(langNotifier.translate('take_live_photo'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppColors.info),
              title: Text(langNotifier.translate('choose_from_gallery'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      _pickImage(source, langNotifier);
    }
  }

  Future<void> _pickImage(
      ImageSource source, LanguageNotifier langNotifier) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      if (image != null) {
        setState(() => _isUploading = true);
        try {
          await ref
              .read(taskProvider.notifier)
              .uploadTaskAttachment(widget.taskId, File(image.path));
          if (mounted) {
            showDialog(
              context: context,
              builder: (dialogContext) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Row(
                  children: [
                    const Icon(Icons.check_circle_outline,
                        color: AppColors.success),
                    const SizedBox(width: 8),
                    Text(langNotifier.translate('success'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
                content:
                    Text(langNotifier.translate('attachment_uploaded_success')),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(langNotifier.translate('ok_caps'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            String errorMessage = langNotifier.translate('failed_upload_image');
            if (e is DioException) {
              final resData = e.response?.data;
              if (resData is Map) {
                errorMessage =
                    resData['message']?.toString() ?? e.message ?? e.toString();
              } else if (resData is String && resData.isNotEmpty) {
                errorMessage = resData;
              } else {
                errorMessage = e.message ?? e.toString();
              }
            } else {
              errorMessage = e.toString();
            }

            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error),
                    const SizedBox(width: 8),
                    Text(langNotifier.translate('upload_failed'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
                content: Text(errorMessage),
                actions: [
                  TextButton(
                    onPressed: () => context.pop(),
                    child: Text(langNotifier.translate('ok_caps'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }
        } finally {
          if (mounted) setState(() => _isUploading = false);
        }
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(langNotifier
                .translate('could_not_access_image_source')
                .replaceAll('{error}', err.toString())),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _viewFullImage(String imageUrl, LanguageNotifier langNotifier) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: Image.network(
                imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(langNotifier.translate('failed_load_full_image'),
                      style: const TextStyle(color: Colors.white)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 40, right: 20),
              child: IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog(BuildContext context, TaskStatus newStatus, LanguageNotifier langNotifier) {
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: AppColors.success),
            const SizedBox(width: 8),
            Text(langNotifier.translate('success'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Text(langNotifier.translate('task_status_updated_success').replaceAll('{status}', langNotifier.translate(newStatus.label.toLowerCase().replaceAll(' ', '_')))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(langNotifier.translate('ok_caps'), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleStatusUpdate(BuildContext context, TaskModel task,
      TaskStatus newStatus, LanguageNotifier langNotifier) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AppLoadingIndicator(size: 80),
    );

    try {
      await ref
          .read(taskProvider.notifier)
          .updateTaskStatus(task.id, newStatus);
      if (context.mounted) {
        Navigator.pop(context);
        
        if (newStatus == TaskStatus.completed) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Center(
                child: Lottie.asset(
                  'assets/Success Check Animation.json',
                  repeat: false,
                  errorBuilder: (ctx, error, stackTrace) {
                    Future.microtask(() {
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                        _showSuccessDialog(context, newStatus, langNotifier);
                      }
                    });
                    return const SizedBox();
                  },
                  onLoaded: (composition) {
                    Future.delayed(composition.duration, () {
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                        _showSuccessDialog(context, newStatus, langNotifier);
                      }
                    });
                  },
                ),
              ),
            ),
          );
        } else {
          _showSuccessDialog(context, newStatus, langNotifier);
        }

        if (newStatus == TaskStatus.inProgress) {
          context.push(AppRoutes.taskProgress.replaceAll(':id', task.id));
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        String errorMessage =
            langNotifier.translate('failed_update_task_status');
        if (e is DioException) {
          final resData = e.response?.data;
          if (resData is Map) {
            errorMessage =
                resData['message']?.toString() ?? e.message ?? e.toString();
          } else if (resData is String && resData.isNotEmpty) {
            errorMessage = resData;
          } else {
            errorMessage = e.message ?? e.toString();
          }
        } else {
          errorMessage = e.toString();
        }

        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error),
                const SizedBox(width: 8),
                Text(langNotifier.translate('update_failed'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            content: Text(errorMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(langNotifier.translate('ok_caps'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final task = ref.watch(taskProvider).firstWhere(
          (t) => t.id == widget.taskId,
          orElse: () => throw Exception('Task not found'),
        );
    final langNotifier = ref.watch(languageProvider.notifier);
    final authRole = ref.watch(authStateProvider).role;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('task_workspace')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusHeader(task, isDark, langNotifier),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: AppTextStyles.headingMedium
                            .copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      _buildPriorityBadge(task.priority, langNotifier),
                    ],
                  ),
                ),
                _buildTypeBadge(task.type, langNotifier),
              ],
            ),
            const SizedBox(height: 32),
            _buildSectionTitle(
                langNotifier.translate('description_caps'), isDark),
            const SizedBox(height: 12),
            Text(
              task.description,
              style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
            ),
            const SizedBox(height: 32),
            _buildInfoGrid(task, isDark, langNotifier),
            const SizedBox(height: 32),
            if (task.remarks != null && task.remarks!.isNotEmpty) ...[
              _buildSectionTitle(
                  langNotifier.translate('remarks_caps'), isDark),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceVariantDark.withValues(alpha: 0.5)
                      : AppColors.grey50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.divider),
                ),
                child: Text(
                  task.remarks!,
                  style: AppTextStyles.bodySmall
                      .copyWith(fontStyle: FontStyle.italic),
                ),
              ),
              const SizedBox(height: 32),
            ],
            _buildSectionTitle(
                langNotifier.translate('attachments_caps'), isDark),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _isUploading
                  ? null
                  : (authRole == UserRole.admin
                      ? (task.attachments.isNotEmpty
                          ? () => _viewFullImage(
                              task.attachments.last, langNotifier)
                          : null)
                      : ((task.status == TaskStatus.completed ||
                              task.status == TaskStatus.approved ||
                              task.status == TaskStatus.rejected)
                          ? (task.attachments.isNotEmpty
                              ? () => _viewFullImage(
                                  task.attachments.last, langNotifier)
                              : null)
                          : (task.status == TaskStatus.pending
                              ? () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(langNotifier.translate(
                                          'please_accept_task_first')),
                                    ),
                                  );
                                }
                              : (task.attachments.isNotEmpty
                                  ? () => _viewFullImage(
                                      task.attachments.last, langNotifier)
                                  : () =>
                                      _showImageSourcePicker(langNotifier))))),
              child: _isUploading
                  ? Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color:
                            isDark ? AppColors.surfaceDark : AppColors.grey50,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.divider),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const AppLoadingIndicator(size: 60),
                          const SizedBox(height: 12),
                          Text(langNotifier.translate('uploading_attachment'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  : task.attachments.isNotEmpty
                      ? Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: Image.network(
                                task.attachments.last,
                                width: double.infinity,
                                height: 220,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    height: 220,
                                    color: isDark
                                        ? AppColors.surfaceDark
                                        : AppColors.grey100,
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.broken_image_rounded,
                                              size: 40, color: Colors.grey),
                                          const SizedBox(height: 8),
                                          Text(langNotifier
                                              .translate('failed_load_image')),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (authRole != UserRole.admin &&
                                task.status != TaskStatus.completed &&
                                task.status != TaskStatus.approved &&
                                task.status != TaskStatus.rejected)
                              Positioned(
                                bottom: 12,
                                right: 12,
                                child: GestureDetector(
                                  onTap: () =>
                                      _showImageSourcePicker(langNotifier),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.75),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.camera_alt,
                                            color: Colors.white, size: 16),
                                        const SizedBox(width: 6),
                                        Text(
                                          langNotifier
                                              .translate('add_update_photo'),
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : _buildPlaceholderBox(
                          Icons.camera_alt_outlined,
                          (authRole == UserRole.admin ||
                                  task.status == TaskStatus.completed ||
                                  task.status == TaskStatus.approved ||
                                  task.status == TaskStatus.rejected)
                              ? langNotifier.translate('no_photo_attached')
                              : (task.status == TaskStatus.pending
                                  ? langNotifier.translate(
                                      'accept_task_to_take_live_image')
                                  : langNotifier
                                      .translate('tap_to_attach_photo')),
                          isDark,
                        ),
            ),
            const SizedBox(height: 32),
            _buildSectionTitle(langNotifier.translate('activity_log'), isDark),
            const SizedBox(height: 16),
            Column(
              children: [
                _buildPlaceholderBox(
                  Icons.history_rounded,
                  langNotifier.translate('task_created_on').replaceAll('{date}',
                      DateFormat('MMM d, yyyy').format(task.assignedDate)),
                  isDark,
                ),
                if (task.status != TaskStatus.pending &&
                    task.status != TaskStatus.rejected) ...[
                  const SizedBox(height: 12),
                  _buildPlaceholderBox(
                    Icons.play_circle_outline_rounded,
                    langNotifier.translate('started_work_on').replaceAll(
                        '{date}',
                        DateFormat('MMM d, hh:mm a').format(
                            task.assignedDate.add(const Duration(hours: 1)))),
                    isDark,
                  ),
                ],
                if (task.status == TaskStatus.completed ||
                    task.status == TaskStatus.approved) ...[
                  const SizedBox(height: 12),
                  _buildPlaceholderBox(
                    Icons.check_circle_outline_rounded,
                    langNotifier.translate('completed_on').replaceAll(
                        '{date}',
                        DateFormat('MMM d, hh:mm a')
                            .format(task.completedDate ?? DateTime.now())),
                    isDark,
                  ),
                ],
                if (task.status == TaskStatus.rejected) ...[
                  const SizedBox(height: 12),
                  _buildPlaceholderBox(
                    Icons.cancel_rounded,
                    langNotifier.translate('rejected_on').replaceAll('{date}',
                        DateFormat('MMM d, hh:mm a').format(task.lastUpdated)),
                    isDark,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 48),
            _buildActionButtons(context, task, isDark, langNotifier),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(
      TaskModel task, bool isDark, LanguageNotifier langNotifier) {
    final status = task.effectiveStatus;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: status.color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: status.color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(status.icon, color: status.color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  langNotifier
                      .translate(
                          status.label.toLowerCase().replaceAll(' ', '_'))
                      .toUpperCase(),
                  style: TextStyle(
                    color: status.color,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    fontSize: 12,
                  ),
                ),
                Text(
                  langNotifier.translate('last_updated').replaceAll('{date}',
                      DateFormat('MMM d, hh:mm a').format(task.lastUpdated)),
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          if (status == TaskStatus.inProgress || status == TaskStatus.overdue)
            Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: task.progress,
                  backgroundColor: status.color.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(status.color),
                  strokeWidth: 4,
                ),
                Text(
                  '${(task.progress * 100).toInt()}%',
                  style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: status.color),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPriorityBadge(
      TaskPriority priority, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: priority.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: priority.color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, color: priority.color, size: 12),
          const SizedBox(width: 6),
          Text(
            langNotifier.translate('priority_label').replaceAll('{priority}',
                langNotifier.translate(priority.label.toLowerCase())),
            style: TextStyle(
              color: priority.color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeBadge(TaskType type, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(type.icon, color: AppColors.primary, size: 18),
          const SizedBox(height: 4),
          Text(
            langNotifier
                .translate(type.label.toLowerCase().split(' ')[0])
                .toUpperCase(),
            style: const TextStyle(
                color: AppColors.primary,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: AppTextStyles.caption.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
        fontSize: 10,
        color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
      ),
    );
  }

  Widget _buildInfoGrid(
      TaskModel task, bool isDark, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          _buildInfoRow(
              langNotifier.translate('assigned_by'), task.assignedBy, isDark),
          const Divider(height: 32),
          _buildInfoRow(langNotifier.translate('assigned_to'),
              task.assignedToName ?? task.assignedTo, isDark),
          const Divider(height: 32),
          _buildInfoRow(
              langNotifier.translate('category'), task.category, isDark),
          const Divider(height: 32),
          _buildInfoRow(langNotifier.translate('due_date'),
              _formatDueDate(task.dueDate, langNotifier), isDark,
              isValueBold: true),
          const Divider(height: 32),
          _buildInfoRow(langNotifier.translate('created_on'),
              DateFormat('MMM d, yyyy').format(task.assignedDate), isDark),
        ],
      ),
    );
  }

  String _formatDueDate(DateTime date, LanguageNotifier langNotifier) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(date.year, date.month, date.day);

    if (due == today) return langNotifier.translate('due_today');
    if (due == today.add(const Duration(days: 1)))
      return langNotifier.translate('due_tomorrow');
    if (due.isBefore(today)) {
      final diff = today.difference(due).inDays;
      return langNotifier
          .translate('overdue_by_days')
          .replaceAll('{days}', diff.toString());
    }
    return DateFormat('MMM d, yyyy').format(date);
  }

  Widget _buildInfoRow(String label, String value, bool isDark,
      {bool isValueBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: AppTextStyles.bodySmall.copyWith(
                color:
                    isDark ? AppColors.textSecondaryDark : AppColors.grey500)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: isValueBold ? FontWeight.w900 : FontWeight.bold,
              color: (value.contains('Overdue') || value.contains('अतिदेय'))
                  ? AppColors.error
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholderBox(IconData icon, String text, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.grey50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        children: [
          Icon(icon,
              size: 24, color: isDark ? AppColors.grey700 : AppColors.grey300),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.caption.copyWith(
                  color: isDark ? AppColors.grey600 : AppColors.grey400),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, TaskModel task, bool isDark,
      LanguageNotifier langNotifier) {
    if (task.status == TaskStatus.completed ||
        task.status == TaskStatus.rejected ||
        task.status == TaskStatus.approved) {
      return const SizedBox.shrink();
    }

    final authRole = ref.watch(authStateProvider).role;
    if (authRole == UserRole.admin) {
      return const SizedBox.shrink();
    }
    final isClockedIn = authRole == UserRole.admin
        ? true
        : (ref.watch(attendanceControllerProvider).value?.isClockedIn ?? false);

    return Column(
      children: [
        Row(
          children: [
            if (task.status == TaskStatus.pending)
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _handleStatusUpdate(
                            context, task, TaskStatus.rejected, langNotifier),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 64),
                          side: const BorderSide(color: AppColors.error),
                          foregroundColor: AppColors.error,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                        child: Text(langNotifier.translate('reject_caps'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, letterSpacing: 1)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (!isClockedIn) {
                            showDialog(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                title: Row(
                                  children: [
                                    const Icon(Icons.warning_amber_rounded,
                                        color: Colors.orange),
                                    const SizedBox(width: 8),
                                    Text(
                                        langNotifier
                                            .translate('clock_in_required'),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18)),
                                  ],
                                ),
                                content: Text(langNotifier
                                    .translate('clock_in_required_desc')),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                    child: Text(
                                        langNotifier.translate('cancel_caps'),
                                        style: const TextStyle(
                                            color: Colors.grey,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(dialogContext);
                                      final authRole =
                                          ref.read(authStateProvider).role;
                                      final targetRoute =
                                          (authRole == UserRole.admin)
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.employeeDashboard;
                                      context.go(targetRoute);
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                    ),
                                    child: Text(
                                        langNotifier.translate('clock_in_caps'),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            );
                            return;
                          }

                          _handleStatusUpdate(context, task,
                              TaskStatus.inProgress, langNotifier);
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 64),
                          backgroundColor:
                              isDark ? AppColors.white : AppColors.black,
                          foregroundColor:
                              isDark ? AppColors.black : AppColors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                        child: Text(langNotifier.translate('accept_caps'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, letterSpacing: 1)),
                      ),
                    ),
                  ],
                ),
              )
            else if (task.status == TaskStatus.inProgress ||
                task.effectiveStatus == TaskStatus.overdue)
              Expanded(
                child: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        if (!isClockedIn) {
                          showDialog(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              title: Row(
                                children: [
                                  const Icon(Icons.warning_amber_rounded,
                                      color: Colors.orange),
                                  const SizedBox(width: 8),
                                  Text(
                                      langNotifier
                                          .translate('clock_in_required'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18)),
                                ],
                              ),
                              content: Text(langNotifier.translate(
                                  'clock_in_required_desc_activities')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: Text(
                                      langNotifier.translate('cancel_caps'),
                                      style: const TextStyle(
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold)),
                                ),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    final authRole =
                                        ref.read(authStateProvider).role;
                                    final targetRoute =
                                        (authRole == UserRole.admin)
                                            ? AppRoutes.adminDashboard
                                            : AppRoutes.employeeDashboard;
                                    context.go(targetRoute);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  child: Text(
                                      langNotifier.translate('clock_in_caps'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );
                          return;
                        }
                        context.push(
                            AppRoutes.taskProgress.replaceAll(':id', task.id));
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 64),
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text(
                          langNotifier.translate('update_progress_caps'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: Colors.white)),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (!isClockedIn) {
                          showDialog(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              title: Row(
                                children: [
                                  const Icon(Icons.warning_amber_rounded,
                                      color: Colors.orange),
                                  const SizedBox(width: 8),
                                  Text(
                                      langNotifier
                                          .translate('clock_in_required'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18)),
                                ],
                              ),
                              content: Text(langNotifier.translate(
                                  'clock_in_required_desc_activities')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: Text(
                                      langNotifier.translate('cancel_caps'),
                                      style: const TextStyle(
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold)),
                                ),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    final authRole =
                                        ref.read(authStateProvider).role;
                                    final targetRoute =
                                        (authRole == UserRole.admin)
                                            ? AppRoutes.adminDashboard
                                            : AppRoutes.employeeDashboard;
                                    context.go(targetRoute);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  child: Text(
                                      langNotifier.translate('clock_in_caps'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );
                          return;
                        }
                        if (task.attachments.isEmpty) {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              title: Row(
                                children: [
                                  const Icon(Icons.info_outline,
                                      color: AppColors.error),
                                  const SizedBox(width: 8),
                                  Text(
                                      langNotifier.translate('action_required'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18)),
                                ],
                              ),
                              content: Text(langNotifier
                                  .translate('capture_live_image_desc')),
                              actions: [
                                TextButton(
                                  onPressed: () => context.pop(),
                                  child: Text(langNotifier.translate('ok_caps'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );
                          return;
                        }
                        _handleStatusUpdate(
                            context, task, TaskStatus.completed, langNotifier);
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 64),
                        backgroundColor: AppColors.success,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text(langNotifier.translate('complete_task_caps'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: Colors.white)),
                    ),
                  ],
                ),
              )
          ],
        ),
      ],
    );
  }
}
