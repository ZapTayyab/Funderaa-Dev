import 'package:flutter/material.dart';

/// VentureLink Design Token System
/// Single source of truth for all visual decisions

// ── Spacing Scale (4pt base) ────────────────────────────────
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
class Radius {
  Radius._();
  static const double xs = 6;
  static const double sm = 10;   // inputs, buttons
  static const double md = 14;   // cards
  static const double lg = 20;   // major containers
  static const double xl = 28;   // modals, sheets
  static const double pill = 999; // chips, badges
}

// ── Elevation / Shadow Tokens ───────────────────────────────
class Elevation {
  Elevation._();

  static List<BoxShadow> none = [];

  static List<BoxShadow> low = [
    BoxShadow(
      color: Colors.black.withOpacity(0.12),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> medium = [
    BoxShadow(
      color: Colors.black.withOpacity(0.2),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> high = [
    BoxShadow(
      color: Colors.black.withOpacity(0.3),
      blurRadius: 32,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> brand(Color color) => [
        BoxShadow(
          color: color.withOpacity(0.35),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ];
}

// ── Motion Tokens ───────────────────────────────────────────
class Motion {
  Motion._();

  // Durations
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration state = Duration(milliseconds: 220);
  static const Duration page = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 500);

  // Curves — easeOutCubic family for consistency
  static const Curve standard = Curves.easeOutCubic;
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve spring = Curves.elasticOut;
}

// ── Semantic Color Tokens ───────────────────────────────────
class SemanticColors {
  SemanticColors._();

  // Surface hierarchy
  static const Color surface0 = Color(0xFF0A0F1E); // page background
  static const Color surface1 = Color(0xFF111827); // cards
  static const Color surface2 = Color(0xFF1A2035); // elevated cards
  static const Color surface3 = Color(0xFF1E293B); // inputs, hover

  // Text hierarchy
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF475569);
  static const Color textDisabled = Color(0xFF334155);

  // Status 500 scale
  static const Color success500 = Color(0xFF00C896);
  static const Color success400 = Color(0xFF00E5A0);
  static const Color success100 = Color(0xFF0A2E22);

  static const Color warning500 = Color(0xFFFFB300);
  static const Color warning400 = Color(0xFFFFD54F);
  static const Color warning100 = Color(0xFF2E1F00);

  static const Color error500 = Color(0xFFEF4444);
  static const Color error400 = Color(0xFFF87171);
  static const Color error100 = Color(0xFF2E0A0A);

  static const Color info500 = Color(0xFF1A73E8);
  static const Color info400 = Color(0xFF4FC3F7);
  static const Color info100 = Color(0xFF0A1628);

  // Border tokens
  static const Color borderSubtle = Color(0x14FFFFFF);   // rgba(255,255,255,0.08)
  static const Color borderDefault = Color(0x1FFFFFFF);  // rgba(255,255,255,0.12)
  static const Color borderStrong = Color(0x33FFFFFF);   // rgba(255,255,255,0.20)
}

// ── Type Scale ──────────────────────────────────────────────
class TypeScale {
  TypeScale._();

  // H1 32/40
  static const double h1Size = 32;
  static const double h1Height = 1.25; // 40/32

  // H2 24/32
  static const double h2Size = 24;
  static const double h2Height = 1.33;

  // H3 20/28
  static const double h3Size = 20;
  static const double h3Height = 1.4;

  // H4 17/24
  static const double h4Size = 17;
  static const double h4Height = 1.41;

  // Body 16/24
  static const double bodySize = 16;
  static const double bodyHeight = 1.5;

  // Body Small 14/20
  static const double bodySmSize = 14;
  static const double bodySmHeight = 1.43;

  // Caption 13/18
  static const double captionSize = 13;
  static const double captionHeight = 1.38;

  // Label (all-caps) 11/16
  static const double labelSize = 11;
  static const double labelHeight = 1.45;

  // Tabular numbers feature for financial data
  static const String tabularFeature = 'tnum';
}