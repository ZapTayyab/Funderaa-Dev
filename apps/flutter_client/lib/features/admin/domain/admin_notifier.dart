import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/models/investment_model.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../../shared/enums/verification_status.dart';
import '../../../shared/models/user_model.dart';

final allStartupsAdminProvider = StreamProvider<List<StartupModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return FirebaseService.firestore
      .collection(FirebaseService.startupsCollection)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(StartupModel.fromFirestore).toList());
});

final pendingStartupsAdminProvider = StreamProvider<List<StartupModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(startupRepositoryProvider).watchPendingStartups();
});

final pendingVerificationsProvider = StreamProvider<List<UserModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return FirebaseService.firestore
      .collection(FirebaseService.usersCollection)
      .where('verificationStatus', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs.map(UserModel.fromFirestore).toList());
});

final allInvestmentsAdminProvider =
    StreamProvider<List<InvestmentModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return FirebaseService.firestore
      .collection(FirebaseService.investmentsCollection)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(InvestmentModel.fromFirestore).toList());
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
      final users = await db.collection(FirebaseService.usersCollection).get();
      final startups =
          await db.collection(FirebaseService.startupsCollection).get();
      final pending = await db
          .collection(FirebaseService.startupsCollection)
          .where('status', isEqualTo: 'submitted')
          .get();
      final pendingVerif = await db
          .collection(FirebaseService.usersCollection)
          .where('verificationStatus', isEqualTo: 'pending')
          .get();
      final investments =
          await db.collection(FirebaseService.investmentsCollection).get();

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
          'pendingVerifications': pendingVerif.size,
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
          .collection(FirebaseService.startupsCollection)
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

  Future<void> conditionallyApproveStartup(String startupId,
      {String? note}) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .update({
        'status': 'conditionally_approved',
        'adminNotes': note,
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
          .collection(FirebaseService.startupsCollection)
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

  Future<void> deleteStartup(String startupId) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .delete();
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> updateStartup(
      String startupId, Map<String, dynamic> data) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> deleteFundingRound(String roundId) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(roundId)
          .delete();
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> updateFundingRound(
      String roundId, Map<String, dynamic> data) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(roundId)
          .update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<int> closeFullyFundedRounds() async {
    state = state.copyWith(isActing: true, error: null);
    try {
      final db = FirebaseService.firestore;
      final roundsSnap = await db
          .collection(FirebaseService.fundingRoundsCollection)
          .where('status', isEqualTo: 'open')
          .get();

      int closedCount = 0;
      final batch = db.batch();

      for (final doc in roundsSnap.docs) {
        final data = doc.data();
        final raised = (data['raisedAmount'] as num?)?.toDouble() ?? 0.0;
        final target = (data['targetAmount'] as num?)?.toDouble() ?? 0.0;
        if (target > 0 && raised >= target) {
          batch.update(doc.reference, {
            'status': 'closed',
            'updatedAt': FieldValue.serverTimestamp(),
          });
          closedCount++;
        }
      }

      if (closedCount > 0) {
        await batch.commit();
      }

      state = state.copyWith(isActing: false);
      return closedCount;
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> assignReferenceNumber(String startupId) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.functions
          .httpsCallable('assignStartupNumber')
          .call({
        'startupId':
            startupId, // Note: The CF currently searches for ALL FDR-000000,
        // but we can make it selective or just let it run.
        // Actually, my CF implementation processes ALL.
        // Let's refine the CF slightly or just call it.
      });
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> updateInvestment(
      String investmentId, Map<String, dynamic> data) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.investmentsCollection)
          .doc(investmentId)
          .update(data);
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> recordManualDistribution({
    required String investmentId,
    required String roundId,
    required double profitAmountUsd,
    required String payoutMethod,
    required String payoutReference,
    required double companyValuationAtDistribution,
    String? distributionTxHash,
  }) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      final db = FirebaseService.firestore;
      final investmentRef = db
          .collection(FirebaseService.investmentsCollection)
          .doc(investmentId);
      final roundRef =
          db.collection(FirebaseService.fundingRoundsCollection).doc(roundId);

      await db.runTransaction((transaction) async {
        final snapshot = await transaction.get(investmentRef);
        if (!snapshot.exists) {
          throw StateError('Investment record not found.');
        }

        final data = snapshot.data() as Map<String, dynamic>;
        final previousProfit =
            (data['profitAmountUsd'] as num?)?.toDouble() ?? 0;
        final previousStatus =
            (data['distributionStatus'] as String?)?.toLowerCase();
        final hasTxHash = (distributionTxHash ?? '').trim().isNotEmpty;
        final nextStatus = hasTxHash ? 'recorded_on_chain' : 'distributed';
        final firstDistribution = previousStatus != 'distributed' &&
            previousStatus != 'recorded_on_chain';
        final delta = firstDistribution
            ? profitAmountUsd
            : profitAmountUsd - previousProfit;

        transaction.update(investmentRef, {
          'distributionStatus': nextStatus,
          'distributionTxHash': hasTxHash ? distributionTxHash!.trim() : null,
          'distributionRecordedAt': FieldValue.serverTimestamp(),
          'profitAmountUsd': profitAmountUsd,
          'distributionPayoutMethod': payoutMethod,
          'distributionPayoutReference': payoutReference,
          'companyValuationAtDistribution': companyValuationAtDistribution,
        });

        transaction.update(roundRef, {
          'totalDistributedUsd': FieldValue.increment(delta),
          'lastDistributionAt': FieldValue.serverTimestamp(),
          'distributionCount': FieldValue.increment(firstDistribution ? 1 : 0),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> deleteInvestment(String investmentId) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      await FirebaseService.firestore
          .collection(FirebaseService.investmentsCollection)
          .doc(investmentId)
          .delete();
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> moderateVerification({
    required String uid,
    required bool approve,
    String? reason,
  }) async {
    state = state.copyWith(isActing: true, error: null);
    try {
      final status =
          approve ? VerificationStatus.verified : VerificationStatus.rejected;
      await FirebaseService.firestore
          .collection(FirebaseService.usersCollection)
          .doc(uid)
          .update({
        'verificationStatus': status.name,
        'isVerified': approve,
        'verificationRejectionReason': approve ? null : reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      state = state.copyWith(isActing: false);
    } catch (e) {
      state = state.copyWith(isActing: false, error: e.toString());
      rethrow;
    }
  }
}

final adminNotifierProvider = StateNotifierProvider<AdminNotifier, AdminState>(
  (ref) => AdminNotifier(),
);

final startupRoundsAdminProvider =
    StreamProvider.family<List<FundingRoundModel>, String>((ref, startupId) {
  return FirebaseService.firestore
      .collection(FirebaseService.fundingRoundsCollection)
      .where('startupId', isEqualTo: startupId)
      .snapshots()
      .map((s) => s.docs.map(FundingRoundModel.fromFirestore).toList());
});

final allRoundsAdminProvider = StreamProvider<List<FundingRoundModel>>((ref) {
  return FirebaseService.firestore
      .collection(FirebaseService.fundingRoundsCollection)
      .snapshots()
      .map((s) => s.docs.map(FundingRoundModel.fromFirestore).toList());
});

final roundInvestmentsProvider =
    StreamProvider.family<List<InvestmentModel>, String>((ref, roundId) {
  return FirebaseService.firestore
      .collection(FirebaseService.investmentsCollection)
      .where('roundId', isEqualTo: roundId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(InvestmentModel.fromFirestore).toList());
});

final investorPortfolioProvider =
    StreamProvider.family<List<InvestmentModel>, String>((ref, investorId) {
  return FirebaseService.firestore
      .collection(FirebaseService.investmentsCollection)
      .where('investorId', isEqualTo: investorId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(InvestmentModel.fromFirestore).toList());
});

final startupInvestmentsProvider =
    StreamProvider.family<List<InvestmentModel>, String>((ref, startupId) {
  return FirebaseService.firestore
      .collection(FirebaseService.investmentsCollection)
      .where('startupId', isEqualTo: startupId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(InvestmentModel.fromFirestore).toList());
});
