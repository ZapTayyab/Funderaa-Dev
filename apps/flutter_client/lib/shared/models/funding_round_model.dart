import 'package:cloud_firestore/cloud_firestore.dart';
import '../enums/round_status.dart';

class FundingRoundModel {
  final String id;
  final String startupId;
  final String startupName;
  final String founderId;
  final String title;
  final double targetAmount;
  final double raisedAmount;
  final double minInvestment;
  final RoundStatus status;
  final DateTime deadline;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int investorCount;
  final double? valuation;
  final String? startupLogoUrl;
  final String? settlementStatus; // 'unreleased' | 'releasing' | 'released'
  final double totalProfitEth;
  final List<ProfitDeposit> profitDeposits;
  final double totalDistributedUsd;
  final DateTime? lastDistributionAt;
  final int distributionCount;

  const FundingRoundModel({
    required this.id,
    required this.startupId,
    required this.startupName,
    required this.founderId,
    required this.title,
    required this.targetAmount,
    required this.raisedAmount,
    required this.minInvestment,
    required this.status,
    required this.deadline,
    required this.createdAt,
    required this.updatedAt,
    required this.investorCount,
    this.valuation,
    this.startupLogoUrl,
    this.settlementStatus,
    this.totalProfitEth = 0,
    this.profitDeposits = const [],
    this.totalDistributedUsd = 0,
    this.lastDistributionAt,
    this.distributionCount = 0,
  });

  double get progressPercent =>
      targetAmount > 0 ? (raisedAmount / targetAmount * 100).clamp(0, 100) : 0;

  double get remainingAmount =>
      (targetAmount - raisedAmount).clamp(0, targetAmount);

  bool get isFullyFunded => targetAmount > 0 && raisedAmount >= targetAmount;

  bool get isOpen =>
      status == RoundStatus.open &&
      deadline.isAfter(DateTime.now()) &&
      !isFullyFunded;

  factory FundingRoundModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FundingRoundModel(
      id: doc.id,
      startupId: data['startupId'] as String? ?? '',
      startupName: data['startupName'] as String? ?? '',
      founderId: data['founderId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      targetAmount: (data['targetAmount'] as num?)?.toDouble() ?? 0,
      raisedAmount: (data['raisedAmount'] as num?)?.toDouble() ?? 0,
      minInvestment: (data['minInvestment'] as num?)?.toDouble() ?? 0,
      status: RoundStatus.fromString(data['status'] as String?),
      deadline: (data['deadline'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      investorCount: data['investorCount'] as int? ?? 0,
      valuation: (data['valuation'] as num?)?.toDouble(),
      startupLogoUrl: data['startupLogoUrl'] as String?,
      settlementStatus: data['settlementStatus'] as String?,
      totalProfitEth: (data['totalProfitEth'] as num?)?.toDouble() ?? 0,
      profitDeposits: (data['profitDeposits'] as List?)
              ?.map((e) =>
                  ProfitDeposit.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      totalDistributedUsd:
          (data['totalDistributedUsd'] as num?)?.toDouble() ?? 0,
      lastDistributionAt: (data['lastDistributionAt'] as Timestamp?)?.toDate(),
      distributionCount: data['distributionCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'startupId': startupId,
        'startupName': startupName,
        'founderId': founderId,
        'title': title,
        'targetAmount': targetAmount,
        'raisedAmount': raisedAmount,
        'minInvestment': minInvestment,
        'status': status.name,
        'deadline': Timestamp.fromDate(deadline),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
        'investorCount': investorCount,
        if (valuation != null) 'valuation': valuation,
        if (startupLogoUrl != null) 'startupLogoUrl': startupLogoUrl,
        'totalProfitEth': totalProfitEth,
        'profitDeposits': profitDeposits.map((e) => e.toMap()).toList(),
        'totalDistributedUsd': totalDistributedUsd,
        if (lastDistributionAt != null)
          'lastDistributionAt': Timestamp.fromDate(lastDistributionAt!),
        'distributionCount': distributionCount,
      };
}

class ProfitDeposit {
  final String txHash;
  final double amountEth;
  final String founderId;
  final DateTime createdAt;

  const ProfitDeposit({
    required this.txHash,
    required this.amountEth,
    required this.founderId,
    required this.createdAt,
  });

  factory ProfitDeposit.fromMap(Map<String, dynamic> data) {
    return ProfitDeposit(
      txHash: data['txHash'] as String? ?? '',
      amountEth: (data['amountEth'] as num?)?.toDouble() ?? 0,
      founderId: data['founderId'] as String? ?? '',
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.fromMillisecondsSinceEpoch(
              ((data['createdAt'] ?? 0) as num).toInt(),
            ),
    );
  }

  Map<String, dynamic> toMap() => {
        'txHash': txHash,
        'amountEth': amountEth,
        'founderId': founderId,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
