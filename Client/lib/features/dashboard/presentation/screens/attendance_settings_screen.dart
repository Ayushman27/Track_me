import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/organization_settings.dart';
import '../providers/settings_provider.dart';
import '../../../../core/localization/language_provider.dart';

class AttendanceSettingsScreen extends ConsumerWidget {
  const AttendanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(organizationSettingsProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('attendance_settings_title')),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionHeader(langNotifier.translate('work_hours_timing'), isDark),
          _buildTimingTile(
            context,
            langNotifier.translate('office_start_time'),
            settings.officeStartTime,
            Icons.access_time_rounded,
            isDark,
            (time) => ref.read(organizationSettingsProvider.notifier).updateSettings(
              settings.copyWith(officeStartTime: time),
            ),
          ),
          _buildTimingTile(
            context,
            langNotifier.translate('office_end_time'),
            settings.officeEndTime,
            Icons.timer_off_rounded,
            isDark,
            (time) => ref.read(organizationSettingsProvider.notifier).updateSettings(
              settings.copyWith(officeEndTime: time),
            ),
          ),
          _buildTimingTile(
            context,
            langNotifier.translate('break_start_time'),
            settings.breakStartTime,
            Icons.restaurant_rounded,
            isDark,
            (time) => ref.read(organizationSettingsProvider.notifier).updateSettings(
              settings.copyWith(breakStartTime: time),
            ),
          ),
          _buildTimingTile(
            context,
            langNotifier.translate('break_end_time'),
            settings.breakEndTime,
            Icons.keyboard_return_rounded,
            isDark,
            (time) => ref.read(organizationSettingsProvider.notifier).updateSettings(
              settings.copyWith(breakEndTime: time),
            ),
          ),
          const SizedBox(height: 24),
          _buildSectionHeader(langNotifier.translate('geofencing'), isDark),
          _buildGeofenceTile(
            context,
            langNotifier.translate('office_radius'),
            '${settings.geofenceRadius.toInt()} meters',
            Icons.explore_outlined,
            isDark,
            () {
              // Mock implementation for changing radius
              _showRadiusDialog(context, ref, settings, langNotifier);
            },
          ),
          const SizedBox(height: 24),
          _buildSectionHeader(langNotifier.translate('working_days'), isDark),
          _buildWorkingDaysTile(context, settings, isDark, ref, langNotifier),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  void _showRadiusDialog(BuildContext context, WidgetRef ref, OrganizationSettings settings, LanguageNotifier langNotifier) {
    final controller = TextEditingController(text: settings.geofenceRadius.toInt().toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(langNotifier.translate('set_office_radius')),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: 'meters'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(langNotifier.translate('cancel_caps'))),
          TextButton(
            onPressed: () {
              final radius = double.tryParse(controller.text) ?? settings.geofenceRadius;
              ref.read(organizationSettingsProvider.notifier).updateSettings(
                settings.copyWith(geofenceRadius: radius),
              );
              Navigator.pop(context);
            }, 
            child: Text(langNotifier.translate('ok_caps')),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(title.toUpperCase(), style: AppTextStyles.caption.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: AppColors.primary,
      )),
    );
  }

  Widget _buildTimingTile(BuildContext context, String title, String time, IconData icon, bool isDark, Function(String) onTimeChanged) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: AppTextStyles.labelMedium),
        trailing: Text(time, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
        onTap: () async {
          final parts = time.split(':');
          final selectedTime = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
          );
          if (selectedTime != null) {
            onTimeChanged('${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}');
          }
        },
      ),
    );
  }

  Widget _buildGeofenceTile(BuildContext context, String title, String value, IconData icon, bool isDark, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.warning),
        title: Text(title, style: AppTextStyles.labelMedium),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            const Icon(Icons.edit_rounded, size: 16, color: AppColors.grey400),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildWorkingDaysTile(BuildContext context, OrganizationSettings settings, bool isDark, WidgetRef ref, LanguageNotifier langNotifier) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(langNotifier.translate('select_working_days'), style: AppTextStyles.bodySmall),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (index) {
                final dayNum = index + 1;
                final isSelected = settings.workingDays.contains(dayNum);
                return GestureDetector(
                  onTap: () {
                    final newDays = List<int>.from(settings.workingDays);
                    if (isSelected) {
                      if (newDays.length > 1) newDays.remove(dayNum);
                    } else {
                      newDays.add(dayNum);
                    }
                    ref.read(organizationSettingsProvider.notifier).updateSettings(
                      settings.copyWith(workingDays: newDays),
                    );
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : (isDark ? AppColors.surfaceVariantDark : AppColors.grey100),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        days[index],
                        style: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.grey700),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
