import 'package:flutter/material.dart';
import 'global_search_overlay.dart';
import '../../core/theme/app_theme.dart';

class SearchIconButton extends StatelessWidget {
  const SearchIconButton({super.key});

  void _showSearch(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Search',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, _, __) => const GlobalSearchOverlay(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.search, color: AppTheme.textMuted),
      onPressed: () => _showSearch(context),
      tooltip: 'Search (Ctrl+K)',
    );
  }
}
