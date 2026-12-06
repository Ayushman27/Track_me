import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class DailyReportsScreen extends StatefulWidget {
  const DailyReportsScreen({super.key});

  @override
  State<DailyReportsScreen> createState() => _DailyReportsScreenState();
}

class _DailyReportsScreenState extends State<DailyReportsScreen> with TickerProviderStateMixin {
  late AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Performance Report'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(onPressed: () {}, icon: Icon(Icons.share_rounded, color: isDark ? AppColors.white : AppColors.black)),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryGrid(isDark),
            const SizedBox(height: 32),
            _buildSectionHeader('ATTENDANCE LOGS', isDark),
            _buildAttendanceCard(isDark),
            const SizedBox(height: 32),
            _buildSectionHeader('TASK PROGRESSION', isDark),
            _buildTaskProgressCard(isDark),
            const SizedBox(height: 32),
            _buildSectionHeader('ACTIVITY TIMELINE', isDark),
            _buildActivityTimeline(isDark),
          ],
        ),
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

  Widget _buildSummaryGrid(bool isDark) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: [
        _buildStatItem('WORK DURATION', '07:15', Icons.timer_outlined, AppColors.primary, isDark),
        _buildStatItem('COMPLETION', '80%', Icons.checklist_rounded, AppColors.success, isDark),
        _buildStatItem('ACTIVE TASKS', '2', Icons.pending_actions_rounded, AppColors.warning, isDark),
        _buildStatItem('ACCOUNT STATUS', 'ACTIVE', Icons.shield_outlined, AppColors.info, isDark),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 4),
          Text(
            label, 
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

  Widget _buildAttendanceCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildAttendanceItem(Icons.login_rounded, 'CHECK IN', '09:00 AM', AppColors.success, isDark),
              _buildAttendanceItem(Icons.logout_rounded, 'CHECK OUT', '--:--', isDark ? AppColors.textSecondaryDark : AppColors.grey400, isDark),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: isDark ? AppColors.dividerDark : AppColors.divider),
          ),
          Row(
            children: [
              _buildAttendanceItem(Icons.coffee_rounded, 'BREAK TIME', '00:45', AppColors.warning, isDark),
              _buildAttendanceItem(Icons.schedule_rounded, 'NET HOURS', '07:15', AppColors.primary, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceItem(IconData icon, String label, String value, Color color, bool isDark) {
    return Expanded(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1), 
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label, 
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 9, 
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                  ),
                ),
                Text(
                  value, 
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.white : AppColors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskProgressCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        children: [
          _buildCircularIndicator(0.8, '80%', 'OVERALL', isDark),
          const SizedBox(width: 32),
          Expanded(
            child: Column(
              children: [
                _buildProgressBar('Completed', 0.8, AppColors.success, isDark),
                const SizedBox(height: 16),
                _buildProgressBar('Active', 0.1, AppColors.primary, isDark),
                const SizedBox(height: 16),
                _buildProgressBar('Pending', 0.1, AppColors.warning, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularIndicator(double progress, String value, String label, bool isDark) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 80,
          height: 80,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 8,
            backgroundColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w900)),
            Text(
              label, 
              style: AppTextStyles.caption.copyWith(
                fontSize: 8, 
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressBar(String label, double progress, Color color, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label, 
              style: AppTextStyles.caption.copyWith(
                fontSize: 10, 
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
              ),
            ),
            Text('${(progress * 100).toInt()}%', style: AppTextStyles.labelSmall.copyWith(fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTimeline(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          _buildTimelineItem('Clocked In', '09:00 AM', Icons.login_rounded, AppColors.success, true, isDark),
          _buildTimelineItem('Location Verified', '09:15 AM', Icons.location_on_rounded, AppColors.primary, true, isDark),
          _buildTimelineItem('Task #122 Started', '09:30 AM', Icons.play_arrow_rounded, AppColors.info, true, isDark),
          _buildTimelineItem('Task #122 Completed', '11:00 AM', Icons.check_circle_rounded, AppColors.success, false, isDark),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(String title, String time, IconData icon, Color color, bool isNotLast, bool isDark) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 14, color: color),
              ),
              if (isNotLast)
                Expanded(
                  child: Container(width: 1, color: isDark ? AppColors.borderDark : AppColors.divider),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    time, 
                    style: AppTextStyles.caption.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
