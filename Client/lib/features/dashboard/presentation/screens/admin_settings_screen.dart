import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../providers/settings_provider.dart';
import 'organization_settings_screen.dart';
import 'attendance_settings_screen.dart';

import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../auth/data/repositories/auth_repository_impl.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../core/storage/preferences_service.dart';
import '../../../../core/constants/storage_keys.dart';

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  bool _biometricEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadBiometricSetting();
  }

  Future<void> _loadBiometricSetting() async {
    final prefs = ref.read(preferencesServiceProvider);
    final enabled = await prefs.getBool(PrefKeys.biometricEnabled) ?? true;
    if (mounted) {
      setState(() {
        _biometricEnabled = enabled;
      });
    }
  }

  Future<void> _toggleBiometricSetting(bool value) async {
    setState(() {
      _biometricEnabled = value;
    });
    final prefs = ref.read(preferencesServiceProvider);
    await prefs.setBool(PrefKeys.biometricEnabled, value: value);
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final notificationSettings = ref.watch(notificationSettingsProvider);
    final auth = ref.watch(authStateProvider);
    final currentLang = ref.watch(languageProvider.notifier).currentAppLanguage;
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(langNotifier.translate('settings')),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionHeader(langNotifier.translate('general')),
          _buildSettingTile(
            Icons.business_rounded, 
            langNotifier.translate('organization_details'), 
            auth.role != UserRole.admin
                ? '${langNotifier.translate('organization_subtitle')} (View only)' 
                : langNotifier.translate('organization_subtitle'), 
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrganizationSettingsScreen()))
          ),
          if (auth.role == UserRole.admin) ...[
            _buildSettingTile(Icons.person_outline_rounded, langNotifier.translate('user_management'), langNotifier.translate('user_management_subtitle'), () {}),
            _buildSettingTile(Icons.schedule_rounded, langNotifier.translate('attendance_settings'), langNotifier.translate('attendance_settings_subtitle'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceSettingsScreen()))),
          ],
          _buildSettingTile(Icons.language_rounded, langNotifier.translate('language'), currentLang.nativeName, () => _showLanguageSelector(context)),
          
          const SizedBox(height: 24),
          _buildSectionHeader(langNotifier.translate('preferences')),
          _buildThemeToggle(themeMode, langNotifier),
          _buildSwitchTile(langNotifier.translate('push_notifications'), langNotifier.translate('push_notifications_subtitle'), notificationSettings.pushNotificationsEnabled, (v) => ref.read(notificationSettingsProvider.notifier).togglePush(v)),
          _buildSwitchTile(langNotifier.translate('task_notifications'), langNotifier.translate('task_notifications_subtitle'), notificationSettings.taskNotifications, (v) => ref.read(notificationSettingsProvider.notifier).toggleTasks(v)),
          _buildSwitchTile(langNotifier.translate('report_summaries'), langNotifier.translate('report_summaries_subtitle'), notificationSettings.reportNotifications, (v) => ref.read(notificationSettingsProvider.notifier).toggleReports(v)),
          
          const SizedBox(height: 24),
          _buildSectionHeader(langNotifier.translate('security')),
          _buildSwitchTile(
            langNotifier.translate('biometric_login'),
            langNotifier.translate('biometric_login_subtitle'),
            _biometricEnabled,
            (v) => _toggleBiometricSetting(v),
          ),
          _buildSettingTile(Icons.lock_outline_rounded, langNotifier.translate('change_password'), langNotifier.translate('change_password_subtitle'), () => _showChangePasswordModal(context, langNotifier)),
          _buildSettingTile(Icons.privacy_tip_outlined, langNotifier.translate('privacy_policy'), langNotifier.translate('privacy_policy_subtitle'), () {}),
          
          const SizedBox(height: 24),
          _buildSectionHeader(langNotifier.translate('application')),
          _buildSettingTile(Icons.info_outline_rounded, langNotifier.translate('about'), langNotifier.translate('about_subtitle'), () {}),
          _buildSettingTile(Icons.contact_support_outlined, langNotifier.translate('help_support'), langNotifier.translate('help_support_subtitle'), () {}),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  void _showChangePasswordModal(BuildContext context, LanguageNotifier langNotifier) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    bool obfuscateCurrent = true;
    bool obfuscateNew = true;
    bool obfuscateConfirm = true;
    bool isLoading = false;
    String? errorMessage;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.dividerDark : AppColors.grey300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.lock_rounded, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(langNotifier.translate('change_password'), style: AppTextStyles.headingSmall),
                              Text(langNotifier.translate('change_password_subtitle'), style: AppTextStyles.caption),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  errorMessage!,
                                  style: AppTextStyles.caption.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: currentPasswordController,
                        obscureText: obfuscateCurrent,
                        decoration: InputDecoration(
                          labelText: langNotifier.translate('current_password'),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(obfuscateCurrent ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            onPressed: () => setModalState(() => obfuscateCurrent = !obfuscateCurrent),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return langNotifier.translate('please_enter_current_password');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: obfuscateNew,
                        decoration: InputDecoration(
                          labelText: langNotifier.translate('new_password'),
                          prefixIcon: const Icon(Icons.lock_reset_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(obfuscateNew ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            onPressed: () => setModalState(() => obfuscateNew = !obfuscateNew),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length < 6) {
                            return langNotifier.translate('password_min_length');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: obfuscateConfirm,
                        decoration: InputDecoration(
                          labelText: langNotifier.translate('confirm_new_password'),
                          prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(obfuscateConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            onPressed: () => setModalState(() => obfuscateConfirm = !obfuscateConfirm),
                          ),
                        ),
                        validator: (value) {
                          if (value != newPasswordController.text) {
                            return langNotifier.translate('passwords_do_not_match');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() {
                                    isLoading = true;
                                    errorMessage = null;
                                  });
                                  try {
                                    await ref.read(authRepositoryProvider).changePassword(
                                      currentPassword: currentPasswordController.text.trim(),
                                      newPassword: newPasswordController.text.trim(),
                                    );
                                    if (context.mounted) {
                                      Navigator.pop(modalContext);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(langNotifier.translate('password_updated_successfully')),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setModalState(() {
                                      isLoading = false;
                                      errorMessage = e.toString().replaceAll('Exception:', '').trim();
                                    });
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                )
                              : Text(langNotifier.translate('update_password'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showLanguageSelector(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentLang = ref.read(languageProvider.notifier).currentAppLanguage;
    final langNotifier = ref.read(languageProvider.notifier);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.dividerDark : AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    const Icon(Icons.language_rounded, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Text(
                      langNotifier.translate('select_language'),
                      style: AppTextStyles.headingSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...AppTranslations.supportedLanguages.map((lang) {
                final isSelected = lang.code == currentLang.code;
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Text(lang.nativeName, style: AppTextStyles.labelMedium.copyWith(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                    subtitle: Text(lang.name, style: AppTextStyles.bodySmall),
                    trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                    onTap: () {
                      ref.read(languageProvider.notifier).setLanguage(lang.code);
                      Navigator.pop(modalContext);
                    },
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemeToggle(ThemeMode currentMode, LanguageNotifier langNotifier) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.dark_mode_outlined, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(langNotifier.translate('appearance'), style: AppTextStyles.labelMedium),
                      Text(langNotifier.translate('appearance_subtitle'), style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: SegmentedButton<ThemeMode>(
                style: ButtonStyle(
                  textStyle: WidgetStateProperty.all(
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  iconSize: WidgetStateProperty.all(16),
                  minimumSize: WidgetStateProperty.all(const Size(88, 44)),
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
                segments: [
                  ButtonSegment<ThemeMode>(value: ThemeMode.system, label: Text(langNotifier.translate('system')), icon: const Icon(Icons.settings_brightness_rounded)),
                  ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text(langNotifier.translate('light')), icon: const Icon(Icons.light_mode_rounded)),
                  ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text(langNotifier.translate('dark')), icon: const Icon(Icons.dark_mode_rounded)),
                ],
                selected: {currentMode},
                onSelectionChanged: (Set<ThemeMode> newSelection) {
                  ref.read(themeModeProvider.notifier).state = newSelection.first;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: AppTextStyles.labelMedium.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSettingTile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        title: Text(title, style: AppTextStyles.labelMedium),
        subtitle: Text(subtitle, style: AppTextStyles.bodySmall),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
        onTap: onTap,
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: SwitchListTile(
        title: Text(title, style: AppTextStyles.labelMedium),
        subtitle: Text(subtitle, style: AppTextStyles.bodySmall),
        value: value,
        onChanged: onChanged,
        secondary: Icon(Icons.circle, size: 8, color: value ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline),
      ),
    );
  }
}
