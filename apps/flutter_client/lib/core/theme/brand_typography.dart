import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'design_tokens.dart';

class BrandTypography {
  BrandTypography._();

  static TextStyle h1({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.h1Size,
        height: TypeScale.h1Height,
        fontWeight: FontWeight.w700,
        color: color ?? SemanticColors.textPrimary,
        letterSpacing: -0.5,
      );

  static TextStyle h2({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.h2Size,
        height: TypeScale.h2Height,
        fontWeight: FontWeight.w700,
        color: color ?? SemanticColors.textPrimary,
        letterSpacing: -0.3,
      );

  static TextStyle h3({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.h3Size,
        height: TypeScale.h3Height,
        fontWeight: FontWeight.w600,
        color: color ?? SemanticColors.textPrimary,
      );

  static TextStyle h4({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.h4Size,
        height: TypeScale.h4Height,
        fontWeight: FontWeight.w600,
        color: color ?? SemanticColors.textPrimary,
      );

  static TextStyle body({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.bodySize,
        height: TypeScale.bodyHeight,
        fontWeight: FontWeight.w400,
        color: color ?? SemanticColors.textSecondary,
      );

  static TextStyle bodySm({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.bodySmSize,
        height: TypeScale.bodySmHeight,
        fontWeight: FontWeight.w400,
        color: color ?? SemanticColors.textSecondary,
      );

  static TextStyle bodyMedium({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.bodySmSize,
        height: TypeScale.bodySmHeight,
        fontWeight: FontWeight.w500,
        color: color ?? SemanticColors.textPrimary,
      );

  static TextStyle caption({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.captionSize,
        height: TypeScale.captionHeight,
        fontWeight: FontWeight.w400,
        color: color ?? SemanticColors.textMuted,
      );

  static TextStyle label({Color? color}) => GoogleFonts.inter(
        fontSize: TypeScale.labelSize,
        height: TypeScale.labelHeight,
        fontWeight: FontWeight.w600,
        color: color ?? SemanticColors.textMuted,
        letterSpacing: 0.8,
      );

  static TextStyle amount({Color? color, double? size}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size ?? 22,
        fontWeight: FontWeight.w700,
        color: color ?? SemanticColors.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle amountSm({Color? color}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color ?? SemanticColors.textSecondary,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle txHash({Color? color}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: color ?? SemanticColors.textMuted,
      );
}