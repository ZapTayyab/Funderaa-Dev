import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';

class AppTypography {
  static TextTheme textTheme() {
    final base = GoogleFonts.poppinsTextTheme();

    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 32, height: 40 / 32, fontWeight: FontWeight.w800, color: AppTheme.textPrimary,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 24, height: 32 / 24, fontWeight: FontWeight.w700, color: AppTheme.textPrimary,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w600, color: AppTheme.textPrimary,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w400, color: AppTheme.textSecondary,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14, height: 22 / 14, fontWeight: FontWeight.w400, color: AppTheme.textSecondary,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w500, color: AppTheme.textMuted,
      ),
    );
  }
}