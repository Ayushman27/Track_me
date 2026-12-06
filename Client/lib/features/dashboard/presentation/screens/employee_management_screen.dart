import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import '../../../employee_management/domain/entities/employee_entity.dart';
import '../../data/models/task_model.dart';
import '../providers/analytics_provider.dart';
import '../providers/task_provider.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class EmployeeManagementScreen extends ConsumerStatefulWidget {
  const EmployeeManagementScreen({super.key});

  @override
  ConsumerState<EmployeeManagementScreen> createState() => _EmployeeManagementScreenState();
}

class _EmployeeManagementScreenState extends ConsumerState<EmployeeManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All Employees';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final analyticsAsync = ref.watch(adminAnalyticsProvider);
    final allEmployees = ref.watch(employeesWithTaskStatusProvider);
    final langNotifier = ref.watch(languageProvider.notifier);
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('workforce')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.adminLiveMap),
            icon: Icon(Icons.map_rounded, color: isDark ? AppColors.white : AppColors.black),
            tooltip: 'Live Tracking Map',
          ),
          IconButton(
            onPressed: () => _showFilterDialog(langNotifier),
            icon: Icon(Icons.tune_rounded, color: isDark ? AppColors.white : AppColors.black),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: analyticsAsync.when(
        data: (analytics) {
          final empStats = analytics['employees'] ?? {};
          final filteredEmployees = _selectedFilter == 'All Employees' 
              ? allEmployees.where((e) {
                  if (_searchQuery.isEmpty) return true;
                  final q = _searchQuery.toLowerCase();
                  return e.fullName.toLowerCase().contains(q) || 
                         e.employeeId.toLowerCase().contains(q) ||
                         e.department.toLowerCase().contains(q);
                }).toList()
              : allEmployees.where((e) {
                  final matchesSearch = _searchQuery.isEmpty || 
                                      e.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                                      e.employeeId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                                      e.department.toLowerCase().contains(_searchQuery.toLowerCase());
                  if (!matchesSearch) return false;

                  if (_selectedFilter == 'Working') return e.status == EmployeeStatus.working;
                  if (_selectedFilter == 'Available') return e.status == EmployeeStatus.available;
                  if (_selectedFilter == 'On Leave') return e.status == EmployeeStatus.onLeave;
                  if (_selectedFilter == 'Absent') return e.status == EmployeeStatus.absent;
                  if (_selectedFilter == 'Offline') return e.status == EmployeeStatus.offline;
                  if (_selectedFilter == 'Outside Office') return e.status == EmployeeStatus.outsideOffice;
                  if (_selectedFilter == 'GPS Disabled') return e.status == EmployeeStatus.locationDisabled;
                  return true;
                }).toList();

          return Column(
            children: [
              // Search Bar Section
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: langNotifier.translate('search_employees'),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  ),
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.read(employeeProvider.notifier).fetchEmployees();
                    ref.invalidate(adminAnalyticsProvider);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    children: [
                      _buildSummaryGrid(empStats, isDark, langNotifier),
                      const SizedBox(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            langNotifier.translate('employee_directory').toUpperCase(),
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              fontSize: 10,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                            ),
                          ),
                          Text(
                            '${filteredEmployees.length} ${langNotifier.translate('total')}',
                            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (filteredEmployees.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text('No employees found', style: AppTextStyles.bodySmall),
                          ),
                        )
                      else
                        ...filteredEmployees.map((employee) => _EmployeeListCard(employee: employee, isDark: isDark)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const AppLoadingIndicator(),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.addEmployee),
        backgroundColor: isDark ? AppColors.white : AppColors.black,
        foregroundColor: isDark ? AppColors.black : AppColors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(langNotifier.translate('add_employee')),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildSummaryGrid(Map<String, dynamic> stats, bool isDark, LanguageNotifier langNotifier) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5, // Increased from 1.4 to avoid overflow
      children: [
        _buildStatCard(langNotifier.translate('total_staff'), stats['total']?.toString() ?? '0', Icons.groups_2_outlined, AppColors.primary, isDark),
        _buildStatCard(langNotifier.translate('working_caps'), stats['working']?.toString() ?? '0', Icons.bolt_rounded, AppColors.success, isDark),
        _buildStatCard(langNotifier.translate('available_caps'), stats['available']?.toString() ?? '0', Icons.check_circle_outline, AppColors.info, isDark),
        _buildStatCard(langNotifier.translate('on_leave_caps'), stats['onLeave']?.toString() ?? '0', Icons.event_busy_outlined, AppColors.warning, isDark),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, bool isDark) {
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
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label, 
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              fontSize: 9, 
              fontWeight: FontWeight.w900,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog(LanguageNotifier langNotifier) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _isDarkMode ? AppColors.backgroundDark : AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: _isDarkMode ? AppColors.grey800 : AppColors.grey200, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 32),
            Text(langNotifier.translate('filter_by_status'), style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 12,
              children: [
                'All Employees', 'Working', 'Available', 'On Leave', 'Absent', 'Offline', 'Outside Office', 'GPS Disabled'
              ].map((filter) {
                final isSelected = _selectedFilter == filter;
                return ChoiceChip(
                  label: Text(
                    filter == 'All Employees' ? langNotifier.translate('all_employees') : langNotifier.translate(filter.toLowerCase().replaceAll(' ', '_')), 
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: isSelected ? AppColors.white : (_isDarkMode ? AppColors.white : AppColors.black)),
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedFilter = filter);
                      Navigator.pop(context);
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  bool get _isDarkMode => Theme.of(context).brightness == Brightness.dark;
}

class _EmployeeListCard extends ConsumerWidget {
  final EmployeeEntity employee;
  final bool isDark;
  const _EmployeeListCard({required this.employee, required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(employeeTaskStatsProvider(employee.id));
    final activeTask = ref.watch(employeeTasksProvider(employee.id))
        .where((t) => t.status == TaskStatus.inProgress).firstOrNull;
    
    final currentTaskName = activeTask?.title ?? (stats['total'] > 0 ? 'Assigned' : 'Idle');
    final taskProgress = stats['avgProgress'] ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push(AppRoutes.employeeDetail.replaceAll(':id', employee.id)),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.white : AppColors.black,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          (employee.firstName.isNotEmpty ? employee.firstName[0] : '') + 
                          (employee.lastName.isNotEmpty ? employee.lastName[0] : ''),
                          style: TextStyle(
                            color: isDark ? AppColors.black : AppColors.white, 
                            fontWeight: FontWeight.w900, 
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            employee.fullName, 
                            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${employee.employeeId.isNotEmpty ? employee.employeeId : employee.id} • ${employee.designation}', 
                            style: AppTextStyles.caption.copyWith(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(status: employee.status),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _InfoRow(label: 'Task', value: currentTaskName, isDark: isDark),
                    _InfoRow(label: 'Location', value: employee.currentLocation ?? 'Unknown', isDark: isDark),
                  ],
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: taskProgress,
                    minHeight: 6,
                    backgroundColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      taskProgress > 0.8 ? AppColors.success : AppColors.primary
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final EmployeeStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(color: status.color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;
  const _InfoRow({required this.label, required this.value, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label, 
          style: AppTextStyles.caption.copyWith(
            fontSize: 9, 
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value, 
          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
