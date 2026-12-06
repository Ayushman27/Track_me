import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

/// Track_me Material 3 theme configuration.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.success,
      onSecondary: AppColors.white,
      error: AppColors.error,
      onError: AppColors.white,
      surface: isDark ? AppColors.surfaceDark : AppColors.surface,
      onSurface: isDark ? AppColors.textPrimaryDark : AppColors.grey900,
      surfaceContainerHighest:
          isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
      outline: isDark ? AppColors.borderDark : AppColors.divider,
    );

    final textTheme = TextTheme(
      displayLarge:
          AppTextStyles.displayLarge.copyWith(color: colorScheme.onSurface),
      displayMedium:
          AppTextStyles.displayMedium.copyWith(color: colorScheme.onSurface),
      headlineLarge:
          AppTextStyles.headingLarge.copyWith(color: colorScheme.onSurface),
      headlineMedium:
          AppTextStyles.headingMedium.copyWith(color: colorScheme.onSurface),
      headlineSmall:
          AppTextStyles.headingSmall.copyWith(color: colorScheme.onSurface),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey700),
      bodyMedium: AppTextStyles.bodyMedium.copyWith(
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey700),
      bodySmall: AppTextStyles.bodySmall
          .copyWith(color: isDark ? AppColors.grey500 : AppColors.grey500),
      labelLarge:
          AppTextStyles.labelLarge.copyWith(color: colorScheme.onSurface),
      labelMedium:
          AppTextStyles.labelMedium.copyWith(color: colorScheme.onSurface),
      labelSmall:
          AppTextStyles.labelSmall.copyWith(color: colorScheme.onSurface),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.background,
      dividerColor: isDark ? AppColors.dividerDark : AppColors.divider,

      textTheme: textTheme,

      // AppBar
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor:
            isDark ? AppColors.backgroundDark : AppColors.background,
        foregroundColor: isDark ? AppColors.textPrimaryDark : AppColors.grey900,
        titleTextStyle: AppTextStyles.headingSmall.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.grey900,
        ),
        iconTheme: IconThemeData(
            color: isDark ? AppColors.textPrimaryDark : AppColors.grey700),
        surfaceTintColor: Colors.transparent,
      ),

      // ElevatedButton
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? AppColors.white : AppColors.black,
          foregroundColor: isDark ? AppColors.black : AppColors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(56),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTextStyles.button,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),

      // OutlinedButton
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? AppColors.white : AppColors.black,
          side: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.divider,
              width: 1),
          minimumSize: const Size.fromHeight(56),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTextStyles.button,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),

      // Card
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        margin: EdgeInsets.zero,
      ),

      // InputDecoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? AppColors.surfaceVariantDark.withOpacity(0.3)
            : AppColors.grey50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        labelStyle: AppTextStyles.bodyMedium,
        hintStyle: AppTextStyles.bodyMedium
            .copyWith(color: isDark ? AppColors.grey500 : AppColors.grey400),
      ),

      // BottomNavigationBar
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor:
            isDark ? AppColors.textSecondaryDark : AppColors.grey400,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: AppTextStyles.labelSmall.copyWith(fontSize: 11),
        unselectedLabelStyle: AppTextStyles.labelSmall.copyWith(fontSize: 11),
      ),
    );
  }
}
