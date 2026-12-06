import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../providers/attendance_provider.dart';
import '../../data/models/attendance_day_model.dart';
import '../../../../core/localization/language_provider.dart';

class ClockInBanner extends ConsumerWidget {
  const ClockInBanner({
    super.key,
    required this.isClockedIn,
    required this.onToggle,
  });

  final bool isClockedIn;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final attendanceDataAsync = ref.watch(attendanceDataProvider);
    final streak = ref.watch(attendanceStreakProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monthName = DateFormat('MMMM').format(now).toUpperCase();
    final dayOfMonth = DateFormat('dd').format(now);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push(AppRoutes.attendance),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            langNotifier.translate('attendance').toUpperCase(),
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.grey500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '• $monthName $dayOfMonth',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome,
                              size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            '$streak${langNotifier.translate('day_streak')}',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: attendanceDataAsync.when(
                        data: (attendanceData) {
                          final List<DateTime> markedDays = attendanceData.keys
                              .where((date) =>
                                  attendanceData[date]?.clockIn != null)
                              .toList();

                          if (!markedDays
                              .any((d) => d.isAtSameMomentAs(today))) {
                            markedDays.add(today);
                          }

                          // Sort ascending so Today is the last item (at the right)
                          markedDays.sort((a, b) => a.compareTo(b));

                          return SingleChildScrollView(
                            reverse:
                                true, // Start at the end (right) where Today is
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: markedDays.map((date) {
                                final isToday = date.isAtSameMomentAs(today);
                                final attendance = attendanceData[date];
                                final status = attendance?.status ??
                                    AttendanceStatus.absent;
                                final dayLabel = isToday
                                    ? langNotifier.translate('today')
                                    : DateFormat('dd MMM')
                                        .format(date)
                                        .toUpperCase();

                                return Padding(
                                  padding: const EdgeInsets.only(
                                      left:
                                          16), // Padding on left for spacing when swiping right
                                  child: _buildDayDot(dayLabel, status, isDark,
                                      isCurrent: isToday),
                                );
                              }).toList(),
                            ),
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (err, stack) => Text(
                            'Error loading history: $err',
                            style: AppTextStyles.caption
                                .copyWith(color: AppColors.error)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildActionButton(langNotifier),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDayDot(String day, AttendanceStatus status, bool isDark,
      {bool isCurrent = false}) {
    final isDone = status == AttendanceStatus.full;
    final isPartial = status == AttendanceStatus.partial;

    final color = isDone
        ? AppColors.success
        : (isPartial ? AppColors.warning : AppColors.error);
    final bgColor = (isDone || isPartial)
        ? color.withValues(alpha: 0.1)
        : Colors.transparent;
    final borderColor = (isDone || isPartial)
        ? color
        : (isCurrent
            ? AppColors.primary
            : (isDark ? AppColors.borderDark : AppColors.divider));

    return Column(
      children: [
        Text(
          day,
          style: AppTextStyles.caption.copyWith(
            fontSize: 9,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
            color: isCurrent
                ? AppColors.primary
                : (isDark ? AppColors.textSecondaryDark : AppColors.grey400),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bgColor,
            border: Border.all(
              color: borderColor,
              width: 1,
            ),
          ),
          child: isDone
              ? Icon(Icons.check, size: 18, color: color)
              : (isPartial
                  ? Icon(Icons.horizontal_rule, size: 18, color: color)
                  : (isCurrent
                      ? Center(
                          child: Text('...',
                              style: TextStyle(
                                  color: isDark
                                      ? AppColors.white
                                      : AppColors.black,
                                  fontSize: 11)))
                      : null)),
        ),
      ],
    );
  }

  Widget _buildActionButton(LanguageNotifier langNotifier) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isClockedIn
              ? [const Color(0xFFE11D48), const Color(0xFF9F1239)]
              : [const Color(0xFF059669), const Color(0xFF065F46)],
        ),
        boxShadow: [
          BoxShadow(
            color: (isClockedIn
                    ? const Color(0xFFE11D48)
                    : const Color(0xFF059669))
                .withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onToggle,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          minimumSize: const Size(130, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isClockedIn ? Icons.logout_rounded : Icons.login_rounded,
                size: 18),
            const SizedBox(width: 8),
            Text(
              isClockedIn
                  ? langNotifier.translate('clock_out')
                  : langNotifier.translate('clock_in'),
              style: AppTextStyles.button.copyWith(
                  fontSize: 13,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
