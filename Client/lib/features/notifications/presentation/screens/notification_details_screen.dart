import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/notification_entity.dart';
import '../providers/notifications_provider.dart';
import '../../../../core/localization/language_provider.dart';

class NotificationDetailsScreen extends ConsumerWidget {
  final NotificationEntity notification;
  const NotificationDetailsScreen({super.key, required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Watch the specific notification to update UI when toggled
    final currentNotification = ref.watch(notificationsProvider)
        .firstWhere((n) => n.id == notification.id, orElse: () => notification);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('notification_details_title')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              if (currentNotification.isRead) {
                ref.read(notificationsProvider.notifier).markAsUnread(currentNotification.id);
              } else {
                ref.read(notificationsProvider.notifier).markAsRead(currentNotification.id);
              }
            },
            icon: Icon(
              currentNotification.isRead ? Icons.mark_as_unread_rounded : Icons.mark_email_read_rounded,
              color: AppColors.primary,
            ),
            tooltip: currentNotification.isRead ? langNotifier.translate('mark_unread_btn') : langNotifier.translate('mark_read_btn'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: currentNotification.category.color.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(currentNotification.category.icon, color: currentNotification.category.color, size: 32),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    langNotifier.translate(currentNotification.category.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                    style: TextStyle(
                      color: currentNotification.category.color,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentNotification.title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    DateFormat('EEEE, MMM dd, yyyy • hh:mm a').format(currentNotification.timestamp),
                    style: AppTextStyles.caption.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 16),
              child: Text(
                langNotifier.translate('description_caps'),
                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 10),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
              ),
              child: Text(
                currentNotification.description,
                style: AppTextStyles.bodySmall.copyWith(height: 1.6, fontSize: 14),
              ),
            ),
            const SizedBox(height: 32),
            _buildInfoRow(
              langNotifier.translate('status_label'), 
              currentNotification.isRead ? langNotifier.translate('status_read') : langNotifier.translate('status_unread'), 
              currentNotification.isRead ? AppColors.success : AppColors.warning, 
              isDark
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (currentNotification.isRead) {
                    ref.read(notificationsProvider.notifier).markAsUnread(currentNotification.id);
                  } else {
                    ref.read(notificationsProvider.notifier).markAsRead(currentNotification.id);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: currentNotification.isRead ? AppColors.warning.withValues(alpha: 0.1) : AppColors.primary,
                  foregroundColor: currentNotification.isRead ? AppColors.warning : Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  currentNotification.isRead ? langNotifier.translate('mark_unread_btn') : langNotifier.translate('mark_read_btn'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, Color valueColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.labelSmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500)),
          Text(value, style: AppTextStyles.labelSmall.copyWith(color: valueColor, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
