import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../providers/task_provider.dart';
import '../../data/models/task_model.dart';
import '../../../../core/localization/language_provider.dart';

class AdminTaskManagementScreen extends ConsumerStatefulWidget {
  const AdminTaskManagementScreen({super.key});

  @override
  ConsumerState<AdminTaskManagementScreen> createState() => _AdminTaskManagementScreenState();
}

class _AdminTaskManagementScreenState extends ConsumerState<AdminTaskManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  // Multiple filters
  TaskType? _filterType;
  TaskStatus? _filterStatus;
  TaskPriority? _filterPriority;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _filterType = null;
      _filterStatus = null;
      _filterPriority = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final allTasks = ref.watch(taskProvider);
    final langNotifier = ref.watch(languageProvider.notifier);
    
    // Complex Filtering
    final filteredTasks = allTasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(_searchQuery.toLowerCase()) || 
                           (task.assignedToName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
      if (!matchesSearch) return false;

      if (_filterType != null && task.type != _filterType) return false;
      if (_filterStatus != null && task.effectiveStatus != _filterStatus) return false;
      if (_filterPriority != null && task.priority != _filterPriority) return false;
      
      return true;
    }).toList();

    // Stats
    final totalAssigned = allTasks.where((t) => t.type == TaskType.assigned).length;
    final pending = allTasks.where((t) => t.effectiveStatus == TaskStatus.pending).length;
    final inProgress = allTasks.where((t) => t.effectiveStatus == TaskStatus.inProgress).length;
    final completed = allTasks.where((t) => t.effectiveStatus == TaskStatus.completed).length;
    final overdue = allTasks.where((t) => t.effectiveStatus == TaskStatus.overdue).length;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('admin_task_board')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _showFilterDialog(langNotifier),
            icon: Badge(
              isLabelVisible: _filterType != null || _filterStatus != null || _filterPriority != null,
              child: Icon(Icons.tune_rounded, color: isDark ? AppColors.white : AppColors.black),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: langNotifier.translate('search_tasks_employees'),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatOverview(totalAssigned, pending, inProgress, completed, overdue, isDark, langNotifier),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionHeader(langNotifier.translate('assigned_tasks'), isDark),
                      if (filteredTasks.length != allTasks.length)
                        TextButton(onPressed: _resetFilters, child: Text(langNotifier.translate('clear_filters'), style: const TextStyle(fontSize: 10))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (filteredTasks.isEmpty)
                    _buildEmptyState(isDark, langNotifier)
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredTasks.length,
                      itemBuilder: (context, index) => _AdminTaskCard(task: filteredTasks[index], isDark: isDark, langNotifier: langNotifier),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.addTask, extra: {'isPersonal': false}),
        backgroundColor: isDark ? AppColors.white : AppColors.black,
        foregroundColor: isDark ? AppColors.black : AppColors.white,
        icon: const Icon(Icons.add_task_rounded),
        label: Text(langNotifier.translate('new_assignment')),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, LanguageNotifier langNotifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(Icons.assignment_outlined, size: 48, color: isDark ? AppColors.grey800 : AppColors.grey200),
            const SizedBox(height: 16),
            Text(langNotifier.translate('no_tasks_match_criteria'), style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey500)),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog(LanguageNotifier langNotifier) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppColors.backgroundDark : AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.grey200, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(langNotifier.translate('filter_tasks'), style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.w800)),
                  TextButton(
                    onPressed: () {
                      _resetFilters();
                      Navigator.pop(context);
                    },
                    child: Text(langNotifier.translate('reset_all')),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildFilterSection(langNotifier.translate('task_type')),
              Wrap(
                spacing: 8,
                children: TaskType.values.map((type) {
                  final isSelected = _filterType == type;
                  return ChoiceChip(
                    label: Text(langNotifier.translate(type.label.toLowerCase().split(' ')[0])),
                    selected: isSelected,
                    onSelected: (val) => setState(() => _filterType = val ? type : null),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              _buildFilterSection(langNotifier.translate('status')),
              Wrap(
                spacing: 8,
                children: TaskStatus.values.map((status) {
                  final isSelected = _filterStatus == status;
                  return ChoiceChip(
                    label: Text(langNotifier.translate(status.label.toLowerCase().replaceAll(' ', '_'))),
                    selected: isSelected,
                    onSelected: (val) => setState(() => _filterStatus = val ? status : null),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              _buildFilterSection(langNotifier.translate('priority')),
              Wrap(
                spacing: 8,
                children: TaskPriority.values.map((priority) {
                  final isSelected = _filterPriority == priority;
                  return ChoiceChip(
                    label: Text(langNotifier.translate(priority.label.toLowerCase())),
                    selected: isSelected,
                    onSelected: (val) => setState(() => _filterPriority = val ? priority : null),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
                child: Text(langNotifier.translate('apply_filters')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title, 
        style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, fontSize: 9, letterSpacing: 1),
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

  Widget _buildStatOverview(int total, int pending, int inProgress, int completed, int overdue, bool isDark, LanguageNotifier langNotifier) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.0,
      children: [
        _buildStatCard(langNotifier.translate('assigned_caps'), total.toString(), AppColors.primary, isDark),
        _buildStatCard(langNotifier.translate('pending_caps'), pending.toString(), AppColors.warning, isDark),
        _buildStatCard(langNotifier.translate('in_progress_caps'), inProgress.toString(), AppColors.info, isDark),
        _buildStatCard(langNotifier.translate('completed_caps'), completed.toString(), AppColors.success, isDark),
        _buildStatCard(langNotifier.translate('overdue_caps'), overdue.toString(), AppColors.error, isDark),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value.padLeft(2, '0'),
            style: AppTextStyles.headingSmall.copyWith(color: color, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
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
    );
  }
}

class _AdminTaskCard extends StatelessWidget {
  final TaskModel task;
  final bool isDark;
  final LanguageNotifier langNotifier;
  const _AdminTaskCard({required this.task, required this.isDark, required this.langNotifier});

  @override
  Widget build(BuildContext context) {
    final status = task.effectiveStatus;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push(AppRoutes.taskDetail.replaceAll(':id', task.id)),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildPriorityBadge(task.priority, langNotifier),
                    Text(
                      _formatDueText(task.dueDate, langNotifier), 
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold, 
                        fontSize: 9,
                        color: task.isOverdue ? AppColors.error : (isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(task.title, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 14, color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${task.type == TaskType.personal ? langNotifier.translate("personal_caps") : langNotifier.translate("assigned_to_caps")}: ${(task.assignedToName ?? task.assignedTo).toUpperCase()}', 
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w800, 
                          fontSize: 9,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.grey700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: task.progress,
                          minHeight: 6,
                          backgroundColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
                          valueColor: AlwaysStoppedAnimation<Color>(status.color),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text('${(task.progress * 100).toInt()}%', style: AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider()),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: status.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          Icon(status.icon, size: 10, color: status.color),
                          const SizedBox(width: 6),
                          Text(langNotifier.translate(status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(), style: TextStyle(color: status.color, fontWeight: FontWeight.w900, fontSize: 8)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => context.push(AppRoutes.taskDetail.replaceAll(':id', task.id)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? AppColors.white : AppColors.black,
                        foregroundColor: isDark ? AppColors.black : AppColors.white,
                        minimumSize: const Size(90, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Text(langNotifier.translate('review')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(TaskPriority priority, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: priority.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        langNotifier.translate(priority.label.toLowerCase()).toUpperCase(), 
        style: TextStyle(color: priority.color, fontWeight: FontWeight.w900, fontSize: 8, letterSpacing: 0.5),
      ),
    );
  }

  String _formatDueText(DateTime date, LanguageNotifier langNotifier) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(date.year, date.month, date.day);
    if (due == today) return langNotifier.translate('due_today');
    if (due.isBefore(today)) return langNotifier.translate('overdue_caps');
    return '${langNotifier.translate('due')} ${DateFormat('MMM d').format(date).toUpperCase()}';
  }
}
