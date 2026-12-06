import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import '../providers/dashboard_provider.dart';
import '../../data/models/admin_dashboard_model.dart';

class AuditLogsScreen extends ConsumerStatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  ConsumerState<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends ConsumerState<AuditLogsScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final langNotifier = ref.watch(languageProvider.notifier);
    final auditLogsAsync = ref.watch(auditLogsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('activity_log')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Premium Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: langNotifier.translate('search_activities_or_users') ?? 'Search activities or users...',
                hintStyle: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                prefixIcon: Icon(Icons.search_rounded, color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark ? AppColors.surfaceDark : AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: isDark ? AppColors.borderDark : AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),
          ),
          
          Expanded(
            child: auditLogsAsync.when(
              loading: () => const Center(child: AppLoadingIndicator(size: 80)),
              error: (err, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      langNotifier.translate('failed_load_activities') ?? 'Failed to load activity logs',
                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(err.toString(), style: AppTextStyles.caption),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => ref.read(auditLogsProvider.notifier).refresh(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(langNotifier.translate('retry') ?? 'Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
              data: (logs) {
                final filteredLogs = logs.where((log) {
                  final actionMatch = log.action.toLowerCase().contains(_searchQuery);
                  final userMatch = log.userName.toLowerCase().contains(_searchQuery);
                  final detailsMatch = log.details?.toLowerCase().contains(_searchQuery) ?? false;
                  return actionMatch || userMatch || detailsMatch;
                }).toList();

                if (filteredLogs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_rounded, size: 64, color: isDark ? AppColors.grey700 : AppColors.grey300),
                          const SizedBox(height: 16),
                          Text(
                            langNotifier.translate('no_matching_activities') ?? 'No activities match your search',
                            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey500),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => ref.read(auditLogsProvider.notifier).refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: filteredLogs.length,
                    itemBuilder: (context, index) {
                      final log = filteredLogs[index];
                      return _buildActivityItem(
                        '${log.userName}: ${log.action}',
                        _formatTimestamp(log.timestamp),
                        _getIconForAction(log.action),
                        _getColorForAction(log.action),
                        isDark,
                        log.details,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return DateFormat('MMM d, yyyy - hh:mm a').format(timestamp);
  }

  IconData _getIconForAction(String action) {
    action = action.toUpperCase();
    if (action.contains('LOGIN')) return Icons.login_rounded;
    if (action.contains('CHECK_IN')) return Icons.login_rounded;
    if (action.contains('CHECK_OUT')) return Icons.logout_rounded;
    if (action.contains('TASK')) return Icons.assignment_ind_outlined;
    if (action.contains('REPORT')) return Icons.description_outlined;
    return Icons.notifications_outlined;
  }

  Color _getColorForAction(String action) {
    action = action.toUpperCase();
    if (action.contains('CHECK_IN')) return AppColors.success;
    if (action.contains('CHECK_OUT')) return AppColors.primary;
    if (action.contains('TASK')) return AppColors.warning;
    if (action.contains('REPORT')) return AppColors.info;
    return AppColors.grey500;
  }

  Widget _buildActivityItem(
      String title, String time, IconData icon, Color color, bool isDark, String? details) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(time,
                        style: AppTextStyles.caption.copyWith(
                            fontSize: 10,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500)),
                  ],
                ),
              ),
            ],
          ),
          if (details != null && details.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.black.withValues(alpha: 0.2) : AppColors.grey50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                details,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.grey700,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
