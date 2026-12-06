import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../widgets/dashboard_stat_chip.dart';
import '../providers/user_provider.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../providers/dashboard_provider.dart';
import '../../data/models/admin_dashboard_model.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  final ScrollController _summaryScrollController = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _summaryScrollController.addListener(_scrollListener);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollListener();
      // Refresh profile and dashboard on entry
      ref.read(authStateProvider.notifier).syncProfile();
      ref.read(adminDashboardProvider.notifier).refresh();
    });
  }

  void _scrollListener() {
    if (_summaryScrollController.hasClients) {
      final maxScroll = _summaryScrollController.position.maxScrollExtent;
      final currentScroll = _summaryScrollController.position.pixels;

      final showLeft = currentScroll > 10;
      final showRight = currentScroll < maxScroll - 10;

      if (showLeft != _canScrollLeft || showRight != _canScrollRight) {
        setState(() {
          _canScrollLeft = showLeft;
          _canScrollRight = showRight;
        });
      }
    }
  }

  @override
  void dispose() {
    _summaryScrollController.removeListener(_scrollListener);
    _summaryScrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(userProfileProvider);
    final dashboardAsync = ref.watch(adminDashboardProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(adminDashboardProvider.notifier).refresh(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: dashboardAsync.when(
                loading: () => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 100),
                      SizedBox(
                        width: 280,
                        height: 160,
                        child: Lottie.asset(
                          'assets/loader.json',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Updating Dashboard...',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.grey600,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
                error: (err, stack) {
                  if (err.toString().contains('Authentication failed') ||
                      err.toString().contains('401')) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      ref.read(authStateProvider.notifier).logout();
                    });
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 48, color: AppColors.error),
                          const SizedBox(height: 16),
                          Text('Error loading dashboard: $err',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () => ref
                                .read(adminDashboardProvider.notifier)
                                .refresh(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                data: (dashboard) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(
                        context, isDark, user, dashboard.unreadNotifications),
                    const SizedBox(height: 24),
                    Text(
                      'Admin Portal',
                      style: AppTextStyles.headingLarge.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildSummarySection(context, isDark, dashboard),
                    const SizedBox(height: 32),
                    Text(
                      'MANAGEMENT',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.grey500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.1,
                      children: [
                        _buildActionCard(
                            'Employees',
                            '${dashboard.workingEmployees} Working / ${dashboard.availableEmployees} Idle',
                            Icons.people_outline_rounded,
                            AppColors.primary,
                            () => context.push(AppRoutes.employeeManagement),
                            isDark,
                            lottieAsset: 'assets/employee.json'),
                        _buildActionCard(
                            'Attendance',
                            '${dashboard.presentEmployees} (${dashboard.todayAttendancePercentage.toInt()}%) Present',
                            Icons.calendar_today_rounded,
                            AppColors.success,
                            () => context.push(AppRoutes.attendanceOverview),
                            isDark,
                            lottieAsset: 'assets/man-check-hotel-booking-calendar.json'),
                        _buildActionCard(
                            'Task Board',
                            '${dashboard.pendingTasks} Pending',
                            Icons.assignment_outlined,
                            AppColors.warning,
                            () => context.push(AppRoutes.taskManagement),
                            isDark,
                            lottieAsset: 'assets/market-research.json'),
                        _buildActionCard(
                            'Reports',
                            dashboard.pendingReports > 0
                                ? '${dashboard.pendingReports} Pending'
                                : '${dashboard.totalReports} Total',
                            Icons.bar_chart_rounded,
                            AppColors.info,
                            () => context.push(AppRoutes.adminReports),
                            isDark,
                            lottieAsset: 'assets/web-analytics.json'),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'RECENT ACTIVITY',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.grey500,
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push(AppRoutes.auditLogs),
                          child: Text('View All',
                              style: AppTextStyles.caption.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildRecentActivityList(dashboard, isDark),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
      BuildContext context, bool isDark, UserEntity user, int unreadCount) {
    return Row(
      children: [
        _buildHeaderIcon(Icons.settings_outlined, isDark,
            () => context.push(AppRoutes.settings)),
        const Spacer(),
        _buildHeaderIcon(
          Icons.notifications_outlined,
          isDark,
          () => context.push(AppRoutes.notifications),
          showBadge: unreadCount > 0,
        ),
        const SizedBox(width: 12),
        InkWell(
          onTap: () => context.push(AppRoutes.profile),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark : AppColors.grey200,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                (user.name ?? 'Admin').getInitials,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.white : AppColors.black,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummarySection(
      BuildContext context, bool isDark, AdminDashboardModel dashboard) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TASK OVERVIEW',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const Icon(Icons.analytics_rounded,
                  color: Colors.white, size: 16),
            ],
          ),
          const SizedBox(height: 16),
          Stack(
            alignment: Alignment.center,
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  _scrollListener();
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _summaryScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildSummaryChip(
                          context,
                          'Assigned',
                          '${dashboard.totalTasks} Total',
                          Icons.assignment_ind_rounded,
                          AppRoutes.taskManagement),
                      const SizedBox(width: 12),
                      _buildSummaryChip(
                          context,
                          'Pending',
                          '${dashboard.pendingTasks} Tasks',
                          Icons.pending_actions_rounded,
                          AppRoutes.taskManagement),
                      const SizedBox(width: 12),
                      _buildSummaryChip(
                          context,
                          'Active',
                          '${dashboard.inProgressTasks} Active',
                          Icons.sync_rounded,
                          AppRoutes.taskManagement),
                      const SizedBox(width: 12),
                      _buildSummaryChip(
                          context,
                          'Done',
                          '${dashboard.completedTasks} Done',
                          Icons.task_alt_rounded,
                          AppRoutes.taskManagement),
                      const SizedBox(width: 12),
                      _buildSummaryChip(
                          context,
                          'Overdue',
                          '${dashboard.overdueTasks} Delayed',
                          Icons.timer_off_rounded,
                          AppRoutes.taskManagement),
                    ],
                  ),
                ),
              ),
              if (_canScrollLeft)
                Positioned(
                  left: -4,
                  child: _buildScrollArrow(Icons.chevron_left_rounded, () {
                    _summaryScrollController.animateTo(0,
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeInOutCubic);
                  }),
                ),
              if (_canScrollRight)
                Positioned(
                  right: -4,
                  child: _buildScrollArrow(Icons.chevron_right_rounded, () {
                    _summaryScrollController.animateTo(
                      _summaryScrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeInOutCubic,
                    );
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryChip(BuildContext context, String label, String value,
      IconData icon, String route) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push(route),
        borderRadius: BorderRadius.circular(14),
        child: DashboardStatChip(
          label: label,
          value: value,
          icon: icon,
        ),
      ),
    );
  }

  Widget _buildScrollArrow(IconData icon, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderIcon(IconData icon, bool isDark, VoidCallback onTap,
      {bool showBadge = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon,
                color: isDark ? AppColors.white : AppColors.black, size: 24),
            if (showBadge)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isDark
                            ? AppColors.backgroundDark
                            : AppColors.background,
                        width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(String title, String subtitle, IconData icon,
      Color color, VoidCallback onTap, bool isDark, {String? lottieAsset}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              if (lottieAsset != null)
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.4,
                    child: Lottie.asset(
                      lottieAsset,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (lottieAsset == null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: color, size: 24),
                      ),
                    const Spacer(),
                    Text(
                      title,
                      style: AppTextStyles.labelMedium
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.grey500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivityList(AdminDashboardModel dashboard, bool isDark) {
    if (dashboard.recentActivities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No recent activity',
            style: AppTextStyles.caption.copyWith(color: AppColors.grey500),
          ),
        ),
      );
    }

    return Column(
      children: dashboard.recentActivities.map((activity) {
        return _buildActivityItem(
          '${activity.userName}: ${activity.action}',
          _formatTimestamp(activity.timestamp),
          _getIconForAction(activity.action),
          _getColorForAction(activity.action),
          isDark,
        );
      }).toList(),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return DateFormat('MMM d').format(timestamp);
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
      String title, String time, IconData icon, Color color, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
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
                Text(title,
                    style: AppTextStyles.bodySmall
                        .copyWith(fontWeight: FontWeight.w600)),
                Text(time,
                    style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.grey500)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 16, color: isDark ? AppColors.grey700 : AppColors.grey300),
        ],
      ),
    );
  }
}
