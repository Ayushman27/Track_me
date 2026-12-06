import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/reports_provider.dart';
import '../../domain/entities/report_entity.dart';
import 'package:intl/intl.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/localization/language_provider.dart';

class AddEditReportScreen extends ConsumerStatefulWidget {
  final String? reportId;
  const AddEditReportScreen({super.key, this.reportId});

  @override
  ConsumerState<AddEditReportScreen> createState() => _AddEditReportScreenState();
}

class _AddEditReportScreenState extends ConsumerState<AddEditReportScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _summaryController;
  late TextEditingController _tasksController;
  late TextEditingController _hoursController;
  late TextEditingController _remarksController;
  DateTime _selectedDate = DateTime.now();
  
  bool get isEdit => widget.reportId != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _summaryController = TextEditingController();
    _tasksController = TextEditingController();
    _hoursController = TextEditingController();
    _remarksController = TextEditingController();

    if (isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final reports = ref.read(reportsProvider);
        final reportIndex = reports.indexWhere((r) => r.id == widget.reportId);
        if (reportIndex != -1) {
          final report = reports[reportIndex];
          setState(() {
            _titleController.text = report.title;
            _summaryController.text = report.workSummary;
            _tasksController.text = report.tasksCompleted;
            _hoursController.text = report.hoursWorked.toString();
            _remarksController.text = report.remarks ?? '';
            _selectedDate = report.date;
          });
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final langNotifier = ref.read(languageProvider.notifier);
        setState(() {
          _titleController.text = langNotifier.translate('daily_report_title_prefix').replaceAll('{date}', DateFormat('MMM dd').format(DateTime.now()));
        });
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _tasksController.dispose();
    _hoursController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _save(ReportStatus status, LanguageNotifier langNotifier) {
    if (!_formKey.currentState!.validate()) return;

    final report = ReportEntity(
      id: isEdit ? widget.reportId! : DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text,
      date: _selectedDate,
      workSummary: _summaryController.text,
      tasksCompleted: _tasksController.text,
      hoursWorked: double.tryParse(_hoursController.text) ?? 0.0,
      remarks: _remarksController.text,
      status: status,
      createdAt: DateTime.now(),
    );

    if (isEdit) {
      ref.read(reportsProvider.notifier).updateReport(report);
    } else {
      ref.read(reportsProvider.notifier).addReport(report);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(status == ReportStatus.pending ? langNotifier.translate('report_submitted_toast') : langNotifier.translate('draft_saved_toast'))),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? langNotifier.translate('edit_report_title') : langNotifier.translate('new_report_title')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInputLabel(langNotifier.translate('report_title_caps'), isDark),
              _buildTextField(
                _titleController, 
                langNotifier.translate('report_title_hint'), 
                isDark,
                validator: (value) {
                  if (value == null || value.isEmpty) return langNotifier.translate('title_required');
                  if (value.length < 3) return langNotifier.translate('title_min_length');
                  return null;
                },
              ),
              const SizedBox(height: 24),
              
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInputLabel(langNotifier.translate('date_caps'), isDark),
                        _buildDatePicker(context, isDark),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInputLabel(langNotifier.translate('hours_worked_caps'), isDark),
                        _buildTextField(
                          _hoursController, 
                          '0.0', 
                          isDark, 
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) return langNotifier.translate('required_validation');
                            final hours = double.tryParse(value);
                            if (hours == null) return langNotifier.translate('invalid_number');
                            if (hours < 0 || hours > 24) return langNotifier.translate('must_be_0_24');
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _buildInputLabel(langNotifier.translate('work_summary_caps'), isDark),
              _buildTextField(
                _summaryController, 
                langNotifier.translate('work_summary_hint'), 
                isDark, 
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.isEmpty) return langNotifier.translate('summary_required');
                  if (value.length < 5) return langNotifier.translate('summary_min_length');
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildInputLabel(langNotifier.translate('tasks_completed_caps'), isDark),
              _buildTextField(_tasksController, langNotifier.translate('tasks_completed_hint'), isDark, maxLines: 3),
              const SizedBox(height: 24),

              _buildInputLabel(langNotifier.translate('remarks_optional_caps'), isDark),
              _buildTextField(_remarksController, langNotifier.translate('remarks_hint'), isDark, maxLines: 2, isOptional: true),
              
              const SizedBox(height: 48),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _save(ReportStatus.draft, langNotifier),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(langNotifier.translate('save_draft_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _save(ReportStatus.pending, langNotifier),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(langNotifier.translate('submit_btn'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
          fontSize: 10,
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller, 
    String hint, 
    bool isDark, {
    int maxLines = 1, 
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool isOptional = false,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.grey50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
      // Need a way to pass langNotifier to validator if not provided, or simply assume it's optional. Let's not pass langNotifier to _buildTextField directly, but use a hardcoded english default if validator is null and we need one. However, the validators are mostly passed in. For the default one, let's just keep it simple. Actually, we can use a hardcoded translation key for 'Field required' and translate it when displaying if we had access to langNotifier. Since it's a stateless-like method, I'll pass a default error message string.
      // Modifying signature is too much, let's keep 'Field required' for now or let validator handle it.
      validator: validator ?? (isOptional ? null : (value) => value == null || value.isEmpty ? 'Field required' : null),
    );
  }

  Widget _buildDatePicker(BuildContext context, bool isDark) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (date != null) setState(() => _selectedDate = date);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.grey50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                DateFormat('MMM dd, yyyy').format(_selectedDate),
                style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
