import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../providers/user_provider.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/routes/app_routes.dart';
import '../providers/attendance_controller.dart';
import '../widgets/clock_in_banner.dart';
import '../providers/analytics_provider.dart';
import '../../../location_tracking/presentation/providers/location_provider.dart';
import '../../../location_tracking/domain/entities/location_history_entity.dart';
import '../providers/settings_provider.dart';
import '../providers/dashboard_provider.dart';
import '../../data/models/employee_dashboard_model.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

class EmployeeDashboardScreen extends ConsumerStatefulWidget {
  const EmployeeDashboardScreen({super.key});

  @override
  ConsumerState<EmployeeDashboardScreen> createState() =>
      _EmployeeDashboardScreenState();
}

class _EmployeeDashboardScreenState
    extends ConsumerState<EmployeeDashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _animController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  OverlayEntry? _statusOverlay;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _fadeAnimation =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();

    // Refresh profile and dashboard on entry
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authStateProvider.notifier).syncProfile();
      ref.read(employeeDashboardProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _statusOverlay?.remove();
    _animController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final attendanceState = ref.watch(attendanceControllerProvider);
    final status = attendanceState.valueOrNull;
    final isClockedIn =
        (status?.isClockedIn ?? false) && !(status?.isClockedOut ?? false);
    final user = ref.watch(userProfileProvider);
    final dashboardAsync = ref.watch(employeeDashboardProvider);

    ref.listen(attendanceControllerProvider, (previous, next) {
      next.whenOrNull(
        data: (_) => ref.read(employeeDashboardProvider.notifier).refresh(),
        error: (error, stack) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
        },
      );
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(employeeDashboardProvider.notifier).refresh(),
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
                          color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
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
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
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
                                .read(employeeDashboardProvider.notifier)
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
                        context, isDark, user, dashboard.notificationCount),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            'Welcome back,\n${user.name?.split(' ').first ?? 'User'}',
                            style: AppTextStyles.headingLarge.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Consumer(
                              builder: (context, ref, child) {
                                final cachedSelfiePath =
                                    ref.watch(cachedSelfiePathProvider);
                                if (isClockedIn &&
                                    cachedSelfiePath != null &&
                                    cachedSelfiePath.isNotEmpty) {
                                  final selfieFile = File(cachedSelfiePath);
                                  if (selfieFile.existsSync()) {
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: AppColors.success, width: 2),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.success
                                                .withValues(alpha: 0.3),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: ClipOval(
                                        child: Image.file(
                                          selfieFile,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Container(
                                            color: AppColors.success
                                                .withValues(alpha: 0.1),
                                            child: const Icon(Icons.person,
                                                color: AppColors.success,
                                                size: 24),
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isClockedIn
                                    ? AppColors.success
                                    : AppColors.error,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isClockedIn
                                            ? AppColors.success
                                            : AppColors.error)
                                        .withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                isClockedIn ? 'CLOCKED IN' : 'CLOCKED OUT',
                                style: AppTextStyles.caption.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Attendance Section
                    ClockInBanner(
                      isClockedIn: isClockedIn,
                      onToggle: () async {
                        bool success = false;
                        if (isClockedIn) {
                          success = await ref
                              .read(attendanceControllerProvider.notifier)
                              .clockOut();
                        } else {
                          final isGpsEnabled =
                              await Geolocator.isLocationServiceEnabled();
                          if (!isGpsEnabled) {
                            if (context.mounted) {
                              _showGpsWarningDialog(context, isDark);
                            }
                            return;
                          }

                          try {
                            final picker = ImagePicker();
                            final image = await picker.pickImage(
                              source: ImageSource.camera,
                              preferredCameraDevice: CameraDevice.front,
                              maxWidth: 1200,
                              maxHeight: 1200,
                              imageQuality: 80,
                            );
                            if (image == null) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Live selfie image is required to clock in.')),
                                );
                              }
                              return;
                            }
                            success = await ref
                                .read(attendanceControllerProvider.notifier)
                                .clockIn(selfieUrl: image.path);
                          } catch (e) {
                            if (context.mounted) {
                              final errorMsg = e.toString().contains('GPS')
                                  ? 'GPS is disabled. Please enable GPS to clock in.'
                                  : 'Failed to clock in: $e';
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(errorMsg)),
                              );
                            }
                            return;
                          }
                        }
                        if (success && mounted) {
                          _showStatusMessage(context, !isClockedIn, isDark);
                        }
                      },
                    ),
                    const SizedBox(height: 24),

                    // Location Tracking Card (BIG HERO)
                    InkWell(
                      onTap: () => context.push(AppRoutes.locationTracking),
                      borderRadius: BorderRadius.circular(24),
                      child: Consumer(
                        builder: (context, ref, child) {
                          final locationState = ref.watch(locationProvider);
                          return _buildLocationCard(isDark, locationState);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Tasks Card (VIEW ALL TASKS)
                    InkWell(
                      onTap: () => context.push(AppRoutes.tasks),
                      borderRadius: BorderRadius.circular(24),
                      child: _buildTasksCard(isDark, dashboard),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                            child: Consumer(builder: (context, ref, child) {
                          return InkWell(
                            onTap: () => context.pushNamed('daily_hours'),
                            borderRadius: BorderRadius.circular(24),
                            child: _buildStatCard(
                                'HOURS TODAY',
                                dashboard.todayWorkingHours.toStringAsFixed(2),
                                '${dashboard.attendanceSummary.present} days present this month',
                                isDark),
                          );
                        })),
                        const SizedBox(width: 16),
                        Expanded(
                            child: Consumer(builder: (context, ref, child) {
                          final prodAsync = ref.watch(productivityProvider);
                          return prodAsync.when(
                            data: (prod) => InkWell(
                              onTap: () =>
                                  context.pushNamed('productivity_insights'),
                              borderRadius: BorderRadius.circular(24),
                              child: _buildProductivityCard(
                                  isDark,
                                  prod['today'],
                                  List<double>.from(prod['trend'].map(
                                      (e) => (e as num).toDouble() / 100.0))),
                            ),
                            loading: () => const Center(
                                child: CircularProgressIndicator()),
                            error: (_, __) => const SizedBox(),
                          );
                        })),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildDailyReportsSection(
                        isDark, dashboard.todayReportStatus),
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

  void _showStatusMessage(BuildContext context, bool isClockedIn, bool isDark) {
    _statusOverlay?.remove();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _StatusPopup(
        isClockedIn: isClockedIn,
        isDark: isDark,
        onDismiss: () {
          if (_statusOverlay == entry) {
            _statusOverlay?.remove();
            _statusOverlay = null;
          }
        },
      ),
    );
    _statusOverlay = entry;
    Overlay.of(context).insert(entry);
  }

  Future<void> _showGpsWarningDialog(BuildContext context, bool isDark) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
          title: Row(
            children: [
              const Icon(Icons.gps_off_rounded,
                  color: AppColors.error, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'GPS is Turned Off',
                  style: AppTextStyles.headingSmall.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Without turning on your GPS, you cannot clock in. Please enable GPS on your device to continue.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color:
                      isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                minimumSize: const Size(120, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                await Geolocator.openLocationSettings();
              },
              child: const Text('Enable GPS'),
            ),
          ],
        );
      },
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
                (user.name ?? 'User').getInitials,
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
                child: _buildGlowingDot(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlowingDot() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 12 * _pulseController.value + 8,
              height: 12 * _pulseController.value + 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error
                    .withValues(alpha: 0.5 * (1 - _pulseController.value)),
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLocationCard(bool isDark, CurrentLocationState state) {
    return Container(
      width: double.infinity,
      height: 280,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Real Interactive Map Preview
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: true,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: state.currentPosition,
                  initialZoom: 14.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.humantech.trackme',
                    tileBuilder: isDark
                        ? (context, tileWidget, tile) {
                            return ColorFiltered(
                              colorFilter: const ColorFilter.matrix([
                                -1.0,
                                0.0,
                                0.0,
                                0.0,
                                255.0,
                                0.0,
                                -1.0,
                                0.0,
                                0.0,
                                255.0,
                                0.0,
                                0.0,
                                -1.0,
                                0.0,
                                255.0,
                                0.0,
                                0.0,
                                0.0,
                                1.0,
                                0.0,
                              ]),
                              child: tileWidget,
                            );
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
          // Gradient Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: isDark ? 0.2 : 0.1),
                    Colors.black.withValues(alpha: isDark ? 0.8 : 0.4),
                  ],
                ),
              ),
            ),
          ),
          // Center Marker Simulation
          Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color:
                    (state.isGpsEnabled ? AppColors.primary : AppColors.error)
                        .withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: state.isGpsEnabled
                        ? AppColors.primary
                        : AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          // Content
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: state.isGpsEnabled
                            ? AppColors.primary
                            : AppColors.error,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        state.isGpsEnabled ? 'LIVE TRACKING' : 'GPS DISABLED',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.my_location_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.status == LocationStatus.office
                          ? ref.watch(organizationSettingsProvider).name
                          : 'Away from Office',
                      style: AppTextStyles.headingSmall.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.address,
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: state.status == LocationStatus.office
                                ? AppColors.success
                                : AppColors.warning,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  state.status == LocationStatus.office
                                      ? Icons.verified_user_rounded
                                      : Icons.info_outline_rounded,
                                  size: 12,
                                  color: Colors.white),
                              const SizedBox(width: 6),
                              Text(
                                state.status == LocationStatus.office
                                    ? 'Geo-fence verified'
                                    : 'Outside Geofence',
                                style: AppTextStyles.caption.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'LAST UPDATED',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              DateFormat('hh:mm a').format(state.lastUpdate),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTasksCard(bool isDark, EmployeeDashboardModel dashboard) {
    final total = dashboard.pendingTasks +
        dashboard.inProgressTasks +
        dashboard.completedTasks;
    final progress = total > 0 ? (dashboard.completedTasks / total) : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'MY WORK SUMMARY',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                  color:
                      isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                  letterSpacing: 1,
                ),
              ),
              Text(
                '${(progress * 100).toInt()}% TOTAL DONE',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 9,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMiniStat('PENDING', dashboard.pendingTasks.toString(),
                  AppColors.warning),
              _buildMiniStat('ACTIVE', dashboard.inProgressTasks.toString(),
                  AppColors.info),
              _buildMiniStat('DONE', dashboard.completedTasks.toString(),
                  AppColors.success),
              _buildMiniStat('OVERDUE', dashboard.overdueTasks.toString(),
                  AppColors.error),
            ],
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor:
                  isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              minHeight: 8,
            ),
          ),
          if (dashboard.recentTasks.isNotEmpty) ...[
            const SizedBox(height: 20),
            ...dashboard.recentTasks.map(
                (task) => _buildTaskItem(task.title, task.isCompleted, isDark)),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskItem(String title, bool isDone, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            isDone
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 16,
            color: isDone ? AppColors.primary : AppColors.grey400,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.caption.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.grey700,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value.padLeft(2, '0'),
            style: AppTextStyles.labelMedium
                .copyWith(fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 4),
        Text(label,
            style: AppTextStyles.caption
                .copyWith(fontSize: 7, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, String subValue, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 9,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTextStyles.headingMedium
                .copyWith(fontWeight: FontWeight.w800),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subValue,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductivityCard(
      bool isDark, int percentage, List<double> trend) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRODUCTIVITY',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 9,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '$percentage%',
                  style: AppTextStyles.headingMedium
                      .copyWith(fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Simulated Wave Sparkline using actual mock trend
              CustomPaint(
                size: const Size(40, 20),
                painter:
                    _SparklinePainter(color: AppColors.primary, trend: trend),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'WEEKLY TREND',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyReportsSection(bool isDark, String status) {
    final bool submittedToday = status != 'NOT_SUBMITTED';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'DAILY REPORTS',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildReportActionCard(
                submittedToday ? 'Submitted Today' : 'Pending Submission',
                submittedToday
                    ? Icons.check_circle_rounded
                    : Icons.pending_actions_rounded,
                isDark,
                color: submittedToday ? AppColors.success : AppColors.warning,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
                child: _buildReportActionCard(
                    'View History', Icons.history_rounded, isDark)),
          ],
        ),
      ],
    );
  }

  Widget _buildReportActionCard(String title, IconData icon, bool isDark,
      {Color? color}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceVariantDark.withValues(alpha: 0.3)
            : AppColors.grey50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push(AppRoutes.reports),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, color: color ?? AppColors.primary, size: 24),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall
                      .copyWith(fontWeight: FontWeight.w600, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final Color color;
  final List<double>? trend;
  _SparklinePainter({required this.color, this.trend});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final path = Path();
    if (trend != null && trend!.isNotEmpty) {
      final double stepX = size.width / (trend!.length - 1);
      path.moveTo(0, size.height * (1 - trend![0]));
      for (int i = 1; i < trend!.length; i++) {
        path.lineTo(i * stepX, size.height * (1 - trend![i]));
      }
    } else {
      path.moveTo(0, size.height * 0.8);
      path.quadraticBezierTo(size.width * 0.25, size.height * 0.2,
          size.width * 0.5, size.height * 0.5);
      path.quadraticBezierTo(
          size.width * 0.75, size.height * 0.8, size.width, size.height * 0.3);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StatusPopup extends StatefulWidget {
  final bool isClockedIn;
  final bool isDark;
  final VoidCallback onDismiss;

  const _StatusPopup({
    required this.isClockedIn,
    required this.isDark,
    required this.onDismiss,
  });

  @override
  State<_StatusPopup> createState() => _StatusPopupState();
}

class _StatusPopupState extends State<_StatusPopup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.8, curve: Curves.easeIn),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _controller.forward();

    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        _controller.reverse().then((_) => widget.onDismiss());
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 40,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color:
                      widget.isDark ? AppColors.surfaceDark : AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: widget.isDark
                        ? AppColors.borderDark
                        : AppColors.divider,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (widget.isClockedIn
                                ? AppColors.success
                                : AppColors.primary)
                            .withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.isClockedIn
                            ? Icons.login_rounded
                            : Icons.logout_rounded,
                        color: widget.isClockedIn
                            ? AppColors.success
                            : AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      widget.isClockedIn ? 'Clocked IN ✅' : 'Clocked out 👋',
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w900,
                        color:
                            widget.isDark ? AppColors.white : AppColors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


