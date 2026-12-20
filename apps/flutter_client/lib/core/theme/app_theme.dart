import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'funderaa_colors.dart';
import 'funderaa_typography.dart';

/// Global Material theme backed by the Funderaa design tokens.
/// Legacy aliases remain temporarily so older feature screens can be migrated
/// without breaking their business logic.
class AppTheme {
  AppTheme._();

  // Brand
  static const Color primary = FunderaaColors.obsidianCharcoal;
  static const Color primaryDark = Color(0xFF0F0F0F);
  static const Color primaryLight = Color(0xFFEFEFF1);
  static const Color secondary = FunderaaColors.cobaltAccent;
  static const Color secondaryLight = Color(0xFFEFF6FF);
  static const Color warning = FunderaaColors.warningAmber;
  static const Color warningLight = FunderaaColors.warningSurface;
  static const Color error = FunderaaColors.dangerRed;
  static const Color errorLight = FunderaaColors.dangerSurface;
  static const Color success = FunderaaColors.successGreen;
  static const Color successLight = FunderaaColors.successSurface;
  static const Color info = FunderaaColors.cobaltAccent;
  static const Color infoLight = Color(0xFFEFF6FF);

  // Surfaces
  static const Color background = FunderaaColors.canvasPearl;
  static const Color surface = FunderaaColors.pureWhite;
  static const Color surfaceVariant = Color(0xFFF5F6F8);
  static const Color border = Color(0xFFE7E9ED);
  static const Color borderStrong = Color(0xFFD6D9DF);

  // Text
  static const Color textPrimary = FunderaaColors.obsidianCharcoal;
  static const Color textSecondary = FunderaaColors.slateBody;
  static const Color textMuted = FunderaaColors.mutedLabel;
  static const Color textDisabled = Color(0xFFB8BDC6);

  // Entry screens now use the pearl canvas.
  static const Color entryBg1 = FunderaaColors.canvasPearl;
  static const Color entryBg2 = Color(0xFFF8F9FB);
  static const Color entryBg3 = Color(0xFFF1F3F6);
  static const Gradient entryGradient = FunderaaColors.pearlRadial;
  static const Gradient splashGradient = FunderaaColors.pearlRadial;

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1A1A1A), Color(0xFF2E2E2E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF16A34A), Color(0xFF22C55E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blockchainGradient = LinearGradient(
    colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFB45309), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient premiumOcean = LinearGradient(
    colors: [Color(0xFF1A1A1A), Color(0xFF334155)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient premiumPrimary = primaryGradient;
  static const LinearGradient sunsetGold = goldGradient;
  static const LinearGradient emeraldGradient = greenGradient;

  static List<BoxShadow> get premiumShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.10),
          blurRadius: 40,
          offset: const Offset(0, 16),
          spreadRadius: -14,
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static TextStyle get h1 => FunderaaTypography.h1;
  static TextStyle get sectionLabel => FunderaaTypography.caption.copyWith(
        letterSpacing: 1.2,
        fontWeight: FontWeight.w600,
      );
  static TextStyle get numeric => FunderaaTypography.mono;

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      canvasColor: background,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: const ColorScheme.light(
        primary: primary,
        onPrimary: Colors.white,
        secondary: secondary,
        onSecondary: Colors.white,
        surface: surface,
        onSurface: textPrimary,
        error: error,
        onError: Colors.white,
        outline: border,
        surfaceContainerHighest: surfaceVariant,
      ),
      textTheme: textTheme.copyWith(
        headlineLarge: FunderaaTypography.display,
        headlineMedium: FunderaaTypography.h1,
        headlineSmall: FunderaaTypography.h2,
        titleMedium: FunderaaTypography.sectionTitle,
        bodyLarge: FunderaaTypography.body,
        bodyMedium: FunderaaTypography.body,
        bodySmall: FunderaaTypography.caption,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        titleTextStyle: FunderaaTypography.sectionTitle.copyWith(fontSize: 17),
        iconTheme: const IconThemeData(color: textSecondary),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: border),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE5E7EB),
          disabledForegroundColor: const Color(0xFF9CA3AF),
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: FunderaaTypography.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          backgroundColor: Colors.white.withValues(alpha: 0.55),
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: FunderaaTypography.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: FunderaaTypography.button.copyWith(fontSize: 14),
          minimumSize: const Size(44, 44),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.62),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: FunderaaColors.subtleBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: FunderaaColors.subtleBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        labelStyle: GoogleFonts.inter(color: textSecondary, fontSize: 14),
        hintStyle: GoogleFonts.inter(color: FunderaaColors.placeholderGray, fontSize: 14),
        errorStyle: GoogleFonts.inter(color: error, fontSize: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        labelStyle: GoogleFonts.inter(fontSize: 12, color: textSecondary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBarrierColor: Colors.black.withValues(alpha: 0.28),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: FunderaaTypography.sectionTitle.copyWith(fontSize: 18),
        contentTextStyle: FunderaaTypography.body,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: Color(0xFFE7E9ED),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
