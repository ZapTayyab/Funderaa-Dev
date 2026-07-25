import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/auth/domain/auth_notifier.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/enums/user_role.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) return const SizedBox.shrink();

    final userIds = [
      user.uid,
      if (user.role == UserRole.admin) 'admin_broadcast',
    ];

    return StreamBuilder<int>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', whereIn: userIds)
          .where('read', isEqualTo: false)
          .snapshots()
          .map((s) => s.docs.length),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08), 
                shape: BoxShape.circle, 
                border: Border.all(color: Colors.white.withOpacity(0.18))
              ),
              child: const Icon(Icons.notifications_none_rounded, size: 18, color: Colors.white),
            ),
            if (count > 0)
              Positioned(
                right: 0, top: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.background, width: 2),
                  ),
                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                  child: Text(
                    count > 9 ? '9+' : '$count', 
                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold), 
                    textAlign: TextAlign.center
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
