import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/models/startup_model.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../startups/domain/startup_notifier.dart';

final allStartupsAdminProvider =
    StreamProvider<List<StartupModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return FirebaseService.firestore
      .collection('startups')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(StartupModel.fromFirestore).toList());
});

final pendingStartupsAdminProvider =
    StreamProvider<List<StartupModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(startupRepositoryProvider).watchPendingStartups();
});

class AdminState {
  final bool isLoading;
  final bool isActing;
  final String? error;
  final Map<String, dynamic>? metrics;

  const AdminState({
    this.isLoading = false,
    this.isActing = false,
    this.error,
    this.metrics,
  });

  AdminState copyWith({
    bool? isLoading,
    bool? isActing,
    String? error,
    Map<String, dynamic>? metrics,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      isActing: isActing ?? this.isActing,
      error: error,
      metrics: metrics ?? this.metrics,
    );
  }
}

class AdminNotifier extends StateNotifier<AdminState> {
  AdminNotifier() : super(const AdminState());

  Future<void> loadMetrics() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final db = FirebaseService.firestore;
      final users = await db.collection('users').get();
      final startups = await db.collection('startups').get();
      final pending = await db
          .collection('startups')
          .where('status', isEqualTo: 'pending')
          .get();
      final investments = await db.collection('investments').get();

      double totalRaised = 0;
      for (final doc in investments.docs) {
        totalRaised += (doc.data()['amount'] as num?)?.toDouble() ?? 0;
      }

      state = state.copyWith(
        isLoading: false,
        metrics: {
          'totalUsers': users.size,
          'totalStartups': startups.size,
          'pendingStartups': pending.size,
          'totalRaised': totalRaised,
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> approveStartup(String startupId, {String? note}) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection('startups')
          .doc(startupId)
          .update({
        'status': 'approved',
        'rejectionReason': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> rejectStartup(String startupId, {String? note}) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection('startups')
          .doc(startupId)
          .update({
        'status': 'rejected',
        'rejectionReason': note,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }
}

final adminNotifierProvider =
    StateNotifierProvider<AdminNotifier, AdminState>(
  (ref) => AdminNotifier(),
);