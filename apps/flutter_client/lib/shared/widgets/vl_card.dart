import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_sizes.dart';

/// VentureLink premium card with inner border and noise texture
class VLCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool showBorder;
  final List<BoxShadow>? shadows;
  final double? borderRadius;
  final LinearGradient? gradient;

  const VLCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.backgroundColor,
    this.showBorder = true,
    this.shadows,
    this.borderRadius,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: gradient == null
            ? (backgroundColor ?? AppTheme.surfaceVariant)
            : null,
        gradient: gradient,
        borderRadius:
            BorderRadius.circular(borderRadius ?? AppSizes.radiusMd),
        border: showBorder
            ? Border.all(color: AppTheme.border, width: 1)
            : null,
        boxShadow: shadows ?? AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius:
            BorderRadius.circular(borderRadius ?? AppSizes.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius:
              BorderRadius.circular(borderRadius ?? AppSizes.radiusMd),
          splashColor: Colors.white.withValues(alpha: 0.04),
          highlightColor: Colors.white.withValues(alpha: 0.02),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(Spacing.s4),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Stat card with gradient accent
class VLStatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final LinearGradient gradient;
  final String? change;
  final bool? changePositive;

  const VLStatCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.gradient,
    this.change,
    this.changePositive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Spacing.s4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              if (change != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (changePositive ?? true)
                        ? const Color.fromARGB(255, 255, 255, 255)
                        : const Color.fromARGB(255, 252, 251, 251),
                    borderRadius:
                        BorderRadius.circular(AppSizes.radiusFull),
                  ),
                  child: Text(
                    change!,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: (changePositive ?? true)
                          ? AppTheme.success
                          : AppTheme.error,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Spacing.s3),
          Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTheme.sectionLabel),
        ],
      ),
    );
  }
}