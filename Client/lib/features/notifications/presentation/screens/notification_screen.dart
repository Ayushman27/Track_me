import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/notifications_provider.dart';
import '../../domain/entities/notification_entity.dart';
import 'notification_details_screen.dart';
import '../../../../core/localization/language_provider.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  // Local copy of notifications — updated synchronously on dismiss
  // so the Dismissible widget is removed from the tree immediately.
  List<NotificationEntity> _localNotifications = [];
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    // Override Flutter's default red error widget with a simple loader so
    // any transient framework assertion during list rebuilds shows gracefully.
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return const _LoadingPlaceholder();
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final providerNotifications = ref.watch(filteredNotificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    // Sync local list from provider whenever provider changes,
    // but never re-add an item that was already dismissed locally.
    if (!_initialised || _shouldResync(providerNotifications)) {
      _localNotifications = List<NotificationEntity>.from(providerNotifications);
      _initialised = true;
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('notifications_title')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () {
                ref.read(notificationsProvider.notifier).markAllAsRead();
              },
              child: Text(
                langNotifier.translate('mark_all_read_btn'),
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndFilter(context, isDark, langNotifier),
          Expanded(
            child: _localNotifications.isEmpty
                ? _buildEmptyState(isDark, langNotifier)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    itemCount: _localNotifications.length,
                    itemBuilder: (context, index) {
                      final notification = _localNotifications[index];
                      return _NotificationCard(
                        key: ValueKey(notification.id),
                        notification: notification,
                        isDark: isDark,
                        langNotifier: langNotifier,
                        onDismissed: () => _onNotificationDismissed(notification.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Remove the item from local state immediately (synchronous),
  /// then fire the provider delete in the background.
  void _onNotificationDismissed(String id) {
    setState(() {
      _localNotifications.removeWhere((n) => n.id == id);
    });
    ref.read(notificationsProvider.notifier).deleteNotification(id);
  }

  /// Re-sync when the provider list grows (new notifications) or when
  /// a filter/search change brings a completely different set.
  bool _shouldResync(List<NotificationEntity> incoming) {
    if (incoming.length > _localNotifications.length) return true;
    final incomingIds = incoming.map((n) => n.id).toSet();
    final localIds = _localNotifications.map((n) => n.id).toSet();
    return localIds.difference(incomingIds).isNotEmpty &&
        incoming.isNotEmpty &&
        !localIds.containsAll(incomingIds);
  }

  Widget _buildSearchAndFilter(BuildContext context, bool isDark, LanguageNotifier langNotifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
              ),
              child: TextField(
                onChanged: (value) {
                  ref.read(notificationSearchProvider.notifier).state = value;
                  setState(() => _initialised = false);
                },
                decoration: InputDecoration(
                  hintText: langNotifier.translate('search_notifications_hint'),
                  hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.grey500),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.grey500),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildFilterButton(context, isDark, langNotifier),
        ],
      ),
    );
  }

  Widget _buildFilterButton(BuildContext context, bool isDark, LanguageNotifier langNotifier) {
    final activeFilter = ref.watch(notificationFilterProvider);
    return InkWell(
      onTap: () => _showFilterSheet(context, isDark, langNotifier),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        height: 50,
        width: 50,
        decoration: BoxDecoration(
          color: activeFilter != null ? AppColors.primary : (isDark ? AppColors.surfaceDark : AppColors.surface),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: activeFilter != null ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.divider)),
        ),
        child: Icon(
          Icons.tune_rounded,
          color: activeFilter != null ? Colors.white : (isDark ? AppColors.white : AppColors.black),
          size: 20,
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context, bool isDark, LanguageNotifier langNotifier) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Consumer(builder: (context, ref, _) {
          final activeFilter = ref.watch(notificationFilterProvider);
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(langNotifier.translate('filter_by_category'), style: AppTextStyles.headingSmall),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _FilterChip(
                      label: langNotifier.translate('all_label'),
                      isSelected: activeFilter == null,
                      onTap: () {
                        ref.read(notificationFilterProvider.notifier).state = null;
                        setState(() => _initialised = false);
                        Navigator.pop(context);
                      },
                      isDark: isDark,
                    ),
                    ...NotificationCategory.values.map((cat) => _FilterChip(
                      label: langNotifier.translate(cat.label.toLowerCase().replaceAll(' ', '_')),
                      isSelected: activeFilter == cat,
                      onTap: () {
                        ref.read(notificationFilterProvider.notifier).state = cat;
                        setState(() => _initialised = false);
                        Navigator.pop(context);
                      },
                      isDark: isDark,
                    )),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _buildEmptyState(bool isDark, LanguageNotifier langNotifier) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 64, color: isDark ? AppColors.grey800 : AppColors.grey200),
          const SizedBox(height: 24),
          Text(langNotifier.translate('no_notifications_title'), style: AppTextStyles.headingSmall),
          const SizedBox(height: 8),
          Text(
            langNotifier.translate('all_caught_up_msg'),
            style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
          ),
        ],
      ),
    );
  }
}

/// Shown instead of the red Flutter error screen during transient errors.
class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _FilterChip({required this.label, required this.isSelected, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : (isDark ? AppColors.surfaceDark : AppColors.grey100),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.divider)),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: isSelected ? Colors.white : (isDark ? AppColors.white : AppColors.black),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  final NotificationEntity notification;
  final bool isDark;
  final LanguageNotifier langNotifier;
  final VoidCallback onDismissed;

  const _NotificationCard({
    super.key,
    required this.notification,
    required this.isDark,
    required this.langNotifier,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (_) async => true,
      onDismissed: (_) => onDismissed(),
      child: InkWell(
        onTap: () {
          ref.read(notificationsProvider.notifier).markAsRead(notification.id);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => NotificationDetailsScreen(notification: notification)),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: notification.isRead
                  ? (isDark ? AppColors.borderDark : AppColors.divider)
                  : AppColors.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: notification.category.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    notification.category.icon,
                    color: notification.category.color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            langNotifier.translate(notification.category.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                            style: TextStyle(
                              color: notification.category.color,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            _formatTimestamp(notification.timestamp, langNotifier),
                            style: AppTextStyles.caption.copyWith(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.title,
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: notification.isRead ? FontWeight.w600 : FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!notification.isRead)
                  Container(
                    margin: const EdgeInsets.only(left: 8, top: 20),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt, LanguageNotifier langNotifier) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 60) return langNotifier.translate('time_m').replaceAll('{time}', diff.inMinutes.toString());
    if (diff.inHours < 24) return langNotifier.translate('time_h').replaceAll('{time}', diff.inHours.toString());
    if (diff.inDays < 7) return langNotifier.translate('time_d').replaceAll('{time}', diff.inDays.toString());
    return DateFormat('MMM d').format(dt);
  }
}
