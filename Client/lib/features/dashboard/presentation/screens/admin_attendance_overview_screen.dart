import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../reports/utils/pdf_report_generator.dart';
import '../../data/repositories/dashboard_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import '../../../employee_management/domain/entities/employee_entity.dart';
import '../providers/settings_provider.dart';
import '../providers/analytics_provider.dart';
import '../../domain/entities/organization_settings.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class AdminAttendanceOverviewScreen extends ConsumerWidget {
  const AdminAttendanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final employees = ref.watch(employeesWithTaskStatusProvider);
    final settings = ref.watch(organizationSettingsProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    final analyticsAsync = ref.watch(adminAnalyticsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('attendance_monitoring')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => context.push(AppRoutes.adminAttendanceCalendar),
          ),
        ],
      ),
      body: analyticsAsync.when(
        data: (analytics) {
          final statsRaw = analytics['employees'] ?? {};
          final Map<String, int> stats = {
            'total': statsRaw['total'] ?? 0,
            'working': statsRaw['working'] ?? 0,
            'available': statsRaw['available'] ?? 0,
            'onLeave': statsRaw['onLeave'] ?? 0,
            'absent': statsRaw['absent'] ?? 0,
            'attendanceRate': statsRaw['attendanceRate'] ?? 0,
          };

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryHeader(isDark, stats, langNotifier),
                const SizedBox(height: 32),
                _buildSectionHeader(langNotifier.translate('analytics_overview_caps'), isDark),
                _buildAnalyticsCard(isDark, stats, settings, langNotifier),
                const SizedBox(height: 32),
                _buildSectionHeader(langNotifier.translate('attendance_calendar_caps'), isDark),
                _buildCalendarCard(context, isDark, langNotifier),
                const SizedBox(height: 32),
                _buildSectionHeader(langNotifier.translate('daily_logs_caps'), isDark),
                const SizedBox(height: 8),
                if (employees.isEmpty)
                  const AppLoadingIndicator(size: 60)
                else
                  ...employees.map(
                      (emp) => _AttendanceTile(employee: emp, isDark: isDark, langNotifier: langNotifier)),
                const SizedBox(height: 48),
                _WeeklyReportButton(ref: ref),
              ],
            ),
          );
        },
        loading: () => const AppLoadingIndicator(),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
          fontSize: 10,
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
        ),
      ),
    );
  }

  Widget _buildSummaryHeader(bool isDark, Map<String, int> stats, LanguageNotifier langNotifier) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildSummaryChip(
              langNotifier.translate('present_caps'),
              stats['working'].toString().padLeft(2, '0'),
              AppColors.success,
              isDark),
          const SizedBox(width: 12),
          _buildSummaryChip(
              langNotifier.translate('available_caps'),
              stats['available'].toString().padLeft(2, '0'),
              AppColors.primary,
              isDark),
          const SizedBox(width: 12),
          _buildSummaryChip(
              langNotifier.translate('absent_caps'),
              stats['absent'].toString().padLeft(2, '0'),
              AppColors.error,
              isDark),
          const SizedBox(width: 12),
          _buildSummaryChip(
              langNotifier.translate('on_leave_caps'),
              stats['onLeave'].toString().padLeft(2, '0'),
              AppColors.info,
              isDark),
        ],
      ),
    );
  }

  Widget _buildSummaryChip(
      String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.headingSmall
                .copyWith(color: color, fontWeight: FontWeight.w900, height: 1),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsCard(
      bool isDark, Map<String, int> stats, OrganizationSettings settings, LanguageNotifier langNotifier) {
    final total = stats['total'] ?? 0;
    final working = stats['working'] ?? 0;
    final attendanceRate = total > 0 ? (working / total) : 0.0;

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(langNotifier.translate('weekly_compliance'),
                  style: AppTextStyles.labelMedium
                      .copyWith(fontWeight: FontWeight.bold)),
              const Icon(Icons.insights_rounded,
                  color: AppColors.primary, size: 20),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildProgressIndicator(attendanceRate,
                  '${(attendanceRate * 100).toInt()}%', langNotifier.translate('attendance_label'), isDark),
              _buildProgressIndicator(0.92, '92%', langNotifier.translate('punctuality_label'), isDark),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            langNotifier.translate('target_start_time').replaceAll('{time}', settings.officeStartTime),
            style: AppTextStyles.caption.copyWith(
                color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator(
      double progress, String value, String label, bool isDark) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 8,
                backgroundColor:
                    isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            Text(value,
                style: AppTextStyles.labelSmall
                    .copyWith(fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarCard(BuildContext context, bool isDark, LanguageNotifier langNotifier) {
    return InkWell(
      onTap: () => context.push(AppRoutes.adminAttendanceCalendar),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    langNotifier.translate('attendance_calendar_label'),
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    langNotifier.translate('attendance_calendar_desc'),
                    style: AppTextStyles.caption.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.white : AppColors.black,
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceTile extends StatelessWidget {
  final EmployeeEntity employee;
  final bool isDark;
  final LanguageNotifier langNotifier;
  const _AttendanceTile({required this.employee, required this.isDark, required this.langNotifier});

  @override
  Widget build(BuildContext context) {
    final Color statusColor = employee.status.color;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isDark ? AppColors.white : AppColors.black,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  employee.fullName.isNotEmpty
                      ? (employee.fullName.split(' ').length > 1
                          ? (employee.fullName.split(' ')[0][0] +
                                  employee.fullName.split(' ').last[0])
                              .toUpperCase()
                          : employee.fullName[0].toUpperCase())
                      : 'U',
                  style: TextStyle(
                    color: isDark ? AppColors.black : AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    employee.fullName,
                    style: AppTextStyles.labelMedium
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    langNotifier.translate('in_working_mock'), // Mock for now until we have real today attendance in employee model
                    style: AppTextStyles.caption.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.grey500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  employee.department,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 9,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    langNotifier.translate(employee.status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Weekly Report Button with loading state
// ─────────────────────────────────────────────
class _WeeklyReportButton extends StatefulWidget {
  final WidgetRef ref;
  const _WeeklyReportButton({required this.ref});

  @override
  State<_WeeklyReportButton> createState() => _WeeklyReportButtonState();
}

class _WeeklyReportButtonState extends State<_WeeklyReportButton> {
  bool _isGenerating = false;

  Future<void> _generate() async {
    if (_isGenerating) return;
    setState(() => _isGenerating = true);
    try {
      final repo = widget.ref.read(dashboardRepositoryProvider);
      final records = await repo.getWeeklyAttendanceHistory();
      if (!mounted) return;
      await PdfReportGenerator.generateWeeklyAttendancePdf(context, records);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isGenerating ? null : _generate,
        icon: _isGenerating
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.picture_as_pdf_rounded, size: 18),
        label: Text(
          _isGenerating ? 'Generating PDF...' : 'Generate Weekly Attendance Report',
        ),
      ),
    );
  }
}
