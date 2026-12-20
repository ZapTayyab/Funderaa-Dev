import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/firebase_service.dart';
import '../../../shared/enums/user_role.dart';
import '../../auth/domain/auth_notifier.dart';

final unreadNotificationsCountProvider = StreamProvider.autoDispose<int>((ref) {
  final user = ref.watch(authNotifierProvider).user;
  if (user == null) return const Stream.empty();

  final userIds = [
    user.uid,
    if (user.role == UserRole.admin) 'admin_broadcast',
  ];

  return FirebaseService.firestore
      .collection('notifications')
      .where('userId', whereIn: userIds)
      .where('read', isEqualTo: false)
      .snapshots()
      .map((snapshot) => snapshot.docs.length);
});
