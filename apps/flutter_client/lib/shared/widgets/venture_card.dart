import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_sizes.dart';

/// Premium card with optional gradient top border
class VentureCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final LinearGradient? accentGradient;
  final Color? backgroundColor;
  final bool showBorder;

  const VentureCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.accentGradient,
    this.backgroundColor,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: showBorder
            ? Border.all(color: AppTheme.border, width: 1)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Stack(
          children: [
            // Subtle noise texture effect
            Positioned.fill(
              child: Opacity(
                opacity: 0.02,
                child: Image.asset(
                  'assets/images/noise.png',
                  repeat: ImageRepeat.repeat,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            // Optional gradient accent line at top
            if (accentGradient != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: accentGradient,
                  ),
                ),
              ),
            // Content
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                splashColor: AppTheme.primary.withValues(alpha: 0.06),
                highlightColor: AppTheme.primary.withValues(alpha: 0.03),
                child: Padding(
                  padding: padding ?? const EdgeInsets.all(AppSizes.md),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Status badge widget
class StatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  factory StatusBadge.pending() => StatusBadge(
        label: 'Pending Review',
        backgroundColor: AppTheme.warning.withValues(alpha: 0.1),
        textColor: AppTheme.warning,
        icon: Icons.hourglass_empty_rounded,
      );

  factory StatusBadge.approved() => StatusBadge(
        label: 'Approved',
        backgroundColor: AppTheme.success.withValues(alpha: 0.1),
        textColor: AppTheme.success,
        icon: Icons.verified_rounded,
      );

  factory StatusBadge.rejected() => StatusBadge(
        label: 'Rejected',
        backgroundColor: AppTheme.error.withValues(alpha: 0.1),
        textColor: AppTheme.error,
        icon: Icons.cancel_rounded,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Special category badge widget
class SpecialCategoryBadge extends StatelessWidget {
  const SpecialCategoryBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.1), // Emerald green
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.volunteer_activism_rounded, size: 12, color: Color(0xFF10B981)),
          SizedBox(width: 4),
          Text(
            'Special Impact',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF10B981),
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Blockchain verified badge
class BlockchainBadge extends StatelessWidget {
  final String? txHash;
  final bool isVerified;

  const BlockchainBadge({
    super.key,
    this.txHash,
    this.isVerified = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: AppTheme.blockchainGradient,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B2FBE).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_rounded,
              color: Colors.white, size: 12),
          const SizedBox(width: 5),
          Text(
            isVerified ? 'On-Chain Verified' : 'Blockchain Pending',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Data confidence widget
class DataConfidenceRow extends StatelessWidget {
  final String lastUpdated;
  final bool isLive;

  const DataConfidenceRow({
    super.key,
    required this.lastUpdated,
    this.isLive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isLive ? AppTheme.success : AppTheme.textMuted,
            boxShadow: isLive
                ? [
                    BoxShadow(
                      color: AppTheme.success.withValues(alpha: 0.4),
                      blurRadius: 4,
                      spreadRadius: 1,
                    )
                  ]
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          isLive ? 'Live · Updated $lastUpdated' : 'Last updated $lastUpdated',
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textMuted,
          ),
        ),
      ],
    );
  }
}