import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/firebase_service.dart';

class ProfitDistributionRecord {
  final String id;
  final String startupId;
  final String startupName;
  final String roundId;
  final String investmentId;
  final String investorId;
  final String investorName;
  final double profitAmountUsd;
  final String status;
  final DateTime? createdAt;

  const ProfitDistributionRecord({
    required this.id,
    required this.startupId,
    required this.startupName,
    required this.roundId,
    required this.investmentId,
    required this.investorId,
    required this.investorName,
    required this.profitAmountUsd,
    required this.status,
    this.createdAt,
  });

  factory ProfitDistributionRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ProfitDistributionRecord(
      id: doc.id,
      startupId: data['startupId'] as String? ?? '',
      startupName: data['startupName'] as String? ?? 'Startup',
      roundId: data['roundId'] as String? ?? '',
      investmentId: data['investmentId'] as String? ?? '',
      investorId: data['investorId'] as String? ?? '',
      investorName: data['investorName'] as String? ?? 'Investor',
      profitAmountUsd: (data['profitAmountUsd'] as num?)?.toDouble() ?? 0.0,
      status: data['status'] as String? ?? 'distributed',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class WithdrawalRequestRecord {
  final String id;
  final String distributionId;
  final String investorId;
  final String investorName;
  final String startupName;
  final double amountUsd;
  final String bankName;
  final String accountTitle;
  final String accountNumber;
  final String status; // pending -> processing -> successful
  final DateTime? createdAt;

  const WithdrawalRequestRecord({
    required this.id,
    required this.distributionId,
    required this.investorId,
    required this.investorName,
    required this.startupName,
    required this.amountUsd,
    required this.bankName,
    required this.accountTitle,
    required this.accountNumber,
    required this.status,
    this.createdAt,
  });

  factory WithdrawalRequestRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return WithdrawalRequestRecord(
      id: doc.id,
      distributionId: data['distributionId'] as String? ?? '',
      investorId: data['investorId'] as String? ?? '',
      investorName: data['investorName'] as String? ?? 'Investor',
      startupName: data['startupName'] as String? ?? 'Startup',
      amountUsd: (data['amountUsd'] as num?)?.toDouble() ?? 0.0,
      bankName: data['bankName'] as String? ?? '',
      accountTitle: data['accountTitle'] as String? ?? '',
      accountNumber: data['accountNumber'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class ProfitWithdrawalRepository {
  final FirebaseFirestore _db = FirebaseService.firestore;

  Stream<List<ProfitDistributionRecord>> watchInvestorDistributions(
      String investorId) {
    return _db
        .collection('profitDistributions')
        .where('investorId', isEqualTo: investorId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(ProfitDistributionRecord.fromFirestore)
          .toList(growable: false);
      list.sort((a, b) => (b.createdAt ?? DateTime(2000))
          .compareTo(a.createdAt ?? DateTime(2000)));
      return list;
    });
  }

  Stream<List<WithdrawalRequestRecord>> watchInvestorWithdrawals(
      String investorId) {
    return _db
        .collection('withdrawalRequests')
        .where('investorId', isEqualTo: investorId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(WithdrawalRequestRecord.fromFirestore)
          .toList(growable: false);
      list.sort((a, b) => (b.createdAt ?? DateTime(2000))
          .compareTo(a.createdAt ?? DateTime(2000)));
      return list;
    });
  }

  Stream<List<WithdrawalRequestRecord>> watchAllWithdrawals() {
    return _db
        .collection('withdrawalRequests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map(WithdrawalRequestRecord.fromFirestore)
            .toList(growable: false));
  }

  Future<void> distributeProfitToInvestor({
    required String startupId,
    required String startupName,
    required String roundId,
    required String investmentId,
    required String investorId,
    required String investorName,
    required double profitAmountUsd,
    required String adminId,
  }) async {
    final batch = _db.batch();
    final distRef = _db.collection('profitDistributions').doc();
    batch.set(distRef, {
      'startupId': startupId,
      'startupName': startupName,
      'roundId': roundId,
      'investmentId': investmentId,
      'investorId': investorId,
      'investorName': investorName,
      'profitAmountUsd': profitAmountUsd,
      'status': 'distributed',
      'distributedBy': adminId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    final notifRef = _db.collection('notifications').doc();
    batch.set(notifRef, {
      'userId': investorId,
      'title': 'Profit Distributed',
      'body':
          'Your investment profit from $startupName (\$${profitAmountUsd.toStringAsFixed(2)}) has been distributed! Check your account to view your profit.',
      'type': 'profit_distribution',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> submitWithdrawalRequest({
    required String distributionId,
    required String investorId,
    required String investorName,
    required String startupName,
    required double amountUsd,
    required String bankName,
    required String accountTitle,
    required String accountNumber,
  }) async {
    await _db.collection('withdrawalRequests').add({
      'distributionId': distributionId,
      'investorId': investorId,
      'investorName': investorName,
      'startupName': startupName,
      'amountUsd': amountUsd,
      'bankName': bankName.trim(),
      'accountTitle': accountTitle.trim(),
      'accountNumber': accountNumber.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markWithdrawalProcessing({
    required String requestId,
    required String investorId,
    required String startupName,
    required double amountUsd,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('withdrawalRequests').doc(requestId), {
      'status': 'processing',
      'sentAt': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('notifications').doc(), {
      'userId': investorId,
      'title': 'Profit Withdrawal Processing',
      'body':
          'Admin has sent your \$${amountUsd.toStringAsFixed(2)} profit from $startupName to your bank account. Please confirm once received.',
      'type': 'withdrawal_processing',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> markWithdrawalSuccessful(String requestId) async {
    await _db.collection('withdrawalRequests').doc(requestId).update({
      'status': 'successful',
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}

final profitWithdrawalRepositoryProvider =
    Provider<ProfitWithdrawalRepository>((ref) {
  return ProfitWithdrawalRepository();
});

final investorDistributionsProvider =
    StreamProvider.family<List<ProfitDistributionRecord>, String>(
        (ref, investorId) {
  return ref
      .watch(profitWithdrawalRepositoryProvider)
      .watchInvestorDistributions(investorId);
});

final investorWithdrawalsProvider =
    StreamProvider.family<List<WithdrawalRequestRecord>, String>(
        (ref, investorId) {
  return ref
      .watch(profitWithdrawalRepositoryProvider)
      .watchInvestorWithdrawals(investorId);
});

final allWithdrawalsAdminProvider =
    StreamProvider<List<WithdrawalRequestRecord>>((ref) {
  return ref.watch(profitWithdrawalRepositoryProvider).watchAllWithdrawals();
});
