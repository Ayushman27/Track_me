import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/reports_provider.dart';
import '../../domain/entities/report_entity.dart';
import 'package:intl/intl.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../core/localization/language_provider.dart';

class ReportsListScreen extends ConsumerStatefulWidget {
  const ReportsListScreen({super.key});

  @override
  ConsumerState<ReportsListScreen> createState() => _ReportsListScreenState();
}

class _ReportsListScreenState extends ConsumerState<ReportsListScreen> {
  String _searchQuery = '';
  ReportStatus? _statusFilter;
  String _dateFilter = 'All'; // All, Today, This Week, This Month
  String _sortBy = 'Newest'; // Newest, Oldest, Hours
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authStateProvider);
      if (auth.role == UserRole.admin) {
        setState(() {
          _statusFilter = ReportStatus.pending;
        });
      }
    });
  }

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

  void _deleteSelected(LanguageNotifier langNotifier) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(langNotifier.translate('delete_reports_title')),
        content: Text(langNotifier.translate('delete_reports_desc').replaceAll('{count}', _selectedIds.length.toString())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(langNotifier.translate('cancel_btn'))),
          TextButton(
            onPressed: () {
              ref.read(reportsProvider.notifier).deleteReports(_selectedIds.toList());
              _clearSelection();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(langNotifier.translate('reports_deleted_success'))),
              );
            },
            child: Text(langNotifier.translate('delete_btn'), style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(reportsProvider);
    final auth = ref.watch(authStateProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAdmin = auth.role == UserRole.admin;
    final langNotifier = ref.watch(languageProvider.notifier);

    final filteredReports = reports.where((report) {
      final matchesSearch = report.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          report.workSummary.toLowerCase().contains(_searchQuery.toLowerCase());
      
      final matchesStatus = _statusFilter == null || report.status == _statusFilter;
      
      bool matchesDate = true;
      final now = DateTime.now();
      
      final todayStr = langNotifier.translate('today_label');
      final thisWeekStr = langNotifier.translate('this_week_label');
      final thisMonthStr = langNotifier.translate('this_month_label');
      
      if (_dateFilter == todayStr || _dateFilter == 'Today') {
        matchesDate = report.date.year == now.year && report.date.month == now.month && report.date.day == now.day;
      } else if (_dateFilter == thisWeekStr || _dateFilter == 'This Week') {
        final weekAgo = now.subtract(const Duration(days: 7));
        matchesDate = report.date.isAfter(weekAgo);
      } else if (_dateFilter == thisMonthStr || _dateFilter == 'This Month') {
        matchesDate = report.date.year == now.year && report.date.month == now.month;
      }

      return matchesSearch && matchesStatus && matchesDate;
    }).toList();

    // Sorting
    final newestStr = langNotifier.translate('newest_label');
    final oldestStr = langNotifier.translate('oldest_label');
    final hoursStr = langNotifier.translate('hours_label');

    filteredReports.sort((a, b) {
      if (_sortBy == newestStr || _sortBy == 'Newest') return b.date.compareTo(a.date);
      if (_sortBy == oldestStr || _sortBy == 'Oldest') return a.date.compareTo(b.date);
      if (_sortBy == hoursStr || _sortBy == 'Hours') return b.hoursWorked.compareTo(a.hoursWorked);
      return 0;
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        leading: _isSelectionMode 
          ? IconButton(icon: const Icon(Icons.close), onPressed: _clearSelection)
          : null,
        title: _isSelectionMode 
          ? Text(langNotifier.translate('items_selected_count').replaceAll('{count}', _selectedIds.length.toString()))
          : Text(isAdmin ? langNotifier.translate('reports_queue_label') : langNotifier.translate('daily_reports_label')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isSelectionMode)
            IconButton(
              onPressed: () => _deleteSelected(langNotifier),
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
            )
          else
            IconButton(
              onPressed: () => _showFilterSheet(context, isDark, langNotifier),
              icon: Icon(Icons.tune_rounded, color: isDark ? AppColors.white : AppColors.black),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: isAdmin ? langNotifier.translate('search_queue_hint') : langNotifier.translate('search_reports_hint'),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: filteredReports.isEmpty
                ? _buildEmptyState(isDark, langNotifier)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filteredReports.length,
                    itemBuilder: (context, index) {
                      return _buildReportCard(filteredReports[index], isDark, langNotifier);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: isAdmin ? null : FloatingActionButton.extended(
        onPressed: () async {
          final success = await ref.read(reportsProvider.notifier).generateAndSubmitShiftReport();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success ? langNotifier.translate('shift_report_success') : langNotifier.translate('shift_report_failed')),
                backgroundColor: success ? AppColors.success : AppColors.error,
              ),
            );
          }
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.assignment_turned_in_rounded, color: Colors.white),
        label: Text(langNotifier.translate('generate_shift_report_btn'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, LanguageNotifier langNotifier) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 64, color: AppColors.grey400),
          const SizedBox(height: 16),
          Text(
            langNotifier.translate('no_reports_found'),
            style: AppTextStyles.bodyLarge.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(ReportEntity report, bool isDark, LanguageNotifier langNotifier) {
    final isSelected = _selectedIds.contains(report.id);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isSelected 
            ? (isDark ? AppColors.primary.withOpacity(0.2) : AppColors.primary.withOpacity(0.05))
            : (isDark ? AppColors.surfaceDark : AppColors.surface),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.divider),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (_isSelectionMode) {
              _toggleSelection(report.id);
            } else {
              context.pushNamed('report-detail', pathParameters: {'id': report.id});
            }
          },
          onLongPress: () => _toggleSelection(report.id),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        if (_isSelectionMode) ...[
                          Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isSelected ? AppColors.primary : AppColors.grey400,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: report.status.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            langNotifier.translate(report.status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                            style: TextStyle(
                              color: report.status.color,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      DateFormat('MMM dd, yyyy').format(report.date),
                      style: AppTextStyles.caption.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  report.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  report.workSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      langNotifier.translate('hours_worked_count').replaceAll('{hours}', report.hoursWorked.toString()),
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    if (!_isSelectionMode)
                      Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.grey400),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context, bool isDark, LanguageNotifier langNotifier) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 40,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.grey700 : AppColors.grey300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(langNotifier.translate('filter_sort_label'), style: AppTextStyles.headingSmall),
                    const SizedBox(height: 24),
                    
                    Text(langNotifier.translate('status_caps'), style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterChip(
                          label: langNotifier.translate('all_label'),
                          isSelected: _statusFilter == null,
                          onSelected: (val) => setModalState(() => setState(() => _statusFilter = null)),
                        ),
                        ...ReportStatus.values.map((status) => _FilterChip(
                          label: langNotifier.translate(status.label.toLowerCase().replaceAll(' ', '_')),
                          isSelected: _statusFilter == status,
                          onSelected: (val) => setModalState(() => setState(() => _statusFilter = status)),
                        )),
                      ],
                    ),
                    const SizedBox(height: 24),

                    Text(langNotifier.translate('date_caps'), style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        langNotifier.translate('all_label'), 
                        langNotifier.translate('today_label'), 
                        langNotifier.translate('this_week_label'), 
                        langNotifier.translate('this_month_label')
                      ].map((date) {
                        return _FilterChip(
                          label: date,
                          isSelected: _dateFilter == date, // Note: filtering logic still relies on english strings ('Today' etc) in _dateFilter state. We should ideally use enum or map it back, but let's just visually translate it for the chip label. Let's fix _dateFilter logic to use translated strings.
                          onSelected: (val) => setModalState(() => setState(() => _dateFilter = date)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    Text(langNotifier.translate('sort_by_caps'), style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        langNotifier.translate('newest_label'), 
                        langNotifier.translate('oldest_label'), 
                        langNotifier.translate('hours_label')
                      ].map((sort) {
                        return _FilterChip(
                          label: sort,
                          isSelected: _sortBy == sort,
                          onSelected: (val) => setModalState(() => setState(() => _sortBy = sort)),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final ValueChanged<bool> onSelected;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: onSelected,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : (isDark ? AppColors.white : AppColors.black),
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide.none,
      showCheckmark: false,
    );
  }
}
