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

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  TaskType? _filterType;
  TaskStatus? _filterStatus;
  TaskPriority? _filterPriority;

  final Set<String> _selectedTaskIds = {};
  bool get _isSelectionMode => _selectedTaskIds.isNotEmpty;

  void _toggleTaskSelection(String taskId) {
    setState(() {
      if (_selectedTaskIds.contains(taskId)) {
        _selectedTaskIds.remove(taskId);
      } else {
        _selectedTaskIds.add(taskId);
      }
    });
  }

  void _onDeleteSelectedTasks(List<TaskModel> allTasks, LanguageNotifier langNotifier) {
    final selectedTasks = allTasks.where((t) => _selectedTaskIds.contains(t.id)).toList();
    
    final invalidTasks = selectedTasks.where((t) =>
      t.effectiveStatus != TaskStatus.completed &&
      t.effectiveStatus != TaskStatus.rejected &&
      t.status != TaskStatus.completed &&
      t.status != TaskStatus.rejected
    ).toList();

    if (invalidTasks.isNotEmpty) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Text(langNotifier.translate('cannot_delete_task'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Text(langNotifier.translate('cannot_delete_task_desc')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(langNotifier.translate('ok_caps'), style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text(langNotifier.translate('delete_task'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Text(langNotifier.translate('confirm_delete_tasks').replaceAll('{count}', _selectedTaskIds.length.toString())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(langNotifier.translate('cancel_caps'), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final idsToDelete = _selectedTaskIds.toList();
              for (final id in idsToDelete) {
                await ref.read(taskProvider.notifier).deleteTask(id);
              }
              setState(() {
                _selectedTaskIds.clear();
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(langNotifier.translate('tasks_deleted_success'))),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(langNotifier.translate('delete').toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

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
    
    // Filtering logic
    final filteredTasks = allTasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesSearch) return false;

      if (_filterType != null && task.type != _filterType) return false;
      if (_filterStatus != null && task.effectiveStatus != _filterStatus) return false;
      if (_filterPriority != null && task.priority != _filterPriority) return false;

      return true;
    }).toList();

    // Grouping logic
    final groupedTasks = <DateTime, List<TaskModel>>{};
    for (var task in filteredTasks) {
      final date = DateTime(task.assignedDate.year, task.assignedDate.month, task.assignedDate.day);
      groupedTasks.putIfAbsent(date, () => []).add(task);
    }
    final sortedDates = groupedTasks.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => _selectedTaskIds.clear()),
              )
            : null,
        title: Text(_isSelectionMode ? '${_selectedTaskIds.length} ${langNotifier.translate('selected')}' : langNotifier.translate('my_work_board')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isSelectionMode)
            IconButton(
              onPressed: () => _onDeleteSelectedTasks(allTasks, langNotifier),
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 26),
            )
          else ...[
            IconButton(
              onPressed: () => _showFilterDialog(langNotifier),
              icon: Badge(
                isLabelVisible: _filterType != null || _filterStatus != null || _filterPriority != null,
                child: Icon(Icons.tune_rounded, color: isDark ? AppColors.white : AppColors.black),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      body: Column(
        children: [
          _buildDashboardStats(allTasks, isDark, langNotifier),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: langNotifier.translate('search_my_tasks'),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(taskProvider.notifier).fetchTasks(),
              child: filteredTasks.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.6,
                      child: _buildEmptyState(isDark, langNotifier),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    itemCount: sortedDates.length,
                    itemBuilder: (context, index) {
                      final date = sortedDates[index];
                      final dateTasks = groupedTasks[date]!;
                      
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 24, 4, 16),
                            child: Text(
                              _formatHeaderDate(date, langNotifier),
                              style: AppTextStyles.caption.copyWith(
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ...dateTasks.map((task) {
                            final isSelected = _selectedTaskIds.contains(task.id);
                            return _TaskCard(
                              task: task,
                              isDark: isDark,
                              isSelected: isSelected,
                              isSelectionMode: _isSelectionMode,
                              langNotifier: langNotifier,
                              onTap: () {
                                if (_isSelectionMode) {
                                  _toggleTaskSelection(task.id);
                                } else {
                                  context.push(AppRoutes.taskDetail.replaceAll(':id', task.id));
                                }
                              },
                              onLongPress: () => _toggleTaskSelection(task.id),
                            );
                          }),
                        ],
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.addTask, extra: {'isPersonal': true}),
        backgroundColor: isDark ? AppColors.white : AppColors.black,
        foregroundColor: isDark ? AppColors.black : AppColors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(langNotifier.translate('new_task')),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildDashboardStats(List<TaskModel> tasks, bool isDark, LanguageNotifier langNotifier) {
    final pending = tasks.where((t) => t.effectiveStatus == TaskStatus.pending).length;
    final inProgress = tasks.where((t) => t.effectiveStatus == TaskStatus.inProgress).length;
    final completed = tasks.where((t) => t.effectiveStatus == TaskStatus.completed).length;
    final overdue = tasks.where((t) => t.effectiveStatus == TaskStatus.overdue).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(langNotifier.translate('pending_caps'), pending.toString(), AppColors.warning, isDark),
          _buildStatItem(langNotifier.translate('active_caps'), inProgress.toString(), AppColors.info, isDark),
          _buildStatItem(langNotifier.translate('done_caps'), completed.toString(), AppColors.success, isDark),
          _buildStatItem(langNotifier.translate('overdue_caps'), overdue.toString(), AppColors.error, isDark),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color, bool isDark) {
    return Column(
      children: [
        Text(value.padLeft(2, '0'), style: AppTextStyles.headingSmall.copyWith(color: color, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 8, fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showFilterDialog(LanguageNotifier langNotifier) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppColors.backgroundDark : AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.grey200, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(langNotifier.translate('filter_my_work'), style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.w800)),
                TextButton(onPressed: () { _resetFilters(); Navigator.pop(context); }, child: Text(langNotifier.translate('reset'))),
              ],
            ),
            const SizedBox(height: 24),
            _buildFilterLabel(langNotifier.translate('task_type')),
            Wrap(spacing: 8, children: TaskType.values.map((t) => ChoiceChip(label: Text(langNotifier.translate(t.label.toLowerCase().split(' ')[0])), selected: _filterType == t, onSelected: (v) => setState(() => _filterType = v ? t : null))).toList()),
            const SizedBox(height: 20),
            _buildFilterLabel(langNotifier.translate('status')),
            Wrap(spacing: 8, children: TaskStatus.values.map((s) => ChoiceChip(label: Text(langNotifier.translate(s.label.toLowerCase().replaceAll(' ', '_'))), selected: _filterStatus == s, onSelected: (v) => setState(() => _filterStatus = v ? s : null))).toList()),
            const SizedBox(height: 20),
            _buildFilterLabel(langNotifier.translate('priority')),
            Wrap(spacing: 8, children: TaskPriority.values.map((p) => ChoiceChip(label: Text(langNotifier.translate(p.label.toLowerCase())), selected: _filterPriority == p, onSelected: (v) => setState(() => _filterPriority = v ? p : null))).toList()),
            const SizedBox(height: 32),
            ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)), child: Text(langNotifier.translate('apply_filters'))),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, fontSize: 9)),
    );
  }

  Widget _buildEmptyState(bool isDark, LanguageNotifier langNotifier) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_turned_in_outlined, size: 64, color: isDark ? AppColors.grey800 : AppColors.grey200),
          const SizedBox(height: 24),
          Text(langNotifier.translate('no_matches_found'), style: AppTextStyles.headingSmall),
          const SizedBox(height: 8),
          Text(langNotifier.translate('try_adjusting_filters'), style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey500)),
        ],
      ),
    );
  }

  String _formatHeaderDate(DateTime date, LanguageNotifier langNotifier) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (date == today) return langNotifier.translate('today_caps');
    if (date == today.subtract(const Duration(days: 1))) return langNotifier.translate('yesterday_caps');
    return DateFormat('MMMM d, yyyy').format(date).toUpperCase();
  }
}

class _TaskCard extends StatelessWidget {
  final TaskModel task;
  final bool isDark;
  final bool isSelected;
  final bool isSelectionMode;
  final LanguageNotifier langNotifier;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _TaskCard({
    required this.task,
    required this.isDark,
    required this.isSelected,
    required this.isSelectionMode,
    required this.langNotifier,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final status = task.effectiveStatus;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : (isDark ? AppColors.surfaceDark : AppColors.surface),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.divider),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildPriorityBadge(task.priority, langNotifier),
                    Row(
                      children: [
                        if (isSelected)
                          const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20)
                        else
                          Text(
                            _formatDueLabel(task.dueDate, langNotifier),
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: task.isOverdue ? AppColors.error : (isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  task.title,
                  style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  task.description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: status.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text(langNotifier.translate(status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(), style: TextStyle(color: status.color, fontSize: 8, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(width: 12),
                    if (task.type == TaskType.personal)
                      Icon(Icons.person_outline_rounded, size: 12, color: AppColors.primary.withValues(alpha: 0.5)),
                    const Spacer(),
                    Text('${(task.progress * 100).toInt()}%', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, fontSize: 10)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 60,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(value: task.progress, minHeight: 4, backgroundColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey100, valueColor: AlwaysStoppedAnimation(status.color)),
                      ),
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
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: priority.color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(langNotifier.translate(priority.label.toLowerCase()).toUpperCase(), style: TextStyle(color: priority.color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
      ],
    );
  }

  String _formatDueLabel(DateTime date, LanguageNotifier langNotifier) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(date.year, date.month, date.day);
    if (due == today) return langNotifier.translate('due_today');
    if (due.isBefore(today)) return langNotifier.translate('overdue_caps');
    return DateFormat('MMM d').format(date).toUpperCase();
  }
}
