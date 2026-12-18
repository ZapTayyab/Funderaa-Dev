import 'package:cloud_firestore/cloud_firestore.dart';

class ProfitDistributionModel {
  final String id;
  final String roundId;
  final String startupId;
  final String startupName;
  final String roundTitle;
  final String founderId;
  final double totalProfitPoolUsd;
  final double totalRaisedUsd;
  final double paidAmountUsd;
  final int investmentCount;
  final int investorCount;
  final int paidInvestmentCount;
  final String status;
  final String createdBy;
  final String createdByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  const ProfitDistributionModel({
    required this.id,
    required this.roundId,
    required this.startupId,
    required this.startupName,
    required this.roundTitle,
    required this.founderId,
    required this.totalProfitPoolUsd,
    required this.totalRaisedUsd,
    required this.paidAmountUsd,
    required this.investmentCount,
    required this.investorCount,
    required this.paidInvestmentCount,
    required this.status,
    required this.createdBy,
    required this.createdByName,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  bool get isActive =>
      status == 'awaiting_claims' || status == 'partially_paid';
  bool get isCompleted => status == 'completed';
  double get paidProgress =>
      totalProfitPoolUsd <= 0
          ? 0
          : (paidAmountUsd / totalProfitPoolUsd).clamp(0, 1).toDouble();
  int get outstandingCount =>
      (investmentCount - paidInvestmentCount).clamp(0, investmentCount);

  factory ProfitDistributionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProfitDistributionModel(
      id: doc.id,
      roundId: data['roundId'] as String? ?? '',
      startupId: data['startupId'] as String? ?? '',
      startupName: data['startupName'] as String? ?? '',
      roundTitle: data['roundTitle'] as String? ?? '',
      founderId: data['founderId'] as String? ?? '',
      totalProfitPoolUsd:
          (data['totalProfitPoolUsd'] as num?)?.toDouble() ?? 0,
      totalRaisedUsd: (data['totalRaisedUsd'] as num?)?.toDouble() ?? 0,
      paidAmountUsd: (data['paidAmountUsd'] as num?)?.toDouble() ?? 0,
      investmentCount: (data['investmentCount'] as num?)?.toInt() ?? 0,
      investorCount: (data['investorCount'] as num?)?.toInt() ?? 0,
      paidInvestmentCount: (data['paidInvestmentCount'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? 'awaiting_claims',
      createdBy: data['createdBy'] as String? ?? '',
      createdByName: data['createdByName'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }
}
