import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/task_provider.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import '../../../employee_management/domain/entities/employee_entity.dart';
import '../../data/models/task_model.dart';
import 'dart:async';
import 'package:dio/dio.dart';

import '../../../../core/localization/language_provider.dart';

class AddEditTaskScreen extends ConsumerStatefulWidget {
  final TaskModel? task;
  final bool isPersonal;
  final String? initialEmployeeId;

  const AddEditTaskScreen({
    super.key, 
    this.task, 
    this.isPersonal = false,
    this.initialEmployeeId,
  });

  @override
  ConsumerState<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends ConsumerState<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _categoryController;
  late TextEditingController _remarksController;
  late TextEditingController _locationNameController;
  late TextEditingController _locationLinkController;
  
  double? _selectedLat;
  double? _selectedLng;
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearchingLocation = false;
  Timer? _locationDebounceTimer;
  
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  TaskPriority _priority = TaskPriority.medium;
  TaskStatus _status = TaskStatus.pending;
  EmployeeEntity? _selectedEmployee;
  
  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title);
    _descriptionController = TextEditingController(text: widget.task?.description);
    _categoryController = TextEditingController(text: widget.task?.category ?? (widget.isPersonal ? 'Personal' : 'General'));
    _remarksController = TextEditingController(text: widget.task?.remarks);
    _locationNameController = TextEditingController(text: widget.task?.locationName);
    _locationLinkController = TextEditingController(text: widget.task?.locationLink);
    _selectedLat = widget.task?.locationLatitude;
    _selectedLng = widget.task?.locationLongitude;
    
    if (widget.task != null) {
      _dueDate = widget.task!.dueDate;
      _priority = widget.task!.priority;
      _status = widget.task!.status;
    }

    if (widget.initialEmployeeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final employees = ref.read(employeesWithTaskStatusProvider);
        final initialEmp = employees.where((e) => e.id == widget.initialEmployeeId).firstOrNull;
        if (initialEmp != null) {
          setState(() => _selectedEmployee = initialEmp);
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _remarksController.dispose();
    _locationNameController.dispose();
    _locationLinkController.dispose();
    _locationDebounceTimer?.cancel();
    super.dispose();
  }

  void _onLocationQueryChanged(String query) {
    if (_locationDebounceTimer?.isActive ?? false) _locationDebounceTimer!.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _searchResults = [];
        _isSearchingLocation = false;
      });
      return;
    }

    _locationDebounceTimer = Timer(const Duration(milliseconds: 500), () async {
      setState(() => _isSearchingLocation = true);
      try {
        final dio = Dio();
        final response = await dio.get(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {
            'q': query,
            'format': 'json',
            'limit': 5,
            'addressdetails': 1,
          },
          options: Options(headers: {'User-Agent': 'Track_me_App/1.0'}),
        );

        if (mounted && response.data is List) {
          setState(() {
            _searchResults = (response.data as List).cast<Map<String, dynamic>>();
            _isSearchingLocation = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSearchingLocation = false);
        }
      }
    });
  }

  void _selectSearchResult(Map<String, dynamic> item) {
    final displayName = item['display_name'] ?? item['name'] ?? '';
    final latStr = item['lat']?.toString();
    final lngStr = item['lon']?.toString();

    final lat = double.tryParse(latStr ?? '');
    final lng = double.tryParse(lngStr ?? '');

    setState(() {
      _locationNameController.text = displayName;
      _selectedLat = lat;
      _selectedLng = lng;
      if (lat != null && lng != null) {
        _locationLinkController.text = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
      }
      _searchResults = [];
      _isSearchingLocation = false;
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  void _onSavePressed() {
    if (_formKey.currentState!.validate()) {
      if (!widget.isPersonal && _selectedEmployee == null && widget.task == null) {
        final langNotifier = ref.read(languageProvider.notifier);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(langNotifier.translate('please_select_employee'))),
        );
        return;
      }
      
      _showReviewBottomSheet();
    }
  }

  void _showReviewBottomSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langNotifier = ref.read(languageProvider.notifier);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      isScrollControlled: true,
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
                decoration: BoxDecoration(color: isDark ? AppColors.grey800 : AppColors.grey200, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 32),
            Text(langNotifier.translate('review_task_details'), style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 24),
            _buildReviewItem(langNotifier.translate('title_label'), _titleController.text, isDark),
            _buildReviewItem(langNotifier.translate('type_label'), widget.isPersonal ? langNotifier.translate('personal') : langNotifier.translate('assigned'), isDark),
            if (!widget.isPersonal)
               _buildReviewItem(langNotifier.translate('assign_to'), _selectedEmployee?.fullName ?? widget.task?.assignedToName ?? 'Unknown', isDark),
            _buildReviewItem(langNotifier.translate('priority_label_simple'), langNotifier.translate(_priority.label.toLowerCase()), isDark),
            _buildReviewItem(langNotifier.translate('due_date_label'), DateFormat('MMM d, yyyy').format(_dueDate), isDark),
            _buildReviewItem(langNotifier.translate('category_label'), _categoryController.text, isDark),
            if (_locationNameController.text.trim().isNotEmpty)
              _buildReviewItem(langNotifier.translate('location_label'), _locationNameController.text.trim(), isDark),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _finalSave();
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 64),
                backgroundColor: isDark ? AppColors.white : AppColors.black,
                foregroundColor: isDark ? AppColors.black : AppColors.white,
              ),
              child: Text(widget.task == null ? langNotifier.translate('confirm_assign') : langNotifier.translate('confirm_update')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewItem(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _finalSave() {
    final newTask = TaskModel(
      id: widget.task?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      assignedDate: widget.task?.assignedDate ?? DateTime.now(),
      dueDate: _dueDate,
      lastUpdated: DateTime.now(),
      status: _status,
      priority: _priority,
      type: widget.isPersonal ? TaskType.personal : TaskType.assigned,
      category: _categoryController.text.trim(),
      assignedBy: widget.isPersonal ? 'Self' : 'Admin',
      assignedTo: widget.isPersonal ? '' : (_selectedEmployee?.id ?? widget.task?.assignedTo ?? ''),
      assignedToName: widget.isPersonal ? '' : (_selectedEmployee?.fullName ?? widget.task?.assignedToName),
      remarks: _remarksController.text.trim(),
      progress: _status == TaskStatus.completed ? 1.0 : (widget.task?.progress ?? 0.0),
      locationName: _locationNameController.text.trim().isNotEmpty ? _locationNameController.text.trim() : null,
      locationLink: _locationLinkController.text.trim().isNotEmpty ? _locationLinkController.text.trim() : null,
      locationLatitude: _selectedLat,
      locationLongitude: _selectedLng,
    );

    if (widget.task == null) {
      ref.read(taskProvider.notifier).addTask(newTask);
    } else {
      ref.read(taskProvider.notifier).deleteTask(widget.task!.id);
      ref.read(taskProvider.notifier).addTask(newTask);
    }

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final employees = ref.watch(employeesWithTaskStatusProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(widget.task == null 
            ? (widget.isPersonal ? langNotifier.translate('new_personal_task') : langNotifier.translate('assign_new_task')) 
            : langNotifier.translate('edit_task')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.isPersonal && widget.task == null) ...[
                _buildSectionLabel(langNotifier.translate('select_employee_caps'), isDark),
                const SizedBox(height: 12),
                _buildEmployeeDropdown(employees, isDark, langNotifier),
                const SizedBox(height: 24),
              ],
              
              _buildSectionLabel(langNotifier.translate('task_details_caps'), isDark),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: langNotifier.translate('task_title_hint'),
                  prefixIcon: const Icon(Icons.title_rounded, size: 20),
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                ),
                validator: (val) => val == null || val.isEmpty ? langNotifier.translate('title_required') : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                style: AppTextStyles.bodySmall,
                decoration: InputDecoration(
                  hintText: langNotifier.translate('description_hint'),
                  prefixIcon: const Icon(Icons.description_outlined, size: 20),
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                ),
                validator: (val) => val == null || val.isEmpty ? langNotifier.translate('description_required') : null,
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel(langNotifier.translate('priority_caps'), isDark),
                        const SizedBox(height: 12),
                        _buildPriorityDropdown(isDark, langNotifier),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel(langNotifier.translate('status_caps'), isDark),
                        const SizedBox(height: 12),
                        _buildStatusDropdown(isDark, langNotifier),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel(langNotifier.translate('due_date_caps'), isDark),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _selectDate(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.grey50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 18, color: isDark ? AppColors.white : AppColors.black),
                          const SizedBox(width: 12),
                          Text(
                            DateFormat('MMMM d, yyyy').format(_dueDate),
                            style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          const Icon(Icons.edit_calendar_rounded, size: 16, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _buildLocationSection(isDark, langNotifier),
              const SizedBox(height: 24),

              _buildSectionLabel(langNotifier.translate('category_remarks_caps'), isDark),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: InputDecoration(
                  hintText: langNotifier.translate('category_hint'),
                  prefixIcon: const Icon(Icons.category_outlined, size: 20),
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _remarksController,
                decoration: InputDecoration(
                  hintText: langNotifier.translate('remarks_hint'),
                  prefixIcon: const Icon(Icons.notes_rounded, size: 20),
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
                ),
              ),
              const SizedBox(height: 48),

              ElevatedButton(
                onPressed: _onSavePressed,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 64),
                  backgroundColor: isDark ? AppColors.white : AppColors.black,
                  foregroundColor: isDark ? AppColors.black : AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
                child: Text(
                  widget.task == null ? (widget.isPersonal ? langNotifier.translate('review_create') : langNotifier.translate('review_assign')) : langNotifier.translate('review_changes'),
                  style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label, bool isDark) {
    return Text(
      label,
      style: AppTextStyles.caption.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
        fontSize: 10,
        color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
      ),
    );
  }

  Widget _buildEmployeeDropdown(List<EmployeeEntity> employees, bool isDark, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.grey50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<EmployeeEntity>(
          value: _selectedEmployee,
          hint: Text(langNotifier.translate('select_staff'), style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey500)),
          isExpanded: true,
          dropdownColor: isDark ? AppColors.surfaceDark : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          items: employees.map((emp) {
            return DropdownMenuItem(
              value: emp,
              child: Text(emp.fullName, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold)),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedEmployee = val),
        ),
      ),
    );
  }

  Widget _buildPriorityDropdown(bool isDark, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.grey50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<TaskPriority>(
          value: _priority,
          isExpanded: true,
          dropdownColor: isDark ? AppColors.surfaceDark : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          items: TaskPriority.values.map((p) {
            return DropdownMenuItem(
              value: p,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: p.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 12),
                  Text(langNotifier.translate(p.label.toLowerCase()), style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _priority = val);
          },
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(bool isDark, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.grey50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<TaskStatus>(
          value: _status,
          isExpanded: true,
          dropdownColor: isDark ? AppColors.surfaceDark : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          items: TaskStatus.values.where((s) => s == TaskStatus.pending || s == TaskStatus.inProgress || s == TaskStatus.overdue).map((s) {
            return DropdownMenuItem(
              value: s,
              child: Text(langNotifier.translate(s.label.toLowerCase().replaceAll(' ', '_')), style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold, color: s.color)),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _status = val);
          },
        ),
      ),
    );
  }

  Widget _buildLocationSection(bool isDark, LanguageNotifier langNotifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(langNotifier.translate('target_location_geofence_caps'), isDark),
        const SizedBox(height: 12),
        TextFormField(
          controller: _locationNameController,
          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
          onChanged: _onLocationQueryChanged,
          decoration: InputDecoration(
            hintText: langNotifier.translate('search_location_hint'),
            prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
            suffixIcon: _isSearchingLocation
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : (_locationNameController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          setState(() {
                            _locationNameController.clear();
                            _locationLinkController.clear();
                            _selectedLat = null;
                            _selectedLng = null;
                            _searchResults = [];
                          });
                        },
                      )
                    : null),
            filled: true,
            fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
          ),
        ),
        if (_searchResults.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _searchResults.length,
              separatorBuilder: (context, index) => Divider(height: 1, color: isDark ? AppColors.borderDark : AppColors.divider),
              itemBuilder: (context, index) {
                final item = _searchResults[index];
                final name = item['display_name'] ?? '';
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.place, color: AppColors.primary, size: 20),
                  title: Text(name, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => _selectSearchResult(item),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextFormField(
          controller: _locationLinkController,
          style: AppTextStyles.bodySmall,
          onChanged: (val) {
            if (val.isNotEmpty) {
              final directMatch = RegExp(r'(?:@|q=|ll=|destination=|loc:)(-?\d+\.\d+),\s*(-?\d+\.\d+)').firstMatch(val);
              if (directMatch != null) {
                final lat = double.tryParse(directMatch.group(1)!);
                final lng = double.tryParse(directMatch.group(2)!);
                if (lat != null && lng != null) {
                  setState(() {
                    _selectedLat = lat;
                    _selectedLng = lng;
                  });
                }
              }
            }
          },
          decoration: InputDecoration(
            hintText: langNotifier.translate('google_maps_link_hint'),
            prefixIcon: const Icon(Icons.link_rounded, size: 20),
            suffixIcon: _locationLinkController.text.isNotEmpty
                ? const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18)
                : null,
            filled: true,
            fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
          ),
        ),
        if (_selectedLat != null && _selectedLng != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.my_location_rounded, size: 14, color: AppColors.success),
              const SizedBox(width: 6),
              Text(
                langNotifier.translate('gps_coordinates').replaceAll('{lat}', _selectedLat!.toStringAsFixed(5)).replaceAll('{lng}', _selectedLng!.toStringAsFixed(5)),
                style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 10),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
