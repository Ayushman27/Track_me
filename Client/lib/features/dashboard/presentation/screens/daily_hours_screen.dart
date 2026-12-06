import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/work_log_provider.dart';
import '../../data/models/work_log_model.dart';

class DailyHoursScreen extends ConsumerWidget {
  const DailyHoursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final workLogs = ref.watch(workLogProvider);
    final metrics = ref.watch(workMetricsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Daily Hours Log'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildComparativeReport(metrics, isDark),
            const SizedBox(height: 32),
            Text(
              'TODAY\'S WORK LOG',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
              ),
            ),
            const SizedBox(height: 16),
            if (workLogs.isEmpty)
              _buildEmptyLogs(isDark)
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: workLogs.length,
                itemBuilder: (context, index) {
                  return _buildLogItem(workLogs[index], isDark);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyLogs(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Text(
          'No logs recorded for today.',
          style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
        ),
      ),
    );
  }

  Widget _buildComparativeReport(DailyWorkMetrics metrics, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'COMPARATIVE REPORT',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 10,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _buildMetric('Today', metrics.todayHours, isDark)),
              Expanded(child: _buildMetric('Yesterday', metrics.yesterdayHours, isDark)),
              Expanded(child: _buildMetric('Avg/Week', metrics.avgWeekHours, isDark)),
            ],
          ),
          const SizedBox(height: 24),
          Divider(color: isDark ? AppColors.dividerDark : AppColors.divider),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                metrics.percentageChange >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: metrics.percentageChange >= 0 ? AppColors.success : AppColors.error,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${metrics.percentageChange.abs()}% ${metrics.percentageChange >= 0 ? 'increase' : 'decrease'} in active work hours compared to yesterday.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _buildLogItem(WorkLogModel log, bool isDark) {
    final timeStr = DateFormat('hh:mm a').format(log.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              timeStr,
              style: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Container(width: 1, height: 24, color: isDark ? AppColors.dividerDark : AppColors.divider),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.title, 
                  style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  log.description,
                  style: AppTextStyles.caption.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
