import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FDRBadge extends StatelessWidget {
  final String startupNumber;
  final bool showCopyButton;

  const FDRBadge({
    super.key,
    required this.startupNumber,
    this.showCopyButton = false,
  });

  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: startupNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reference number $startupNumber copied!'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _copyToClipboard(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE0E7FF), // Indigo 100
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.3)), // Indigo 500
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              startupNumber,
              style: const TextStyle(
                color: Color(0xFF4338CA), // Indigo 700
                fontSize: 11,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace', // Use monospace as requested
                letterSpacing: 0.5,
              ),
            ),
            if (showCopyButton) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.copy_rounded,
                size: 14,
                color: Color(0xFF4338CA),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
