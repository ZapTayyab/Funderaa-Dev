import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/notification_model.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/enums/user_role.dart';
import '../../auth/domain/auth_notifier.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/routing/route_names.dart';
import 'package:go_router/go_router.dart';

class NotificationListScreen extends ConsumerWidget {
  const NotificationListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) return const Scaffold(body: Center(child: Text('Please log in')));

    final userIds = [
      user.uid,
      if (user.role == UserRole.admin) 'admin_broadcast',
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance
                  .collection('notifications')
                  .where('userId', whereIn: userIds)
                  .where('read', isEqualTo: false)
                  .get()
                  .then((snap) {
                    for (var doc in snap.docs) {
                      doc.reference.update({'read': true});
                    }
                  });
            },
            child: const Text('Mark all as read'),
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('userId', whereIn: userIds)
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map((snap) => snap.docs.map((doc) => NotificationModel.fromFirestore(doc)).toList()),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          final list = snapshot.data ?? [];
          if (list.isEmpty) {
            return const EmptyStateView(
              title: 'No notifications',
              subtitle: 'We\'ll let you know when something important happens.',
              icon: Icons.notifications_none,
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              // Streams auto-refresh, but this provides a visual way to "re-check"
              await Future.delayed(const Duration(milliseconds: 500));
            },
            color: AppTheme.primary,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(color: Colors.white10),
              itemBuilder: (context, index) {
                final n = list[index];
                return _NotificationTile(notification: n);
              },
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () {
        FirebaseFirestore.instance.collection('notifications').doc(notification.id).update({'read': true});
        
        if (notification.type == 'new_funding_round') {
          final startupId = notification.metadata?['startupId'];
          if (startupId != null) {
            context.push(RouteNames.adminStartupDetail.replaceAll(':startupId', startupId));
          }
        } else if (notification.type == 'new_submission') {
          context.push(RouteNames.adminPaymentReview);
        } else if (notification.type == 'profit_available') {
          context.push(RouteNames.myInvestments);
        }
      },
      leading: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: _getColor(notification.type).withValues(alpha: 0.1), shape: BoxShape.circle),
        child: Icon(_getIcon(notification.type), color: _getColor(notification.type), size: 20),
      ),
      title: Text(notification.title, style: TextStyle(color: AppTheme.textPrimary, fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold, fontSize: 14)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(notification.message, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(_timeAgo(notification.createdAt), style: const TextStyle(color: Colors.white24, fontSize: 10)),
        ],
      ),
      trailing: !notification.isRead ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle)) : null,
      contentPadding: EdgeInsets.zero,
    );
  }

  IconData _getIcon(String type) {
    if (type.contains('approved')) return Icons.check_circle_outline;
    if (type.contains('rejected')) return Icons.error_outline;
    if (type.contains('payment')) return Icons.payment;
    if (type == 'profit_available') return Icons.trending_up;
    return Icons.info_outline;
  }

  Color _getColor(String type) {
    if (type.contains('approved')) return Colors.green;
    if (type.contains('rejected')) return Colors.red;
    if (type == 'profit_available') return Colors.orange;
    return Colors.blue;
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}
