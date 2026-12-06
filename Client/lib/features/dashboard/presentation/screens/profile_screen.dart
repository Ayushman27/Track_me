import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../providers/user_provider.dart';
import '../../../employee_management/presentation/providers/employee_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh profile on entry to ensure latest data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authStateProvider.notifier).syncProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('My Account'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (user.role.isAdmin)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _showAdminEditProfile(context, ref, user),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
        child: Column(
          children: [
            // ── Avatar & Name ─────────────────────────────────
            Center(
              child: Column(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color:
                              isDark ? AppColors.borderDark : AppColors.divider,
                          width: 1),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: CircleAvatar(
                      radius: 56,
                      backgroundColor: isDark
                          ? AppColors.surfaceVariantDark
                          : AppColors.grey100,
                      child: Text(
                        (user.name ?? 'User').getInitials,
                        style: AppTextStyles.displayMedium.copyWith(
                          color: isDark ? AppColors.white : AppColors.black,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    user.name ?? 'Authorized User',
                    style: AppTextStyles.headingMedium
                        .copyWith(fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.white.withOpacity(0.1)
                          : AppColors.black.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      user.role.name.toUpperCase(),
                      style: AppTextStyles.caption.copyWith(
                        color: isDark ? AppColors.white : AppColors.black,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),

            // ── Details ───────────────────────────────────────
            _buildSectionHeader('PROFILE INFORMATION', isDark),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.divider),
              ),
              child: Column(
                children: [
                  _ProfileItem(
                      label: 'Employee ID',
                      value: user.id,
                      icon: Icons.fingerprint_rounded,
                      isDark: isDark),
                  _buildDivider(isDark),
                  _ProfileItem(
                      label: 'Email Address',
                      value: user.email ?? 'Not provided',
                      icon: Icons.alternate_email_rounded,
                      isDark: isDark),
                  _buildDivider(isDark),
                  _ProfileItem(
                      label: 'Phone Number',
                      value: user.phoneNumber,
                      icon: Icons.phone_iphone_rounded,
                      isDark: isDark),
                ],
              ),
            ),
            const SizedBox(height: 32),

            _buildSectionHeader('EMPLOYMENT DETAILS', isDark),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.divider),
              ),
              child: Column(
                children: [
                  _ProfileItem(
                      label: 'Department',
                      value: user.department ?? 'Not assigned',
                      icon: Icons.hub_outlined,
                      isDark: isDark),
                  _buildDivider(isDark),
                  _ProfileItem(
                      label: 'Designation',
                      value: user.designation ?? 'Not specified',
                      icon: Icons.badge_outlined,
                      isDark: isDark),
                  _buildDivider(isDark),
                  _ProfileItem(
                    label: 'Account Status',
                    value: user.isActive ? 'ACTIVE' : 'INACTIVE',
                    icon: Icons.verified_user_rounded,
                    valueColor:
                        user.isActive ? AppColors.success : AppColors.error,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),

            // ── Logout ────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error, width: 1),
                ),
                onPressed: () => _showLogoutConfirmation(context, isDark),
                child: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 8),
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

  Widget _buildDivider(bool isDark) {
    return Divider(
        height: 1,
        color: isDark ? AppColors.dividerDark : AppColors.divider,
        indent: 64);
  }

  void _showLogoutConfirmation(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
        title: Text('Sign Out', style: AppTextStyles.headingSmall),
        content: Text(
          'Are you sure you want to sign out? You will need to verify your credentials again.',
          style: AppTextStyles.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL',
                style: AppTextStyles.labelSmall.copyWith(
                    color: isDark ? AppColors.white : AppColors.black)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authControllerProvider.notifier).logout();
            },
            child: Text(
              'SIGN OUT',
              style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showAdminEditProfile(BuildContext context, WidgetRef ref, UserEntity user) {
    final emailController = TextEditingController(text: user.email);
    final deptController = TextEditingController(text: user.department);
    final desigController = TextEditingController(text: user.designation);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
        title: Text('Edit Profile', style: AppTextStyles.headingSmall),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email Address'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: deptController,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: desigController,
                decoration: const InputDecoration(labelText: 'Designation'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: AppTextStyles.labelSmall.copyWith(color: isDark ? AppColors.white : AppColors.black)),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(employeeRepositoryProvider).updateEmployee(
                  user.id,
                  {
                    'email': emailController.text.trim(),
                    'department': deptController.text.trim(),
                    'designation': desigController.text.trim(),
                  },
                );
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile updated successfully.')),
                  );
                  ref.read(authStateProvider.notifier).syncProfile();
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to update profile: $e')),
                  );
                }
              }
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );
  }
}

class _ProfileItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;
  final bool isDark;

  const _ProfileItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.isDark,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.white.withOpacity(0.05)
                  : AppColors.black.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                color: isDark ? AppColors.white : AppColors.black, size: 20),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.grey500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: valueColor ??
                        (isDark ? AppColors.white : AppColors.black),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
