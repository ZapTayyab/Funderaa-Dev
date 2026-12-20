import 'package:flutter/material.dart' hide Radius;

// ── Spacing Scale ───────────────────────────────────────────
class Spacing {
  Spacing._();
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
  static const double s16 = 64;
}

// ── Border Radius Tokens ────────────────────────────────────
// Named VLRadius to avoid conflict with Flutter's Radius class
class VLRadius {
  VLRadius._();
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

// ── Elevation / Shadow Tokens ───────────────────────────────
class Elevation {
  Elevation._();

  static List<BoxShadow> get none => [];

  static List<BoxShadow> get low => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get medium => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.2),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get high => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.3),
          blurRadius: 32,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> brand(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: 0.35),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ];
}

// ── Motion Tokens ───────────────────────────────────────────
class Motion {
  Motion._();
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration state = Duration(milliseconds: 220);
  static const Duration page = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 500);
  static const Curve standard = Curves.easeOutCubic;
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
}

// ── Semantic Color Tokens ───────────────────────────────────
class SemanticColors {
  SemanticColors._();

  static const Color surface0 = Color(0xFFFAFAFB);
  static const Color surface1 = Color(0xFFFFFFFF);
  static const Color surface2 = Color(0xFFF5F6F8);
  static const Color surface3 = Color(0xFFEEF0F4);

  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF525A66);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textDisabled = Color(0xFF8A929E);

  static const Color success500 = Color(0xFF16A34A);
  static const Color success400 = Color(0xFF22C55E);
  static const Color success100 = Color(0xFFF0FDF4);

  static const Color warning500 = Color(0xFFB45309);
  static const Color warning400 = Color(0xFFD97706);
  static const Color warning100 = Color(0xFFFFFBEB);

  static const Color error500 = Color(0xFFB91C1C);
  static const Color error400 = Color(0xFFDC2626);
  static const Color error100 = Color(0xFFFEF2F2);

  static const Color info500 = Color(0xFF1E40AF);
  static const Color info400 = Color(0xFF3B82F6);
  static const Color info100 = Color(0xFFEFF6FF);

  static const Color borderSubtle = Color(0x0D000000);
  static const Color borderDefault = Color(0x14000000);
  static const Color borderStrong = Color(0x24000000);
}

// ── Type Scale ──────────────────────────────────────────────
class TypeScale {
  TypeScale._();
  static const double h1Size = 32;
  static const double h1Height = 1.25;
  static const double h2Size = 24;
  static const double h2Height = 1.33;
  static const double h3Size = 20;
  static const double h3Height = 1.4;
  static const double h4Size = 17;
  static const double h4Height = 1.41;
  static const double bodySize = 16;
  static const double bodyHeight = 1.5;
  static const double bodySmSize = 14;
  static const double bodySmHeight = 1.43;
  static const double captionSize = 13;
  static const double captionHeight = 1.38;
  static const double labelSize = 11;
  static const double labelHeight = 1.45;
}