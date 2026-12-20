import 'package:flutter/material.dart';

/// Funderaa pearl/obsidian/cobalt design tokens.
class FunderaaColors {
  FunderaaColors._();

  static const Color canvasPearl = Color(0xFFFAFAFB);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color obsidianCharcoal = Color(0xFF1A1A1A);
  static const Color obsidianHover = Color(0xFF2E2E2E);
  static const Color cobaltAccent = Color(0xFF3B82F6);
  static const Color cobaltDeep = Color(0xFF1E3A8A);

  static Color get wordmarkGhost => const Color(0xFFE7EAEE).withValues(alpha: 0.8);
  static const Color slateBody = Color(0xFF525A66);
  static const Color mutedLabel = Color(0xFF6B7280);
  static const Color placeholderGray = Color(0xFF8A929E);

  static Color get subtleBorder => Colors.black.withValues(alpha: 0.08);
  static Color get glassWhiteFill => Colors.white.withValues(alpha: 0.50);
  static Color get glassSheetFill => Colors.white.withValues(alpha: 0.82);
  static Color get glassBorder => Colors.white.withValues(alpha: 0.75);

  static const Color successGreen = Color(0xFF16A34A);
  static const Color successSurface = Color(0xFFF0FDF4);
  static const Color warningAmber = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFFFBEB);
  static const Color dangerRed = Color(0xFFB91C1C);
  static const Color dangerSurface = Color(0xFFFEF2F2);
  static const Color tetherTeal = Color(0xFF44A893);
  static const Color usdcBlue = Color(0xFF2775CA);

  static const RadialGradient pearlRadial = RadialGradient(
    center: Alignment(0, -0.1),
    radius: 1.15,
    colors: [Color(0xFFFFFFFF), Color(0xFFF8F9FB), Color(0xFFF1F3F6)],
    stops: [0, 0.78, 1],
  );

  static const LinearGradient obsidianPill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2E2E2E), Color(0xFF141414), Color(0xFF0A0A0A)],
  );
}
