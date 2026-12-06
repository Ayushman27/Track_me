import 'package:flutter/material.dart';

/// Track_me design system colour tokens.
/// Redesigned for a Premium Enterprise Workforce Management Platform.
class AppColors {
  AppColors._();

  // ── Neutral Palette (The Core) ───────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Grey scale for borders, secondary text, and surfaces
  static const Color grey50 = Color(0xFFF9FAFB);
  static const Color grey100 = Color(0xFFF3F4F6);
  static const Color grey200 = Color(0xFFE5E7EB);
  static const Color grey300 = Color(0xFFD1D5DB);
  static const Color grey400 = Color(0xFF9CA3AF);
  static const Color grey500 = Color(0xFF6B7280);
  static const Color grey600 = Color(0xFF4B5563);
  static const Color grey700 = Color(0xFF374151);
  static const Color grey800 = Color(0xFF1F2937);
  static const Color grey900 = Color(0xFF111827);

  // ── Brand & Primary ───────────────────────────────────────
  // Using a deep, refined indigo for primary actions
  static const Color primary = Color(0xFF2563EB); // Refined Blue
  static const Color primaryDark = Color(0xFF1E40AF);

  // ── Semantic (Colors for meaning ONLY) ──────────────────
  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color warning = Color(0xFFF59E0B); // Amber 500
  static const Color error = Color(0xFFEF4444); // Red 500
  static const Color info = Color(0xFF3B82F6); // Blue 500

  // ── Light Mode Surfaces ───────────────────────────────
  static const Color background = Color(0xFFFFFFFF); // Pure White
  static const Color surface = Color(0xFFFAFAFA); // Soft White
  static const Color border = Color(0xFFF1F5F9); // Very Soft Grey
  static const Color divider = Color(0xFFE2E8F0);

  // ── Dark Mode Surfaces (GitHub-like) ──────────────────
  static const Color backgroundDark = Color(0xFF0D1117); // GitHub Dark
  static const Color surfaceDark = Color(0xFF161B22); // GitHub Surface
  static const Color surfaceVariantDark = Color(0xFF21262D);
  static const Color borderDark = Color(0xFF30363D);
  static const Color dividerDark = Color(0xFF30363D);

  static const Color textPrimaryDark =
      Color(0xFFFFFFFF); // Pure White for better contrast
  static const Color textSecondaryDark =
      Color(0xFFE5E7EB); // Grey 200 for secondary
}
