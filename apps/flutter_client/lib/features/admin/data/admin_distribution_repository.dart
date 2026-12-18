import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/blockchain_service.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/models/investment_model.dart';
import '../domain/profit_distribution_calculator.dart';
import '../domain/profit_distribution_model.dart';

class AdminDistributionRepository {
  final FirebaseFirestore _db = FirebaseService.firestore;

  Stream<List<ProfitDistributionModel>> watchDistributions() {
    return _db
        .collection('profitDistributions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ProfitDistributionModel.fromFirestore).toList());
  }

  Stream<List<InvestmentModel>> watchDistributionInvestments(String batchId) {
    return _db
        .collection(FirebaseService.investmentsCollection)
        .where('distributionBatchId', isEqualTo: batchId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(InvestmentModel.fromFirestore).toList());
  }

  Stream<List<InvestmentModel>> watchPendingClaims() {
    return _db
        .collection(FirebaseService.investmentsCollection)
        .where('distributionStatus', isEqualTo: 'claim_requested')
        .orderBy('distributionRecordedAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(InvestmentModel.fromFirestore).toList());
  }

  Future<String> initiateDistribution({
    required FundingRoundModel round,
    required ProfitDistributionPreview preview,
    required String adminId,
    required String adminName,
  }) async {
    final batchId =
        'dist_${round.id}_${DateTime.now().millisecondsSinceEpoch}';
    final distributionRef =
        _db.collection('profitDistributions').doc(batchId);
    final writes = <_DistributionWrite>[];

    writes.add(
      _DistributionWrite(
        ref: distributionRef,
        set: true,
        data: {
          'roundId': round.id,
          'startupId': round.startupId,
          'startupName': round.startupName,
          'roundTitle': round.title,
          'founderId': round.founderId,
          'totalProfitPoolUsd': preview.totalProfitPoolUsd,
          'totalRaisedUsd': preview.totalRaisedUsd,
          'paidAmountUsd': 0.0,
          'investmentCount': preview.investmentCount,
          'investorCount': preview.investorCount,
          'paidInvestmentCount': 0,
          'status': 'awaiting_claims',
          'createdBy': adminId,
          'createdByName': adminName,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      ),
    );

    for (final allocation in preview.allocations) {
      writes.add(
        _DistributionWrite(
          ref: _db
              .collection(FirebaseService.investmentsCollection)
              .doc(allocation.investmentId),
          data: {
            'distributionBatchId': batchId,
            'distributionStatus': 'profit_available',
            'profitAmountUsd': allocation.profitAmountUsd,
            'ownershipPercent': allocation.ownershipPercent,
            'ownershipBasisPoints': allocation.ownershipBasisPoints,
            'distributionPoolUsd': preview.totalProfitPoolUsd,
            'companyValuationAtDistribution': round.valuation ?? 0.0,
            'distributionInitiatedAt': FieldValue.serverTimestamp(),
            'distributionInitiatedBy': adminId,
            'distributionTxHash': null,
            'distributionRecordedAt': null,
            'distributionPayoutMethod': null,
            'distributionPayoutReference': null,
            'investorPayoutDetails': null,
          },
        ),
      );
    }

    final investorTotals = <String, _InvestorNotification>{};
    final investorNames = <String, String>{};
    for (final allocation in preview.allocations) {
      investorNames[allocation.investorId] = allocation.investorName;
      final current = investorTotals[allocation.investorId];
      if (current == null) {
        investorTotals[allocation.investorId] =
            _InvestorNotification(allocation.profitAmountUsd);
      } else {
        current.amount += allocation.profitAmountUsd;
      }
    }

    for (final entry in investorTotals.entries) {
      final notificationRef = _db.collection('notifications').doc();
      final investorName = investorNames[entry.key] ?? 'Investor';
      writes.add(
        _DistributionWrite(
          ref: notificationRef,
          set: true,
          data: {
            'userId': entry.key,
            'type': 'profit_available',
            'title': 'Profit Available for Distribution',
            'message':
                '${round.startupName} has initiated a profit distribution. '
                    'Your share of the \$${preview.totalProfitPoolUsd.toStringAsFixed(2)} '
                    'pool is \$${entry.value.amount.toStringAsFixed(2)}. '
                    'Submit your payout details to receive your funds.',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
            'metadata': {
              'roundId': round.id,
              'startupId': round.startupId,
              'distributionBatchId': batchId,
              'investorName': investorName,
              'profitAmountUsd': entry.value.amount,
            },
          },
        ),
      );
    }

    writes.add(
      _DistributionWrite(
        ref: _db
            .collection(FirebaseService.fundingRoundsCollection)
            .doc(round.id),
        data: {
          'distributionCount': FieldValue.increment(1),
          'lastDistributionAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      ),
    );

    for (var start = 0; start < writes.length; start += 400) {
      final batch = _db.batch();
      final end = (start + 400).clamp(0, writes.length);
      for (final write in writes.sublist(start, end)) {
        if (write.set) {
          batch.set(write.ref, write.data);
        } else {
          batch.update(write.ref, write.data);
        }
      }
      await batch.commit();
    }

    return batchId;
  }

  Future<void> completePayout({
    required InvestmentModel investment,
    required String payoutMethod,
    required String payoutReference,
  }) async {
    final profitAmountUsd = investment.profitAmountUsd ?? 0;
    final totalPoolUsd =
        investment.distributionPoolUsd ??
        investment.companyValuationAtDistribution ??
        0;
    final distributionId = (investment.distributionBatchId ?? '').isNotEmpty
        ? investment.distributionBatchId!
        : 'dist_${investment.roundId}_${investment.investorId}_'
            '${DateTime.now().millisecondsSinceEpoch}';

    final receipt = await BlockchainService.recordProfitDistribution(
      distributionId: distributionId,
      roundId: investment.roundId,
      startupId: investment.startupId,
      investorId: investment.investorId,
      investmentAmountCents: (investment.amount * 100).round(),
      totalRoundValueCents: (totalPoolUsd * 100).round(),
      ownershipBasisPoints: investment.ownershipBasisPoints ?? 0,
      profitAmountCents: (profitAmountUsd * 100).round(),
      payoutMethod: payoutMethod,
      payoutReference: payoutReference,
    );

    await _db.runTransaction((transaction) async {
      final investmentRef = _db
          .collection(FirebaseService.investmentsCollection)
          .doc(investment.id);
      final roundRef = _db
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(investment.roundId);
      final batchId = investment.distributionBatchId ?? '';
      final distributionRef = batchId.isEmpty
          ? null
          : _db.collection('profitDistributions').doc(batchId);

      final distributionSnapshot = distributionRef == null
          ? null
          : await transaction.get(distributionRef);
      final roundSnapshot = await transaction.get(roundRef);

      transaction.update(investmentRef, {
        'distributionStatus': 'recorded_on_chain',
        'distributionTxHash': receipt.txHash,
        'distributionRecordedAt': FieldValue.serverTimestamp(),
        'distributionPayoutMethod': payoutMethod,
        'distributionPayoutReference': payoutReference,
      });

      if (distributionRef != null &&
          distributionSnapshot != null &&
          distributionSnapshot.exists) {
        final data = distributionSnapshot.data() as Map<String, dynamic>;
        final previousPaid =
            (data['paidAmountUsd'] as num?)?.toDouble() ?? 0;
        final previousCount =
            (data['paidInvestmentCount'] as num?)?.toInt() ?? 0;
        final totalCount = (data['investmentCount'] as num?)?.toInt() ?? 0;
        final nextPaid = previousPaid + profitAmountUsd;
        final nextCount = previousCount + 1;
        final isComplete = totalCount > 0 && nextCount >= totalCount;

        transaction.update(distributionRef, {
          'paidAmountUsd': nextPaid,
          'paidInvestmentCount': nextCount,
          'status': isComplete ? 'completed' : 'partially_paid',
          'updatedAt': FieldValue.serverTimestamp(),
          if (isComplete) 'completedAt': FieldValue.serverTimestamp(),
        });
      }

      if (roundSnapshot.exists) {
        transaction.update(roundRef, {
          'totalDistributedUsd': FieldValue.increment(profitAmountUsd),
          'lastDistributionAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    await _db.collection('notifications').add({
      'userId': investment.investorId,
      'type': 'payment_approved',
      'title': 'Payout Completed',
      'message':
          'Your profit of \$${profitAmountUsd.toStringAsFixed(2)} has been distributed.',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
      'metadata': {
        'investmentId': investment.id,
        'distributionBatchId': investment.distributionBatchId,
        'txHash': receipt.txHash,
      },
    });
  }
}

class _DistributionWrite {
  final DocumentReference ref;
  final Map<String, dynamic> data;
  final bool set;

  const _DistributionWrite({
    required this.ref,
    required this.data,
    this.set = false,
  });
}

class _InvestorNotification {
  double amount;

  _InvestorNotification(this.amount);
}

final adminDistributionRepositoryProvider =
    Provider<AdminDistributionRepository>(
  (ref) => AdminDistributionRepository(),
);

final profitDistributionsProvider =
    StreamProvider<List<ProfitDistributionModel>>((ref) {
  return ref.watch(adminDistributionRepositoryProvider).watchDistributions();
});

final distributionInvestmentsProvider =
    StreamProvider.family<List<InvestmentModel>, String>((ref, batchId) {
  return ref
      .watch(adminDistributionRepositoryProvider)
      .watchDistributionInvestments(batchId);
});

final pendingClaimsProvider =
    StreamProvider<List<InvestmentModel>>((ref) {
  return ref.watch(adminDistributionRepositoryProvider).watchPendingClaims();
});
