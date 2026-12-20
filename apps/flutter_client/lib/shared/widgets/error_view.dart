import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_sizes.dart';
import 'app_button.dart';

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final bool isInline;

  const ErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.isInline = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isPermissionError = message.contains('permission-denied') || 
                                 message.contains('permission') ||
                                 message.contains('unauthenticated');

    final String displayMessage = isPermissionError
        ? 'Your session may have expired or access is restricted. Please try refreshing or logging in again.'
        : message;

    if (isInline) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.errorLight.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.error.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                displayMessage,
                style: const TextStyle(
                  color: AppTheme.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(width: 8),
              IconButton(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, color: AppTheme.error, size: 20),
                visualDensity: VisualDensity.compact,
                tooltip: 'Refresh',
              ),
            ],
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.lg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppTheme.error.withValues(alpha: 0.1),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
            border: Border.all(color: AppTheme.error.withValues(alpha: 0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppTheme.errorLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: AppTheme.error,
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              Text(
                isPermissionError ? 'Access Interrupted' : 'Oops!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
              ),
              const SizedBox(height: AppSizes.sm),
              Text(
                displayMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSizes.xl),
                AppButton(
                  label: isPermissionError ? 'Refresh Session' : 'Try Again',
                  onPressed: onRetry,
                  width: 200,
                  icon: isPermissionError ? Icons.refresh_rounded : Icons.replay_rounded,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}