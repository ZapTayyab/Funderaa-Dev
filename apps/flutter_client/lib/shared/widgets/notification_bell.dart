import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/domain/auth_notifier.dart';
import '../../features/notifications/domain/notification_notifier.dart';

import '../../core/theme/app_theme.dart';

class NotificationBell extends ConsumerWidget {
  final bool onLight;
  const NotificationBell({super.key, this.onLight = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) return const SizedBox.shrink();

    final isLight = onLight || Theme.of(context).brightness == Brightness.light;
    final count = ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color:
                isLight ? Colors.white : Colors.white.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(
              color: isLight
                  ? const Color(0xFFE2E8F0)
                  : Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Icon(
            Icons.notifications_none_rounded,
            size: 18,
            color: isLight ? const Color(0xFF0F172A) : Colors.white,
          ),
        ),
        if (count > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.error,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isLight ? Colors.white : AppTheme.background,
                  width: 2,
                ),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                count > 9 ? '9+' : '$count',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
