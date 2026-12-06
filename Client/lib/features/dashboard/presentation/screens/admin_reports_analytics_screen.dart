import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../reports/presentation/providers/reports_provider.dart';
import '../../../reports/domain/entities/report_entity.dart';
import '../../../reports/utils/pdf_report_generator.dart';
import '../providers/analytics_provider.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class AdminReportsAnalyticsScreen extends ConsumerStatefulWidget {
  const AdminReportsAnalyticsScreen({super.key});

  @override
  ConsumerState<AdminReportsAnalyticsScreen> createState() => _AdminReportsAnalyticsScreenState();
}

class _AdminReportsAnalyticsScreenState extends ConsumerState<AdminReportsAnalyticsScreen> {
  final Set<String> _selectedIds = {};
  DateTime? _selectedArchiveDate;

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
    });
  }

  void _deleteSelected(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Text('Delete Reports', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text('Are you sure you want to delete the ${_selectedIds.length} selected reports from the archive? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () async {
              final idsToDelete = _selectedIds.toList();
              _clearSelection();
              Navigator.pop(dialogContext);

              await ref.read(reportsProvider.notifier).deleteReports(idsToDelete);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: const [
                        Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Reports deleted successfully',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.green.shade600,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.all(20),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalDateBar(bool isDark) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final List<DateTime> dateBarDays = List.generate(14, (index) {
      final date = now.subtract(Duration(days: index));
      return DateTime(date.year, date.month, date.day);
    });

    return Container(
      height: 55,
      margin: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          // Calendar Icon button to pick custom date
          Container(
            width: 48,
            height: 48,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: _selectedArchiveDate != null ? AppColors.primary.withOpacity(0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _selectedArchiveDate != null ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.divider),
              ),
            ),
            child: IconButton(
              icon: Icon(
                Icons.calendar_today_rounded, 
                color: _selectedArchiveDate != null ? AppColors.primary : (isDark ? AppColors.white : AppColors.black),
                size: 18,
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedArchiveDate ?? DateTime.now(),
                  firstDate: DateTime(2025),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() {
                    _selectedArchiveDate = DateTime(picked.year, picked.month, picked.day);
                  });
                }
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: dateBarDays.length,
              itemBuilder: (context, index) {
                final date = dateBarDays[index];
                final isToday = date.isAtSameMomentAs(today);
                final isSelected = _selectedArchiveDate != null && 
                    _selectedArchiveDate!.year == date.year &&
                    _selectedArchiveDate!.month == date.month &&
                    _selectedArchiveDate!.day == date.day;

                final dayLabel = isToday ? 'TODAY' : DateFormat('dd MMM').format(date).toUpperCase();
                final weekDayLabel = DateFormat('E').format(date).toUpperCase();

                final activeColor = AppColors.primary;
                final bgColor = isSelected ? activeColor.withOpacity(0.12) : Colors.transparent;
                final borderColor = isSelected ? activeColor : (isDark ? AppColors.borderDark : AppColors.divider);

                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedArchiveDate = null; // Clear filter to show all
                        } else {
                          _selectedArchiveDate = date;
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 55,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            weekDayLabel,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: isSelected 
                                  ? activeColor 
                                  : (isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DateFormat('dd').format(date),
                            style: AppTextStyles.labelSmall.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: isSelected 
                                  ? activeColor 
                                  : (isDark ? AppColors.white : AppColors.black),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reports = ref.watch(reportsProvider);
    final analyticsAsync = ref.watch(adminAnalyticsProvider);
    final pendingReports = reports.where((r) => r.status == ReportStatus.pending).toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSelection,
              )
            : null,
        title: _isSelectionMode
            ? Text('${_selectedIds.length} Selected')
            : const Text('Reports & Analytics'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              onPressed: () => _deleteSelected(context),
              tooltip: 'Delete Selected',
            )
          else
            IconButton(
              onPressed: () => context.push(AppRoutes.reports),
              icon: const Icon(Icons.list_alt_rounded),
              tooltip: 'All Reports',
            ),
        ],
      ),
      body: analyticsAsync.when(
        data: (analytics) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildQuickAnalyticsGrid(isDark, analytics),
              const SizedBox(height: 32),
              if (pendingReports.isNotEmpty) ...[
                _buildSectionHeader('PENDING APPROVAL', isDark),
                ...pendingReports.take(3).map((report) => _buildPendingReportItem(context, report, isDark)),
                if (pendingReports.length > 3)
                  Center(
                    child: TextButton(
                      onPressed: () => context.push(AppRoutes.reports),
                      child: const Text('View All Pending'),
                    ),
                  ),
              ] else ...[
                _buildSectionHeader('PENDING APPROVAL', isDark),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline_rounded, color: AppColors.success.withOpacity(0.5), size: 32),
                      const SizedBox(height: 12),
                      Text(
                        'All reports cleared!',
                        style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'No reports awaiting approval.',
                        style: AppTextStyles.caption.copyWith(color: AppColors.grey500),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              _buildSectionHeader('PERFORMANCE TRENDS', isDark),
              _buildPerformanceChart(isDark, analytics['weeklyTrends'] ?? []),
              const SizedBox(height: 32),
              _buildSectionHeader('REPORTS ARCHIVE', isDark),
              _buildHorizontalDateBar(isDark),
              if (reports.where((r) => r.status == ReportStatus.approved || r.status == ReportStatus.rejected).isEmpty)
                _buildEmptyArchiveItem(isDark)
              else
                ...(() {
                  final archiveReports = reports
                      .where((r) => r.status == ReportStatus.approved || r.status == ReportStatus.rejected)
                      .toList();
                  
                  final filteredArchiveReports = _selectedArchiveDate == null
                      ? archiveReports
                      : archiveReports.where((r) {
                          final rDate = DateTime(r.date.year, r.date.month, r.date.day);
                          return rDate.isAtSameMomentAs(_selectedArchiveDate!);
                        }).toList();

                  if (filteredArchiveReports.isEmpty) {
                    return <Widget>[_buildEmptyFilterState(isDark)];
                  }

                  return filteredArchiveReports
                      .map((report) => _buildReportItem(
                            context,
                            report,
                            isDark,
                          ))
                      .toList();
                }()),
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
          fontSize: 10,
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
        ),
      ),
    );
  }

  Widget _buildQuickAnalyticsGrid(bool isDark, Map<String, dynamic> analytics) {
    final reports = analytics['reports'];
    final tasks = analytics['tasks'];
    
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.25,
      children: [
        _buildAnalyticsCard('Total Reports', '${reports['total']}', Icons.description_outlined, AppColors.primary, isDark),
        _buildAnalyticsCard('Pending', '${reports['pending']}', Icons.pending_actions_rounded, AppColors.warning, isDark),
        _buildAnalyticsCard('Task Rate', '${tasks['completionRate']}%', Icons.bolt_rounded, AppColors.info, isDark),
        _buildAnalyticsCard('Overdue', '${tasks['overdue']}', Icons.timer_off_rounded, AppColors.error, isDark),
      ],
    );
  }

  Widget _buildAnalyticsCard(String label, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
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
          Text(value, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(), 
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

  Widget _buildPendingReportItem(BuildContext context, ReportEntity report, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: ListTile(
        onTap: () => context.pushNamed('report-detail', pathParameters: {'id': report.id}),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.warning.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.timer_rounded, color: AppColors.warning, size: 20),
        ),
        title: Text(report.title, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold)),
        subtitle: Text(
          DateFormat('MMM dd, yyyy').format(report.date),
          style: AppTextStyles.caption.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }

  Widget _buildPerformanceChart(bool isDark, List<dynamic> trends) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('System Performance', style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold)),
              const Icon(Icons.auto_graph_rounded, color: AppColors.primary, size: 20),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark.withOpacity(0.3) : AppColors.grey50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: trends.isEmpty
              ? const Center(child: Text('No trend data available', style: AppTextStyles.caption))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: trends.map((val) {
                    final double heightFactor = (val as num).toDouble() / 100;
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${val.toInt()}%', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Container(
                          width: 20,
                          height: 120 * heightFactor,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegend('Compliance', AppColors.primary),
              const SizedBox(width: 24),
              _buildLegend('Target (100%)', isDark ? AppColors.borderDark : AppColors.divider),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildReportItem(BuildContext context, ReportEntity report, bool isDark) {
    final status = report.status;
    final icon = status == ReportStatus.approved ? Icons.verified_user_outlined : Icons.cancel_outlined;
    final date = DateFormat('MMM dd, yyyy').format(report.date);
    final isSelected = _selectedIds.contains(report.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isSelected 
            ? (isDark ? AppColors.primary.withOpacity(0.15) : AppColors.primary.withOpacity(0.08))
            : (isDark ? AppColors.surfaceDark : AppColors.surface),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected 
              ? AppColors.primary 
              : (isDark ? AppColors.borderDark : AppColors.divider),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (_isSelectionMode) {
                  _toggleSelection(report.id);
                } else {
                  context.pushNamed('report-detail', pathParameters: {'id': report.id});
                }
              },
              onLongPress: () {
                _toggleSelection(report.id);
              },
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular((status == ReportStatus.approved && !_isSelectionMode) ? 0 : 20),
                bottomRight: Radius.circular((status == ReportStatus.approved && !_isSelectionMode) ? 0 : 20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? AppColors.primary.withOpacity(0.2) 
                            : status.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isSelected ? Icons.check_circle_rounded : icon, 
                        color: isSelected ? AppColors.primary : status.color, 
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(report.title, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold)),
                          Text(
                            date,
                            style: AppTextStyles.caption.copyWith(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isSelectionMode)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: status.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.label.toUpperCase(),
                          style: TextStyle(color: status.color, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (status == ReportStatus.approved && !_isSelectionMode) ...[
            const Divider(height: 1, thickness: 1),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  PdfReportGenerator.generateAndExportApprovedReports(context, [report]);
                },
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.picture_as_pdf_outlined, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Export as PDF',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.error,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyArchiveItem(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.history_rounded, color: AppColors.grey400, size: 32),
          const SizedBox(height: 12),
          Text(
            'No history yet',
            style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            'Approved/Rejected reports appear here.',
            style: AppTextStyles.caption.copyWith(color: AppColors.grey500),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFilterState(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.calendar_today_rounded, color: AppColors.primary.withOpacity(0.5), size: 32),
          const SizedBox(height: 12),
          Text(
            'No reports on this date',
            style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Try selecting another date or clear the filter.',
            style: AppTextStyles.caption.copyWith(color: AppColors.grey500),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              setState(() {
                _selectedArchiveDate = null;
              });
            },
            child: const Text('Clear Filter', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildExportButton(String label, IconData icon, Color color, bool isDark, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w900,
                color: color,
                fontSize: 12,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
