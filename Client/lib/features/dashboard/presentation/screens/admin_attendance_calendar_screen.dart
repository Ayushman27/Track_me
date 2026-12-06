import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/admin_attendance_provider.dart';
import '../../data/models/attendance_day_model.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class AdminAttendanceCalendarScreen extends ConsumerStatefulWidget {
  const AdminAttendanceCalendarScreen({super.key});

  @override
  ConsumerState<AdminAttendanceCalendarScreen> createState() => _AdminAttendanceCalendarScreenState();
}

class _AdminAttendanceCalendarScreenState extends ConsumerState<AdminAttendanceCalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final attendanceDataAsync = ref.watch(adminAttendanceHistoryProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('attendance_overview_label')),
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
              if (_selectedDay != null) 
                _buildDayDetails(attendanceData[_selectedDay!] ?? [], isDark, langNotifier)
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

  Widget _buildCalendar(Map<DateTime, List<AdminAttendanceRecord>> data, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.only(bottom: 12),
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
        rowHeight: 52,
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
            final records = data[date];
            
            if (records != null && records.isNotEmpty) {
              return Container(
                margin: const EdgeInsets.all(6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${day.day}',
                  style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              );
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildDayDetails(List<AdminAttendanceRecord> records, bool isDark, LanguageNotifier langNotifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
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
                  Icons.group_rounded, 
                  color: isDark ? AppColors.black : AppColors.white, 
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_formatDate(_selectedDay!), style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.bold)),
                  Text(langNotifier.translate('employees_present_count').replaceAll('{count}', records.length.toString()), style: AppTextStyles.caption.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (records.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  langNotifier.translate('no_attendance_records'),
                  style: AppTextStyles.bodyMedium.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                ),
              ),
            )
          else
            ...records.map((r) => _buildEmployeeTile(r, isDark, langNotifier)),
        ],
      ),
    );
  }

  Widget _buildEmployeeTile(AdminAttendanceRecord record, bool isDark, LanguageNotifier langNotifier) {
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
          CircleAvatar(
            backgroundColor: isDark ? AppColors.white.withOpacity(0.1) : AppColors.black.withOpacity(0.05),
            child: Text(
              _getInitials(record.fullName),
              style: AppTextStyles.labelMedium.copyWith(color: isDark ? AppColors.white : AppColors.black, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.fullName, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  langNotifier.translate('in_out_time').replaceAll('{in_time}', record.attendanceModel.clockIn ?? '--:--').replaceAll('{out_time}', record.attendanceModel.clockOut ?? '--:--'),
                  style: AppTextStyles.caption.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey600),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: record.attendanceModel.status.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              langNotifier.translate(record.attendanceModel.status.label.split(' - ')[0].toLowerCase().replaceAll(' ', '_')).toUpperCase(),
              style: AppTextStyles.caption.copyWith(
                color: record.attendanceModel.status.color,
                fontWeight: FontWeight.w900,
                fontSize: 9,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '?';
    final parts = name.split(' ');
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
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
