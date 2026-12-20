import 'package:cloud_firestore/cloud_firestore.dart';

enum InvestmentStatus { pending, confirmed, failed, refunded }

class InvestmentModel {
  final String id;
  final String userId;
  final String investorId;
  final String investorName;
  final String startupId;
  final String startupName;
  final String roundId;
  final String roundTitle;
  final double amount;
  final InvestmentStatus status;
  final DateTime createdAt;
  final String? startupLogoUrl;
  final String? paymentSubmissionId;
  final String?
      paymentStatus; // 'awaiting_transfer' | 'under_review' | 'approved' | 'rejected' | 'released'
  final String? escrowStatus; // 'pending' | 'held' | 'released' | 'refunded'
  final String? paymentRail; // 'safepay' | 'manual' | null
  final String? trackerToken;
  final DateTime? verifiedAt;
  final double? amountPkr;
  final String? blockchainTxHash;
  final double? ownershipPercent;
  final int? ownershipBasisPoints;
  final String?
      distributionStatus; // 'pending' | 'profit_available' | 'claim_requested' | 'distributed' | 'recorded_on_chain'
  final String? distributionTxHash;
  final DateTime? distributionRecordedAt;
  final double? profitAmountUsd;
  final String? distributionPayoutMethod;
  final String? distributionPayoutReference;
  final double? companyValuationAtDistribution;
  final double? distributionPoolUsd;
  final String? distributionBatchId;
  final Map<String, dynamic>? investorPayoutDetails;

  const InvestmentModel({
    required this.id,
    String? userId,
    required this.investorId,
    required this.investorName,
    required this.startupId,
    required this.startupName,
    required this.roundId,
    required this.roundTitle,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.startupLogoUrl,
    this.paymentSubmissionId,
    this.paymentStatus,
    this.escrowStatus,
    this.paymentRail,
    this.trackerToken,
    this.verifiedAt,
    this.amountPkr,
    this.blockchainTxHash,
    this.ownershipPercent,
    this.ownershipBasisPoints,
    this.distributionStatus,
    this.distributionTxHash,
    this.distributionRecordedAt,
    this.profitAmountUsd,
    this.distributionPayoutMethod,
    this.distributionPayoutReference,
    this.companyValuationAtDistribution,
    this.distributionPoolUsd,
    this.distributionBatchId,
    this.investorPayoutDetails,
  }) : userId = userId ?? investorId;

  factory InvestmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final investorId = (data['investorId'] as String?)?.isNotEmpty == true
        ? data['investorId'] as String
        : (data['userId'] as String? ?? '');
    return InvestmentModel(
      id: doc.id,
      userId: data['userId'] as String? ?? investorId,
      investorId: investorId,
      investorName: data['investorName'] as String? ?? '',
      startupId: data['startupId'] as String? ?? '',
      startupName: data['startupName'] as String? ?? '',
      roundId: data['roundId'] as String? ?? '',
      roundTitle: data['roundTitle'] as String? ?? '',
      amount: ((data['amount'] ?? data['amountUsd']) as num?)?.toDouble() ?? 0,
      status: _statusFromString(data['status'] as String?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
          (data['verifiedAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      startupLogoUrl: data['startupLogoUrl'] as String?,
      paymentSubmissionId: data['paymentSubmissionId'] as String?,
      paymentStatus: data['paymentStatus'] as String?,
      escrowStatus: data['escrowStatus'] as String?,
      paymentRail: data['paymentRail'] as String?,
      trackerToken: data['trackerToken'] as String?,
      verifiedAt: (data['verifiedAt'] as Timestamp?)?.toDate(),
      amountPkr: (data['amountPkr'] as num?)?.toDouble(),
      blockchainTxHash: data['blockchainTxHash'] as String?,
      ownershipPercent: (data['ownershipPercent'] as num?)?.toDouble(),
      ownershipBasisPoints: data['ownershipBasisPoints'] as int?,
      distributionStatus: data['distributionStatus'] as String?,
      distributionTxHash: data['distributionTxHash'] as String?,
      distributionRecordedAt:
          (data['distributionRecordedAt'] as Timestamp?)?.toDate(),
      profitAmountUsd: (data['profitAmountUsd'] as num?)?.toDouble(),
      distributionPayoutMethod: data['distributionPayoutMethod'] as String?,
      distributionPayoutReference:
          data['distributionPayoutReference'] as String?,
      companyValuationAtDistribution:
          (data['companyValuationAtDistribution'] as num?)?.toDouble(),
      investorPayoutDetails:
          data['investorPayoutDetails'] as Map<String, dynamic>?,
    );
  }

  static InvestmentStatus _statusFromString(String? value) =>
      switch (value?.toLowerCase()) {
        'confirmed' => InvestmentStatus.confirmed,
        'failed' => InvestmentStatus.failed,
        'refunded' => InvestmentStatus.refunded,
        _ => InvestmentStatus.pending,
      };

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'investorId': investorId,
        'investorName': investorName,
        'startupId': startupId,
        'startupName': startupName,
        'roundId': roundId,
        'roundTitle': roundTitle,
        'amount': amount,
        'status': status.name,
        'createdAt': Timestamp.fromDate(createdAt),
        if (startupLogoUrl != null) 'startupLogoUrl': startupLogoUrl,
        if (paymentRail != null) 'paymentRail': paymentRail,
        if (trackerToken != null) 'trackerToken': trackerToken,
        if (verifiedAt != null) 'verifiedAt': Timestamp.fromDate(verifiedAt!),
        if (amountPkr != null) 'amountPkr': amountPkr,
        if (ownershipPercent != null) 'ownershipPercent': ownershipPercent,
        if (ownershipBasisPoints != null)
          'ownershipBasisPoints': ownershipBasisPoints,
        if (distributionStatus != null)
          'distributionStatus': distributionStatus,
        if (distributionTxHash != null)
          'distributionTxHash': distributionTxHash,
        if (distributionRecordedAt != null)
          'distributionRecordedAt': Timestamp.fromDate(distributionRecordedAt!),
        if (profitAmountUsd != null) 'profitAmountUsd': profitAmountUsd,
        if (distributionPayoutMethod != null)
          'distributionPayoutMethod': distributionPayoutMethod,
        if (distributionPayoutReference != null)
          'distributionPayoutReference': distributionPayoutReference,
        if (companyValuationAtDistribution != null)
          'companyValuationAtDistribution': companyValuationAtDistribution,
        if (investorPayoutDetails != null)
          'investorPayoutDetails': investorPayoutDetails,
      };
}
