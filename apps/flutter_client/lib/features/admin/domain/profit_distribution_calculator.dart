import '../../../shared/models/investment_model.dart';
import '../../investments/domain/ownership_calculator.dart';

class DistributionAllocation {
  final String investmentId;
  final String investorId;
  final String investorName;
  final double investmentAmountUsd;
  final double ownershipPercent;
  final int ownershipBasisPoints;
  final double profitAmountUsd;

  const DistributionAllocation({
    required this.investmentId,
    required this.investorId,
    required this.investorName,
    required this.investmentAmountUsd,
    required this.ownershipPercent,
    required this.ownershipBasisPoints,
    required this.profitAmountUsd,
  });
}

class InvestorDistributionAllocation {
  final String investorId;
  final String investorName;
  final double investedUsd;
  final double ownershipPercent;
  final double profitAmountUsd;
  final int investmentCount;

  const InvestorDistributionAllocation({
    required this.investorId,
    required this.investorName,
    required this.investedUsd,
    required this.ownershipPercent,
    required this.profitAmountUsd,
    required this.investmentCount,
  });
}

class ProfitDistributionPreview {
  final double totalRaisedUsd;
  final double totalProfitPoolUsd;
  final List<DistributionAllocation> allocations;
  final List<InvestorDistributionAllocation> investors;

  const ProfitDistributionPreview({
    required this.totalRaisedUsd,
    required this.totalProfitPoolUsd,
    required this.allocations,
    required this.investors,
  });

  bool get isEmpty => allocations.isEmpty;
  int get investmentCount => allocations.length;
  int get investorCount => investors.length;
}

class ProfitDistributionCalculator {
  const ProfitDistributionCalculator._();

  static bool isApprovedInvestment(InvestmentModel investment) {
    return investment.paymentStatus?.toLowerCase() == 'approved' &&
        investment.status != InvestmentStatus.failed &&
        investment.status != InvestmentStatus.refunded;
  }

  static bool isActiveDistribution(InvestmentModel investment) {
    final status = investment.distributionStatus?.toLowerCase();
    return status == 'profit_available' || status == 'claim_requested';
  }

  static bool isPreviouslyPaid(InvestmentModel investment) {
    final status = investment.distributionStatus?.toLowerCase();
    return status == 'distributed' || status == 'recorded_on_chain';
  }

  static ProfitDistributionPreview calculate({
    required List<InvestmentModel> investments,
    required double totalRaisedUsd,
    required double profitPoolUsd,
    bool includePreviouslyPaid = false,
  }) {
    final approved = investments
        .where(isApprovedInvestment)
        .where((investment) => investment.amount > 0)
        .toList();

    final eligible = approved.where((investment) {
      if (isActiveDistribution(investment)) return false;
      if (!includePreviouslyPaid && isPreviouslyPaid(investment)) {
        return false;
      }
      return true;
    }).toList();

    final approvedTotal = approved.fold<double>(
      0,
      (sum, investment) => sum + investment.amount,
    );
    final denominator = totalRaisedUsd > 0 ? totalRaisedUsd : approvedTotal;

    if (eligible.isEmpty || denominator <= 0 || profitPoolUsd <= 0) {
      return ProfitDistributionPreview(
        totalRaisedUsd: denominator,
        totalProfitPoolUsd: profitPoolUsd,
        allocations: const [],
        investors: const [],
      );
    }

    final cents = eligible
        .map((investment) =>
            ((investment.amount / denominator) * profitPoolUsd * 100).round())
        .toList();
    final targetCents = (profitPoolUsd * 100).round();
    final difference =
        targetCents - cents.fold<int>(0, (sum, value) => sum + value);
    if (difference != 0) {
      var largestIndex = 0;
      for (var i = 1; i < eligible.length; i++) {
        if (eligible[i].amount > eligible[largestIndex].amount) {
          largestIndex = i;
        }
      }
      cents[largestIndex] = (cents[largestIndex] + difference).clamp(0, 1 << 62);
    }

    final allocations = <DistributionAllocation>[];
    final grouped = <String, InvestorDistributionAllocation>{};

    for (var i = 0; i < eligible.length; i++) {
      final investment = eligible[i];
      final ownershipPercent = OwnershipCalculator.percent(
        investmentAmount: investment.amount,
        raisedAmount: denominator,
      );
      final ownershipBasisPoints = OwnershipCalculator.basisPoints(
        investmentAmount: investment.amount,
        raisedAmount: denominator,
      );
      final profitAmountUsd = cents[i] / 100;

      allocations.add(
        DistributionAllocation(
          investmentId: investment.id,
          investorId: investment.investorId,
          investorName: investment.investorName,
          investmentAmountUsd: investment.amount,
          ownershipPercent: ownershipPercent,
          ownershipBasisPoints: ownershipBasisPoints,
          profitAmountUsd: profitAmountUsd,
        ),
      );

      final existing = grouped[investment.investorId];
      if (existing == null) {
        grouped[investment.investorId] = InvestorDistributionAllocation(
          investorId: investment.investorId,
          investorName:
              investment.investorName.isEmpty ? 'Investor' : investment.investorName,
          investedUsd: investment.amount,
          ownershipPercent: ownershipPercent,
          profitAmountUsd: profitAmountUsd,
          investmentCount: 1,
        );
      } else {
        grouped[investment.investorId] = InvestorDistributionAllocation(
          investorId: existing.investorId,
          investorName: existing.investorName,
          investedUsd: existing.investedUsd + investment.amount,
          ownershipPercent: OwnershipCalculator.percent(
            investmentAmount: existing.investedUsd + investment.amount,
            raisedAmount: denominator,
          ),
          profitAmountUsd: existing.profitAmountUsd + profitAmountUsd,
          investmentCount: existing.investmentCount + 1,
        );
      }
    }

    final investors = grouped.values.toList()
      ..sort((a, b) => b.profitAmountUsd.compareTo(a.profitAmountUsd));

    return ProfitDistributionPreview(
      totalRaisedUsd: denominator,
      totalProfitPoolUsd: profitPoolUsd,
      allocations: allocations,
      investors: investors,
    );
  }
}
