import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/analytics_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import 'package:lottie/lottie.dart';

class ProductivityScreen extends ConsumerWidget {
  const ProductivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final productivityAsync = ref.watch(productivityProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Productivity Insights'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: productivityAsync.when(
        data: (productivity) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProductivityHero(productivity['today'], isDark),
              const SizedBox(height: 32),
              _buildSectionHeader('EFFICIENCY METRICS', isDark),
              _buildMetricsGrid(productivity, isDark),
              const SizedBox(height: 32),
              _buildSectionHeader('PRODUCTIVITY TREND', isDark),
              _buildTrendCard(List<double>.from(productivity['trend'].map((e) => (e as num).toDouble() / 100.0)), isDark),
              const SizedBox(height: 32),
              _buildSectionHeader('TASK EFFICIENCY', isDark),
              _buildEfficiencyStats(productivity, isDark),
              const SizedBox(height: 32),
            ],
          ),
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
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
        ),
      ),
    );
  }

  Widget _buildProductivityHero(int percentage, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "Today's Productivity",
            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            '$percentage%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'OPTIMAL PERFORMANCE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(Map<String, dynamic> data, bool isDark) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.4,
      children: [
        _buildMetricCard('Weekly Avg', '${data['weekly']}%', Lottie.asset('assets/Bar Chart.json', width: 72, height: 72, repeat: true), isDark),
        _buildMetricCard('Monthly Avg', '${data['monthly']}%', Icon(Icons.event_available_rounded, size: 48, color: AppColors.success), isDark),
        _buildMetricCard('Hours Worked', '${data['hoursWorked']}h', Icon(Icons.timer_outlined, size: 48, color: AppColors.primary), isDark),
        _buildMetricCard('Attendance', '${data['attendanceRate']}%', Lottie.asset('assets/Calender icon Lottie JSON animation.json', width: 72, height: 72, repeat: true), isDark),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, Widget iconWidget, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(value, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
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
          iconWidget,
        ],
      ),
    );
  }

  Widget _buildTrendCard(List<double> trend, bool isDark) {
    return Container(
      width: double.infinity,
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Weekly Trend',
                style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
              ),
              const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.grey400),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 100,
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(trend: trend, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((day) {
              return Text(
                day,
                style: AppTextStyles.caption.copyWith(fontSize: 8, fontWeight: FontWeight.bold),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEfficiencyStats(Map<String, dynamic> data, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildStatMiniCard(
            'Task Completion', 
            '${(data['taskCompletionRate'] as num).toInt()}%',
            Icons.check_circle_rounded, 
            isDark
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatMiniCard('Avg. Focus', '${data['averageFocusHours']}h', Icons.bolt_rounded, isDark),
        ),
      ],
    );
  }

  Widget _buildStatMiniCard(String label, String value, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(height: 16),
          Text(value, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> trend;
  final Color color;
  _TrendPainter({required this.trend, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (trend.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withOpacity(0.3), color.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    final double stepX = size.width / (trend.length - 1);
    
    path.moveTo(0, size.height * (1 - trend[0]));
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(0, size.height * (1 - trend[0]));

    for (int i = 1; i < trend.length; i++) {
      final x = i * stepX;
      final y = size.height * (1 - trend[i]);
      path.lineTo(x, y);
      fillPath.lineTo(x, y);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Draw points
    final pointPaint = Paint()..color = color;
    for (int i = 0; i < trend.length; i++) {
      canvas.drawCircle(Offset(i * stepX, size.height * (1 - trend[i])), 4, pointPaint);
      canvas.drawCircle(Offset(i * stepX, size.height * (1 - trend[i])), 2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
