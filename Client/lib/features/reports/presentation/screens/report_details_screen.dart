import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/reports_provider.dart';
import '../../domain/entities/report_entity.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/localization/language_provider.dart';

class ReportDetailsScreen extends ConsumerWidget {
  final String reportId;
  const ReportDetailsScreen({super.key, required this.reportId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(reportsProvider);
    final auth = ref.watch(authStateProvider);
    final report = reports.firstWhere((r) => r.id == reportId, orElse: () => reports.first);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAdmin = auth.role == UserRole.admin;
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('report_details_title')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (report.status == ReportStatus.draft && !isAdmin)
            TextButton(
              onPressed: () => context.pushNamed('edit-report', pathParameters: {'id': report.id}),
              child: Text(langNotifier.translate('edit_btn'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(report, isDark, langNotifier),
            const SizedBox(height: 24),
            _buildInfoSection(langNotifier.translate('report_info_caps'), [
              _InfoItem(langNotifier.translate('title_label'), report.title),
              _InfoItem(langNotifier.translate('date_label'), DateFormat('EEEE, MMM dd, yyyy').format(report.date)),
              _InfoItem(langNotifier.translate('hours_worked_label'), langNotifier.translate('hours_count').replaceAll('{hours}', report.hoursWorked.toString())),
              _InfoItem(langNotifier.translate('submitted_on_label'), DateFormat('MMM dd, yyyy hh:mm a').format(report.createdAt)),
            ], isDark),
            const SizedBox(height: 32),
            _buildContentSection(langNotifier.translate('work_summary_caps'), report.workSummary, isDark),
            const SizedBox(height: 32),
            _buildContentSection(langNotifier.translate('tasks_completed_caps'), report.tasksCompleted, isDark),
            if (report.remarks != null && report.remarks!.isNotEmpty) ...[
              const SizedBox(height: 32),
              _buildContentSection(langNotifier.translate('remarks_caps'), report.remarks!, isDark),
            ],
            if (report.status == ReportStatus.draft && !isAdmin) ...[
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ref.read(reportsProvider.notifier).submitReport(report.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(langNotifier.translate('report_submit_success'))),
                    );
                    context.pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(langNotifier.translate('submit_report_btn'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
            if (isAdmin && report.status == ReportStatus.pending) ...[
              const SizedBox(height: 48),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        ref.read(reportsProvider.notifier).rejectReport(report.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(langNotifier.translate('report_reject_success'))),
                        );
                        context.pop();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(langNotifier.translate('reject_btn'), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        ref.read(reportsProvider.notifier).approveReport(report.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(langNotifier.translate('report_approve_success'))),
                        );
                        context.pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(langNotifier.translate('approve_btn'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(ReportEntity report, bool isDark, LanguageNotifier langNotifier) {
    String statusMessage;
    switch (report.status) {
      case ReportStatus.draft:
        statusMessage = langNotifier.translate('report_status_draft_msg');
        break;
      case ReportStatus.submitted:
        statusMessage = langNotifier.translate('report_status_finalized_msg');
        break;
      case ReportStatus.pending:
        statusMessage = langNotifier.translate('report_status_pending_msg');
        break;
      case ReportStatus.approved:
        statusMessage = langNotifier.translate('report_status_approved_msg');
        break;
      case ReportStatus.rejected:
        statusMessage = langNotifier.translate('report_status_rejected_msg');
        break;
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: report.status.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: report.status.color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: report.status.color,
              shape: BoxShape.circle,
            ),
            child: Icon(report.status.icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  langNotifier.translate(report.status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                  style: TextStyle(
                    color: report.status.color,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusMessage,
                  style: AppTextStyles.caption.copyWith(
                    color: report.status.color.withOpacity(0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, List<_InfoItem> items, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 16),
          child: Text(
            title,
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 10),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
          ),
          child: Column(
            children: items.map((item) {
              final isLast = items.indexOf(item) == items.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.label,
                      style: AppTextStyles.caption.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        item.value,
                        textAlign: TextAlign.end,
                        style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildContentSection(String title, String content, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 16),
          child: Text(
            title,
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
            content,
            style: AppTextStyles.bodySmall.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _InfoItem {
  final String label;
  final String value;
  _InfoItem(this.label, this.value);
}
