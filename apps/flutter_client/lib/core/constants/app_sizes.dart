import 'package:flutter/material.dart';

/// VentureLink Design System — Spacing & Radius Tokens
class AppSizes {
  AppSizes._();

  // ── Spacing Scale (4px base) ─────────────────────────────
  static const double s1  = 4.0;
  static const double s2  = 8.0;
  static const double s3  = 12.0;
  static const double s4  = 16.0;
  static const double s5  = 20.0;
  static const double s6  = 24.0;
  static const double s8  = 32.0;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
  static const double s16 = 64.0;

  // Aliases
  static const double xs  = s1;
  static const double sm  = s2;
  static const double md  = s4;
  static const double lg  = s6;
  static const double xl  = s8;
  static const double xxl = s12;

  // ── Radius Tokens ────────────────────────────────────────
  // r4  = micro (badges inline)
  // r8  = small (chips, tags)
  // r10 = inputs, buttons
  // r14 = cards
  // r20 = major containers, modals
  // r999 = full pill
  static const double radiusXs   = 4.0;
  static const double radiusSm   = 8.0;
  static const double radiusMd   = 10.0;   // inputs, buttons
  static const double radiusLg   = 14.0;   // cards
  static const double radiusXl   = 20.0;   // containers, sheets
  static const double radiusFull = 999.0;
  static const double pill = 999.0;  // pills, chips

  // ── Elevation Tokens ─────────────────────────────────────
  static const double elevation0 = 0.0;
  static const double elevation1 = 2.0;
  static const double elevationSm = 2.0;
  static const double elevation2 = 4.0;
  static const double elevation3 = 8.0;

  // ── Icon Sizes ───────────────────────────────────────────
  static const double iconXs = 14.0;
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;
  static const double iconXl = 32.0;

  // ── Touch Targets (min 44px for accessibility) ────────────
  static const double touchTarget = 44.0;

  // ── Button Heights ───────────────────────────────────────
  static const double buttonSm  = 36.0;
  static const double buttonMd  = 48.0;
  static const double buttonLg  = 52.0;
  static const double buttonHeightMd = 48.0;
  static const double buttonHeightLg = 52.0;

  // ── Content Width ────────────────────────────────────────
  static const double maxContentWidth = 1200.0;
  static const double maxFormWidth    = 480.0;

  // ── App Bar ──────────────────────────────────────────────
  static const double appBarHeight = 64.0;

  // ── Motion Durations ─────────────────────────────────────
  static const Duration micro      = Duration(milliseconds: 120);
  static const Duration transition = Duration(milliseconds: 220);
  static const Duration page       = Duration(milliseconds: 320);
}

// Aliases for legacy code compatibility during migration
typedef Spacing = AppSizes;
typedef VLRadius = AppSizes;

class SemanticColors {
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color primary = Color(0xFF1A73E8);
  static const Color success = Color(0xFF16A34A);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFFFB300);
}