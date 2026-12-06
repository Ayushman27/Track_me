import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/attendance_provider.dart';
import '../../data/models/attendance_day_model.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class AttendanceCalendarScreen extends ConsumerStatefulWidget {
  const AttendanceCalendarScreen({super.key});

  @override
  ConsumerState<AttendanceCalendarScreen> createState() => _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState extends ConsumerState<AttendanceCalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final attendanceDataAsync = ref.watch(attendanceDataProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('attendance_history')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: attendanceDataAsync.when(
        data: (attendanceData) => SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            children: [
              _buildCalendar(attendanceData, isDark),
              const SizedBox(height: 32),
              _buildLegend(isDark, langNotifier),
              const SizedBox(height: 32),
              if (_selectedDay != null) 
                _buildDayDetails(attendanceData[_selectedDay!], isDark, langNotifier)
              else
                _buildEmptySelection(isDark, langNotifier),
            ],
          ),
        ),
        loading: () => const AppLoadingIndicator(),
        error: (err, stack) => Center(
          child: Text(langNotifier.translate('error_loading_history').replaceAll('{err}', err.toString()), style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error)),
        ),
      ),
    );
  }

  Widget _buildCalendar(Map<DateTime, AttendanceDayModel> data, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.only(bottom: 12), // Add padding to prevent cut-off
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        rowHeight: 52, // Explicitly set row height
        daysOfWeekHeight: 40,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
            _focusedDay = focusedDay;
          });
        },
        onFormatChanged: (format) => setState(() => _calendarFormat = format),
        onPageChanged: (focusedDay) => _focusedDay = focusedDay,
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle),
          todayTextStyle: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          selectedDecoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          outsideDaysVisible: false,
          defaultTextStyle: TextStyle(color: isDark ? AppColors.white : AppColors.black),
          weekendTextStyle: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.grey400),
        ),
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold),
          leftChevronIcon: Icon(Icons.chevron_left_rounded, color: isDark ? AppColors.white : AppColors.black),
          rightChevronIcon: Icon(Icons.chevron_right_rounded, color: isDark ? AppColors.white : AppColors.black),
        ),
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, focusedDay) {
            final date = DateTime(day.year, day.month, day.day);
            final status = data[date]?.status;
            
            if (status != null) {
              return Container(
                margin: const EdgeInsets.all(6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: status.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${day.day}',
                  style: AppTextStyles.labelSmall.copyWith(color: status.color, fontWeight: FontWeight.bold),
                ),
              );
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildLegend(bool isDark, LanguageNotifier langNotifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            langNotifier.translate('status_legend_caps'), 
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.bold, 
              letterSpacing: 1,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _LegendItem(color: AppColors.success, label: langNotifier.translate('present_label_camel')),
              _LegendItem(color: AppColors.warning, label: langNotifier.translate('half_day_label')),
              _LegendItem(color: AppColors.error, label: langNotifier.translate('absent_label_camel')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayDetails(AttendanceDayModel? model, bool isDark, LanguageNotifier langNotifier) {
    if (model == null) return _buildEmptySelection(isDark, langNotifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.white : AppColors.black, 
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.event_note_rounded, 
                    color: isDark ? AppColors.black : AppColors.white, 
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_formatDate(model.date), style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.bold)),
                    Text(langNotifier.translate('summary_for_the_day'), style: AppTextStyles.caption.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500)),
                  ],
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(),
            ),
            _DetailRow(label: langNotifier.translate('status_label'), value: langNotifier.translate(model.status.label.toLowerCase().replaceAll(' ', '_')), color: model.status.color, isDark: isDark),
            if (model.status != AttendanceStatus.absent) ...[
              _DetailRow(label: langNotifier.translate('clock_in_label'), value: model.clockIn ?? '--:--', isDark: isDark),
              _DetailRow(label: langNotifier.translate('clock_out_label'), value: model.clockOut ?? '--:--', isDark: isDark),
              _DetailRow(label: langNotifier.translate('productivity_label'), value: langNotifier.translate('tasks_completed_count').replaceAll('{completed}', model.completedTasks.toString()).replaceAll('{total}', model.totalTasks.toString()), isDark: isDark),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySelection(bool isDark, LanguageNotifier langNotifier) {
    return Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        children: [
          Icon(Icons.calendar_month_outlined, size: 48, color: isDark ? AppColors.grey800 : AppColors.grey200),
          const SizedBox(height: 16),
          Text(
            langNotifier.translate('select_date_attendance_logs'),
            style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, fontSize: 11)),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final bool isDark;
  const _DetailRow({required this.label, required this.value, this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey600)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.bodyMedium.copyWith(
                color: color ?? (isDark ? AppColors.white : AppColors.black),
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
