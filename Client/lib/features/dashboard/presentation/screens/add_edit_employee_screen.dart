import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import '../../../employee_management/data/models/employee_model.dart';
import '../../../../core/localization/language_provider.dart';

class AddEditEmployeeScreen extends ConsumerStatefulWidget {
  final String? employeeId;
  const AddEditEmployeeScreen({super.key, this.employeeId});

  @override
  ConsumerState<AddEditEmployeeScreen> createState() => _AddEditEmployeeScreenState();
}

class _AddEditEmployeeScreenState extends ConsumerState<AddEditEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _designationController;
  late TextEditingController _passwordController;
  
  String _selectedDept = 'Engineering';
  String _selectedRole = 'EMPLOYEE';

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _designationController = TextEditingController();
    _passwordController = TextEditingController();

    if (widget.employeeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final employees = ref.read(employeeProvider);
        try {
          final employee = employees.firstWhere((e) => e.id == widget.employeeId);
          setState(() {
            _firstNameController.text = employee.firstName;
            _lastNameController.text = employee.lastName;
            _emailController.text = employee.email;
            _phoneController.text = employee.phoneNumber;
            _designationController.text = employee.designation;
            _selectedDept = employee.department;
            _selectedRole = employee.role.toUpperCase();
          });
        } catch (e) {
          // Handle employee not found if necessary
        }
      });
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _designationController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    final formattedPhone = phone.startsWith('+') ? phone : '+91$phone';

    if (widget.employeeId != null) {
      final updateData = {
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': formattedPhone,
        'department': _selectedDept,
        'designation': _designationController.text.trim(),
        'roleName': _selectedRole,
        if (_passwordController.text.isNotEmpty) 'password': _passwordController.text,
      };
      await ref.read(employeeProvider.notifier).updateEmployee(widget.employeeId!, updateData);
    } else {
      final newEmployee = EmployeeModel(
        id: '',
        employeeId: '',
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: _emailController.text.trim(),
        phoneNumber: formattedPhone,
        department: _selectedDept,
        designation: _designationController.text.trim(),
        role: _selectedRole,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await ref.read(employeeProvider.notifier).addEmployee(newEmployee, password: _passwordController.text);
    }

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.employeeId != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? langNotifier.translate('update_records') : langNotifier.translate('register_staff')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(langNotifier.translate('individual_profile'), isDark),
              Row(
                children: [
                  Expanded(child: _buildTextField(langNotifier.translate('first_name'), _firstNameController, isDark, langNotifier: langNotifier)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildTextField(langNotifier.translate('last_name'), _lastNameController, isDark, langNotifier: langNotifier)),
                ],
              ),
              const SizedBox(height: 20),
              _buildTextField(langNotifier.translate('email_address'), _emailController, isDark, keyboardType: TextInputType.emailAddress, langNotifier: langNotifier),
              const SizedBox(height: 20),
              _buildTextField(langNotifier.translate('contact_number'), _phoneController, isDark, keyboardType: TextInputType.phone, langNotifier: langNotifier),
              const SizedBox(height: 20),
              _buildTextField(isEdit ? langNotifier.translate('new_password_optional') : langNotifier.translate('login_password'), _passwordController, isDark, obscureText: true, hint: isEdit ? langNotifier.translate('leave_blank_keep_current') : langNotifier.translate('set_initial_password'), required: !isEdit, langNotifier: langNotifier),
              
              const SizedBox(height: 40),
              _buildSectionTitle(langNotifier.translate('organizational_role'), isDark),
              _buildDropdown(langNotifier.translate('department'), ['Engineering', 'Sales', 'Marketing', 'Operations', 'IT'], _selectedDept, (v) => setState(() => _selectedDept = v!), isDark),
              const SizedBox(height: 20),
              _buildTextField(langNotifier.translate('designation'), _designationController, isDark, hint: 'e.g. Associate Director', langNotifier: langNotifier),
              const SizedBox(height: 20),
              _buildDropdown(langNotifier.translate('system_role'), ['ADMIN', 'MANAGER', 'EMPLOYEE'], _selectedRole, (v) => setState(() => _selectedRole = v!), isDark),
              
              const SizedBox(height: 56),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text(isEdit ? langNotifier.translate('update_records') : langNotifier.translate('finalize_registration')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, left: 4),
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

  Widget _buildTextField(String label, TextEditingController controller, bool isDark, {TextInputType? keyboardType, int maxLines = 1, bool enabled = true, String? hint, bool obscureText = false, bool required = true, required LanguageNotifier langNotifier}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label, 
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 12, 
            color: isDark ? AppColors.white : AppColors.black,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          obscureText: obscureText,
          enabled: enabled,
          style: AppTextStyles.bodyMedium.copyWith(
            color: enabled ? (isDark ? AppColors.white : AppColors.black) : AppColors.grey500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            fillColor: isDark ? AppColors.surfaceVariantDark.withValues(alpha: 0.2) : AppColors.grey50,
          ),
          validator: (v) => (required && (v == null || v.isEmpty)) ? langNotifier.translate('required_field') : null,
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, List<String> items, String value, Function(String?) onChanged, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label, 
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 12, 
            color: isDark ? AppColors.white : AppColors.black,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceVariantDark.withValues(alpha: 0.2) : AppColors.grey50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              dropdownColor: isDark ? AppColors.surfaceDark : AppColors.white,
              icon: Icon(Icons.keyboard_arrow_down_rounded, color: isDark ? AppColors.white : AppColors.black),
              style: AppTextStyles.bodyMedium.copyWith(color: isDark ? AppColors.white : AppColors.black),
              items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
