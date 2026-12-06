import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import '../../../employee_management/domain/entities/employee_entity.dart';
import '../../data/models/task_model.dart';
import '../providers/analytics_provider.dart';
import '../providers/task_provider.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class EmployeeDetailsScreen extends ConsumerWidget {
  final String employeeId;
  const EmployeeDetailsScreen({super.key, required this.employeeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final employees = ref.watch(employeesWithTaskStatusProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    if (employees.isEmpty) {
      return const Scaffold(body: AppLoadingIndicator());
    }

    final employee = employees.firstWhere(
      (e) => e.id == employeeId,
      orElse: () => throw Exception(langNotifier.translate('employee_not_found')),
    );

    final productivityAsync =
        ref.watch(employeeProductivityProvider(employeeId));

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: productivityAsync.when(
        data: (productivity) => CustomScrollView(
          slivers: [
            // ── App Bar ─────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 240,
              pinned: true,
              stretch: true,
              backgroundColor:
                  isDark ? AppColors.backgroundDark : AppColors.background,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded,
                    color: isDark ? AppColors.white : AppColors.black),
                onPressed: () => context.pop(),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.edit_outlined,
                      color: isDark ? AppColors.white : AppColors.black,
                      size: 24),
                  onPressed: () => context.push(
                      AppRoutes.editEmployee.replaceAll(':id', employee.id)),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error, size: 24),
                  onPressed: () =>
                      _confirmDelete(context, ref, employee, isDark, langNotifier),
                ),
                const SizedBox(width: 8),
              ],
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                background: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.white : AppColors.black,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Text(
                            (employee.firstName.isNotEmpty
                                    ? employee.firstName[0]
                                    : '') +
                                (employee.lastName.isNotEmpty
                                    ? employee.lastName[0]
                                    : ''),
                            style: TextStyle(
                              fontSize: 28,
                              color: isDark ? AppColors.black : AppColors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        employee.fullName,
                        style: AppTextStyles.headingMedium
                            .copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        employee.designation,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.grey500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(langNotifier.translate('core_information'), isDark),
                    _buildDetailCard(isDark, [
                      _DetailItem(
                          icon: Icons.badge_outlined,
                          label: langNotifier.translate('employee_id'),
                          value: employee.employeeId.isNotEmpty
                              ? employee.employeeId
                              : employee.id,
                          isDark: isDark),
                      _DetailItem(
                          icon: Icons.business_center_outlined,
                          label: langNotifier.translate('department'),
                          value: employee.department,
                          isDark: isDark),
                      _DetailItem(
                          icon: Icons.event_available_outlined,
                          label: langNotifier.translate('account_status'),
                          value: langNotifier.translate(employee.status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                          isDark: isDark,
                          valueColor: employee.status.color),
                    ]),
                    const SizedBox(height: 32),
                    _buildSectionHeader(langNotifier.translate('communication'), isDark),
                    _buildDetailCard(isDark, [
                      _DetailItem(
                          icon: Icons.alternate_email_rounded,
                          label: langNotifier.translate('official_email'),
                          value: employee.email,
                          isDark: isDark),
                      _DetailItem(
                          icon: Icons.phone_iphone_rounded,
                          label: langNotifier.translate('mobile_number'),
                          value: employee.phoneNumber,
                          isDark: isDark),
                      _DetailItem(
                          icon: Icons.location_on_outlined,
                          label: langNotifier.translate('primary_location'),
                          value: langNotifier.translate('n_a'),
                          isDark: isDark),
                    ]),
                    const SizedBox(height: 32),
                    _buildSectionHeader(langNotifier.translate('real_time_status'), isDark),
                    _buildDetailCard(isDark, [
                      _DetailItem(
                          icon: Icons.assignment_outlined,
                          label: langNotifier.translate('current_assignment'),
                          value: ref
                                  .watch(employeeTasksProvider(employeeId))
                                  .where(
                                      (t) => t.status == TaskStatus.inProgress)
                                  .firstOrNull
                                  ?.title ??
                              langNotifier.translate('no_active_task'),
                          isDark: isDark),
                      _DetailItem(
                          icon: Icons.gps_fixed_rounded,
                          label: langNotifier.translate('live_location'),
                          value: employee.currentLocation ??
                              langNotifier.translate('location_unavailable'),
                          isDark: isDark),
                    ]),
                    const SizedBox(height: 32),
                    _buildSectionHeader(langNotifier.translate('analytics_progress'), isDark),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color:
                            isDark ? AppColors.surfaceDark : AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _PerfStat(
                                  label: langNotifier.translate('tasks'),
                                  value:
                                      '${productivity['completedTasks']}/${productivity['totalTasks']}',
                                  color: AppColors.success,
                                  isDark: isDark),
                              _PerfStat(
                                  label: langNotifier.translate('efficiency'),
                                  value: '${productivity['today']}%',
                                  color: AppColors.primary,
                                  isDark: isDark),
                              _PerfStat(
                                  label: langNotifier.translate('punctuality'),
                                  value: '${productivity['attendanceRate']}%',
                                  color: AppColors.warning,
                                  isDark: isDark),
                            ],
                          ),
                          const SizedBox(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                langNotifier.translate('task_completion_progress'),
                                style: AppTextStyles.caption
                                    .copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${productivity['taskCompletionRate']}%',
                                style: AppTextStyles.labelSmall
                                    .copyWith(fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (productivity['taskCompletionRate'] as num)
                                      .toDouble() /
                                  100.0,
                              minHeight: 8,
                              backgroundColor: isDark
                                  ? AppColors.surfaceVariantDark
                                  : AppColors.grey100,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 48),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => context.push(
                              AppRoutes.addTask,
                              extra: {
                                'isPersonal': false,
                                'employeeId': employee.id,
                              },
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  isDark ? AppColors.white : AppColors.black,
                              foregroundColor:
                                  isDark ? AppColors.black : AppColors.white,
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            child: Text(langNotifier.translate('assign_task'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        InkWell(
                          onTap: () async {
                            final phone = employee.phoneNumber.trim();
                            if (phone.isNotEmpty) {
                              final uri = Uri.parse('tel:$phone');
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri);
                              } else {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            }
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.white.withValues(alpha: 0.1)
                                  : AppColors.black.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.phone_forwarded_rounded,
                              color: isDark ? AppColors.white : AppColors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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

  Widget _buildDetailCard(bool isDark, List<Widget> children) {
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
        children: children.asMap().entries.map((entry) {
          final bool isLast = entry.key == children.length - 1;
          return Column(
            children: [
              entry.value,
              if (!isLast)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Divider(
                      color: isDark ? AppColors.dividerDark : AppColors.divider,
                      height: 1),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref,
      EmployeeEntity employee, bool isDark, LanguageNotifier langNotifier) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
        title: Text(langNotifier.translate('delete_records'), style: AppTextStyles.headingSmall),
        content: Text(
          langNotifier.translate('are_you_sure_delete_employee').replaceAll('{name}', employee.fullName),
          style: AppTextStyles.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(langNotifier.translate('cancel_caps'),
                style: AppTextStyles.labelSmall.copyWith(
                    color: isDark ? AppColors.white : AppColors.black)),
          ),
          TextButton(
            onPressed: () {
              ref.read(employeeProvider.notifier).deleteEmployee(employee.id);
              Navigator.pop(context);
              context.pop();
            },
            child: Text(
              langNotifier.translate('delete').toUpperCase(),
              style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  final Color? valueColor;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.white.withOpacity(0.05)
                : AppColors.black.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon,
              size: 18, color: isDark ? AppColors.white : AppColors.black),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10,
                  color:
                      isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: valueColor ??
                      (isDark ? AppColors.white : AppColors.black),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PerfStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isDark;
  const _PerfStat(
      {required this.label,
      required this.value,
      required this.color,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.headingSmall
              .copyWith(color: color, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 9,
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
        ),
      ],
    );
  }
}
