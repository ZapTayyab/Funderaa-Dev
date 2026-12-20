
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'funderaa_colors.dart';

class FunderaaTypography {
  FunderaaTypography._();

  static TextStyle get display => GoogleFonts.inter(
        fontSize: 32,
        height: 1.05,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.1,
        color: FunderaaColors.obsidianCharcoal,
      );

  static TextStyle get h1 => GoogleFonts.inter(
        fontSize: 26,
        height: 1.12,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.78,
        color: FunderaaColors.obsidianCharcoal,
      );

  static TextStyle get h2 => GoogleFonts.inter(
        fontSize: 20,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.45,
        color: FunderaaColors.obsidianCharcoal,
      );

  static TextStyle get sectionTitle => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: FunderaaColors.obsidianCharcoal,
      );

  static TextStyle get body => GoogleFonts.inter(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: FunderaaColors.slateBody,
      );

  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: FunderaaColors.mutedLabel,
      );

  static TextStyle get button => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      );

  static TextStyle get mono => GoogleFonts.jetBrainsMono(
        fontFeatures: const [FontFeature.tabularFigures()],
        color: FunderaaColors.obsidianCharcoal,
      );

  static TextStyle get wordmark => GoogleFonts.inter(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.04,
        height: 0.88,
      );
}
