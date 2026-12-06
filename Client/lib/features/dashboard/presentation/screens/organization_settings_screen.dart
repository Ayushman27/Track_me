import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/settings_provider.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../core/localization/language_provider.dart';

class OrganizationSettingsScreen extends ConsumerStatefulWidget {
  const OrganizationSettingsScreen({super.key});

  @override
  ConsumerState<OrganizationSettingsScreen> createState() => _OrganizationSettingsScreenState();
}

class _OrganizationSettingsScreenState extends ConsumerState<OrganizationSettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _addressController;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(organizationSettingsProvider);
    _nameController = TextEditingController(text: settings.name);
    _addressController = TextEditingController(text: settings.address);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(organizationSettingsProvider);
    final auth = ref.watch(authStateProvider);
    final isAdmin = auth.role?.isAdmin == true;
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('organization_details_title')),
        centerTitle: true,
        actions: isAdmin ? [
          TextButton(
            onPressed: () {
              ref.read(organizationSettingsProvider.notifier).updateSettings(
                settings.copyWith(
                  name: _nameController.text,
                  address: _addressController.text,
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(langNotifier.translate('settings_saved_success'))),
              );
              Navigator.pop(context);
            },
            child: Text(langNotifier.translate('save_caps'), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ] : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(langNotifier.translate('general_info'), isDark),
            _buildTextField(langNotifier.translate('organization_name'), _nameController, isDark, enabled: isAdmin, readOnly: !isAdmin),
            const SizedBox(height: 20),
            _buildTextField(langNotifier.translate('office_address'), _addressController, isDark, maxLines: 3, enabled: isAdmin, readOnly: !isAdmin),
            const SizedBox(height: 32),
            _buildSectionHeader(langNotifier.translate('localization_caps'), isDark),
            _buildReadOnlyTile(langNotifier.translate('time_zone'), settings.timeZone, Icons.language_rounded, isDark),
            _buildReadOnlyTile(langNotifier.translate('currency'), 'INR (₹)', Icons.payments_outlined, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(title.toUpperCase(), style: AppTextStyles.caption.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: isDark ? AppColors.primary : AppColors.primary,
      )),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, bool isDark, {int maxLines = 1, bool enabled = true, bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          enabled: enabled,
          readOnly: readOnly,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? AppColors.surfaceVariantDark : AppColors.grey50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: isDark ? AppColors.borderDark : AppColors.divider),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyTile(String label, String value, IconData icon, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.grey500),
        title: Text(label, style: AppTextStyles.labelMedium),
        trailing: Text(value, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
