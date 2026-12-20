import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/firebase_service.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../funding_rounds/domain/round_notifier.dart';
import '../data/profit_withdrawal_repository.dart';
import '../domain/investment_notifier.dart';
import '../domain/ownership_calculator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/deep_links/payment_deep_link_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/investment_model.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/empty_state_view.dart';

class MyInvestmentsScreen extends ConsumerWidget {
  const MyInvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) return const SizedBox.shrink();

    final investmentsAsync = ref.watch(myInvestmentsProvider(user.uid));

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          const _PaymentReturnBanner(),
          _DistributedProfitsSection(
            userId: user.uid,
            userName: user.displayName,
          ),
          Expanded(
            child: investmentsAsync.when(
              loading: () => const Center(child: LoadingIndicator()),
              error: (e, _) => ErrorView(
                message: e.toString(),
                onRetry: () => ref.invalidate(myInvestmentsProvider(user.uid)),
              ),
              data: (investments) {
                final approvedInvestments = investments
                    .where(_isApprovedInvestment)
                    .toList(growable: false);
                final summary =
                    _EarningsSummary.fromInvestments(approvedInvestments);
                if (MediaQuery.sizeOf(context).width >= 1100) {
                  return _InvestmentsWebView(
                    investments: investments,
                    summary: summary,
                    onRefresh: () async {
                      ref.invalidate(myInvestmentsProvider(user.uid));
                      await Future<void>.delayed(
                          const Duration(milliseconds: 400));
                    },
                  );
                }
                if (investments.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: const [
                      _SummaryPanel(
                        totalInvestedLabel: '0',
                        totalProfitLabel: '0',
                        distributionsLabel: '0',
                        hasData: false,
                      ),
                      SizedBox(height: 16),
                      Padding(
                        padding: EdgeInsets.only(top: 32),
                        child: EmptyStateView(
                          icon: Icons.show_chart_rounded,
                          title: 'No distributions yet',
                          subtitle:
                              'When founders record a payout, the verified distribution details will appear here with the blockchain reference.',
                        ),
                      ),
                    ],
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(myInvestmentsProvider(user.uid));
                    await Future<void>.delayed(
                        const Duration(milliseconds: 400));
                  },
                  color: AppTheme.primary,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: investments.length + 3,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _SummaryPanel(
                          totalInvestedLabel:
                              AppFormatters.currency(summary.totalInvested),
                          totalProfitLabel:
                              AppFormatters.currency(summary.totalProfit),
                          distributionsLabel:
                              summary.distributedCount.toString(),
                          hasData: true,
                        );
                      }
                      if (index == 1) {
                        return const _PaymentApprovedBanner();
                      }
                      if (index == 2) {
                        return const SizedBox(height: 4);
                      }

                      final investment = investments[index - 3];
                      return _EarningsCard(investment: investment);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InvestmentsWebView extends StatelessWidget {
  final List<InvestmentModel> investments;
  final _EarningsSummary summary;
  final Future<void> Function() onRefresh;

  const _InvestmentsWebView({
    required this.investments,
    required this.summary,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(42, 34, 42, 48),
        children: [
          _SummaryPanel(
            totalInvestedLabel: AppFormatters.currency(summary.totalInvested),
            totalProfitLabel: AppFormatters.currency(summary.totalProfit),
            distributionsLabel: summary.distributedCount.toString(),
            hasData: investments.isNotEmpty,
          ),
          if (investments.any(_isApprovedInvestment)) ...[
            const SizedBox(height: 14),
            const _PaymentApprovedBanner(),
          ],
          const SizedBox(height: 28),
          const Text('Investment activity',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          if (investments.isEmpty)
            const EmptyStateView(
              icon: Icons.show_chart_rounded,
              title: 'No distributions yet',
              subtitle: 'Your verified investment activity will appear here.',
            )
          else
            Wrap(
              spacing: 18,
              runSpacing: 18,
              children: investments
                  .map((investment) => SizedBox(
                        width: 420,
                        child: _EarningsCard(investment: investment),
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }
}

bool _isApprovedInvestment(InvestmentModel investment) {
  return investment.paymentStatus?.toLowerCase() == 'approved' &&
      investment.status != InvestmentStatus.failed &&
      investment.status != InvestmentStatus.refunded;
}

class _PaymentReturnBanner extends ConsumerWidget {
  const _PaymentReturnBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(pendingPaymentReturnProvider);
    if (event == null) return const SizedBox.shrink();
    final isSuccess = event.isSuccess;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isSuccess
            ? const Color(0xFFF0FDF4)
            : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSuccess
              ? const Color(0xFF86EFAC)
              : const Color(0xFFFCD34D),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSuccess
                ? Icons.hourglass_top_rounded
                : Icons.info_outline_rounded,
            color: isSuccess
                ? const Color(0xFF166534)
                : const Color(0xFF92400E),
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isSuccess
                  ? 'Payment submitted. Escrow is confirmed only after Safepay’s verified webhook — status will update shortly.'
                  : 'Checkout cancelled. No payment was taken and your investment was not submitted.',
              style: TextStyle(
                color: isSuccess
                    ? const Color(0xFF166534)
                    : const Color(0xFF92400E),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.close_rounded,
              size: 17,
              color: isSuccess
                  ? const Color(0xFF166534)
                  : const Color(0xFF92400E),
            ),
            onPressed: () {
              ref.read(pendingPaymentReturnProvider.notifier).state = null;
            },
          ),
        ],
      ),
    );
  }
}

class _PaymentReviewNotice extends StatelessWidget {
  final InvestmentModel? investment;

  const _PaymentReviewNotice({this.investment});

  @override
  Widget build(BuildContext context) {
    final paymentStatus = investment?.paymentStatus?.toLowerCase();
    final escrowStatus = investment?.escrowStatus?.toLowerCase();
    final rail = investment?.paymentRail?.toLowerCase();
    final inEscrow = paymentStatus == 'in_escrow' ||
        paymentStatus == 'escrow' ||
        escrowStatus == 'held';
    final awaitingWebhook = !inEscrow &&
        (paymentStatus == 'awaiting_transfer' ||
            paymentStatus == 'pending' ||
            paymentStatus == 'pending_confirmation') &&
        (rail == 'safepay' || rail == 'manual');
    final message = inEscrow
        ? 'Payment received. Funds are held in escrow pending verification and admin approval.'
        : awaitingWebhook && rail == 'safepay'
            ? 'Checkout started. We are waiting for Safepay’s verified webhook before updating escrow status.'
            : 'Payment submitted. Your investment amount and analytics will appear after admin approval.';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: inEscrow ? const Color(0xFFF0FDF4) : const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: inEscrow
              ? const Color(0xFF86EFAC)
              : const Color(0xFFF5D58A),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            inEscrow
                ? Icons.verified_user_outlined
                : Icons.hourglass_top_rounded,
            color: inEscrow
                ? const Color(0xFF166534)
                : const Color(0xFFB7791F),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: inEscrow
                    ? const Color(0xFF166534)
                    : const Color(0xFF8A6116),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentApprovedBanner extends StatelessWidget {
  const _PaymentApprovedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F8F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA7E4C2)),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_rounded, color: Color(0xFF16804A), size: 20),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Payment approved. Your verified investment is now included in portfolio analytics.',
              style: TextStyle(
                color: Color(0xFF17643E),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EarningsCard extends ConsumerWidget {
  final InvestmentModel investment;

  const _EarningsCard({required this.investment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasDistribution = (investment.distributionTxHash ?? '').isNotEmpty ||
        investment.distributionStatus == 'distributed' ||
        investment.distributionStatus == 'recorded_on_chain';
    final isProfitAvailable =
        investment.distributionStatus == 'profit_available';
    final isClaimRequested = investment.distributionStatus == 'claim_requested';

    final currentRound =
        ref.watch(roundDetailProvider(investment.roundId)).asData?.value;
    final ownershipPercent =
        currentRound != null && currentRound.raisedAmount > 0
            ? OwnershipCalculator.percent(
                investmentAmount: investment.amount,
                raisedAmount: currentRound.raisedAmount,
              )
            : (investment.ownershipPercent ?? 0);
    final profitAmount = investment.profitAmountUsd ?? 0;
    final payoutMethod = investment.distributionPayoutMethod ?? 'manual';
    final payoutReference = investment.distributionPayoutReference ?? 'Pending';
    final distributionDate = investment.distributionRecordedAt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      investment.startupName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      investment.roundTitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(
                hasDistribution: hasDistribution,
                status: investment.distributionStatus,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isApprovedInvestment(investment)) ...[
            _InfoRow(
              label: 'Your investment',
              value: AppFormatters.currency(investment.amount),
            ),
            _InfoRow(
              label: 'Your ownership',
              value: '${ownershipPercent.toStringAsFixed(2)}%',
            ),
          ] else ...[
            _PaymentReviewNotice(investment: investment),
          ],
          const SizedBox(height: 12),
          if (!hasDistribution) ...[
            const Text(
              'Profit will be distributed manually by the platform team when the company reports growth.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                height: 1.5,
              ),
            ),
          ] else ...[
            _InfoRow(
              label: 'Profit received',
              value: AppFormatters.currency(profitAmount),
            ),
            _InfoRow(
              label: 'Payment method',
              value: 'via ${_prettyMethod(payoutMethod)}',
            ),
            _InfoRow(
              label: 'Transaction reference',
              value: payoutReference,
            ),
            if (distributionDate != null)
              _InfoRow(
                label: 'Distribution date',
                value: AppFormatters.date(distributionDate),
              ),
            _InfoRow(
              label: 'Distribution pool',
              value: investment.distributionPoolUsd != null
                  ? AppFormatters.currency(investment.distributionPoolUsd!)
                  : AppFormatters.currency(
                      investment.companyValuationAtDistribution ?? 0,
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final txHash = investment.distributionTxHash;
                      if (txHash == null || txHash.isEmpty) return;
                      final url =
                          Uri.parse('https://sepolia.etherscan.io/tx/$txHash');
                      await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Verify on Etherscan'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          if (isProfitAvailable)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.warningLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.warning.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Profit is available for distribution!',
                    style: TextStyle(
                      color: AppTheme.warning,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Please confirm and submit your account details to receive your payout.',
                    style: TextStyle(
                      color: AppTheme.warning,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _showClaimDialog(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.warning,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Claim Profit'),
                    ),
                  ),
                ],
              ),
            )
          else if (isClaimRequested)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.infoLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.info.withValues(alpha: 0.5)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_empty, color: AppTheme.info),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Claim requested. The admin team is processing your payout.',
                      style: TextStyle(
                        color: AppTheme.info,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: hasDistribution
                  ? AppTheme.success.withValues(alpha: 0.08)
                  : AppTheme.border.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              hasDistribution
                  ? 'Profit Distributed'
                  : (isClaimRequested
                      ? 'Claim Requested'
                      : (isProfitAvailable
                          ? 'Action Required'
                          : 'Awaiting Distribution')),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: hasDistribution ? AppTheme.success : AppTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showClaimDialog(BuildContext context) {
    String method = 'bank_transfer';
    final bankNameController = TextEditingController();
    final accountTitleController = TextEditingController();
    final ibanController = TextEditingController();
    final mobileController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Claim Profit'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select your payout method and enter your details to receive funds:',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  items: const [
                    DropdownMenuItem(
                        value: 'bank_transfer',
                        child: Row(
                          children: [
                            Icon(Icons.account_balance, size: 18),
                            SizedBox(width: 8),
                            Text('Bank Transfer')
                          ],
                        )),
                    DropdownMenuItem(
                        value: 'easypaisa',
                        child: Row(
                          children: [
                            Icon(Icons.phone_android, size: 18),
                            SizedBox(width: 8),
                            Text('EasyPaisa')
                          ],
                        )),
                    DropdownMenuItem(
                        value: 'jazzcash',
                        child: Row(
                          children: [
                            Icon(Icons.phone_iphone, size: 18),
                            SizedBox(width: 8),
                            Text('JazzCash')
                          ],
                        )),
                  ],
                  onChanged: (v) =>
                      setState(() => method = v ?? 'bank_transfer'),
                  decoration: const InputDecoration(labelText: 'Payout Method'),
                ),
                const SizedBox(height: 12),
                if (method == 'bank_transfer') ...[
                  TextField(
                    controller: bankNameController,
                    decoration: const InputDecoration(
                      labelText: 'Bank Name',
                      hintText: 'e.g. HBL, UBL, Alfalah',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: accountTitleController,
                    decoration: const InputDecoration(
                      labelText: 'Account Title',
                      hintText: 'Full name as on bank account',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ibanController,
                    decoration: const InputDecoration(
                      labelText: 'IBAN / Account Number',
                      hintText: 'PK32 HABB 0000 0000 0000 0000',
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: accountTitleController,
                    decoration: const InputDecoration(
                      labelText: 'Account Title',
                      hintText: 'Full name as registered',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: mobileController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number',
                      hintText: '03XXXXXXXXX',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final details = _buildPayoutDetails(
                        method: method,
                        bankName: bankNameController.text.trim(),
                        accountTitle: accountTitleController.text.trim(),
                        iban: ibanController.text.trim(),
                        mobile: mobileController.text.trim(),
                      );

                      if (details == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Please fill in all required fields')),
                        );
                        return;
                      }

                      setState(() => isSubmitting = true);
                      try {
                        await _submitClaim(method, details);
                      } catch (e) {
                        if (ctx.mounted) {
                          setState(() => isSubmitting = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Failed to submit claim: $e')),
                          );
                        }
                        return;
                      }

                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Claim submitted successfully.')),
                        );
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Submit Claim'),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic>? _buildPayoutDetails({
    required String method,
    required String bankName,
    required String accountTitle,
    required String iban,
    required String mobile,
  }) {
    if (method == 'bank_transfer') {
      if (bankName.isEmpty || accountTitle.isEmpty || iban.isEmpty) return null;
      return {
        'method': method,
        'bankName': bankName,
        'accountTitle': accountTitle,
        'iban': iban,
      };
    } else {
      if (accountTitle.isEmpty || mobile.isEmpty) return null;
      return {
        'method': method,
        'accountTitle': accountTitle,
        'mobile': mobile,
      };
    }
  }

  Future<void> _submitClaim(String method, Map<String, dynamic> details) async {
    await FirebaseService.firestore
        .collection(FirebaseService.investmentsCollection)
        .doc(investment.id)
        .update({
      'distributionStatus': 'claim_requested',
      'distributionPayoutMethod': method,
      'investorPayoutDetails': details,
    });
  }

  static String _prettyMethod(String value) {
    return switch (value) {
      'bank_transfer' => 'Bank Transfer',
      'easypaisa' => 'EasyPaisa',
      'jazzcash' => 'JazzCash',
      _ => value,
    };
  }
}

class _SummaryPanel extends StatelessWidget {
  final String totalInvestedLabel;
  final String totalProfitLabel;
  final String distributionsLabel;
  final bool hasData;

  const _SummaryPanel({
    required this.totalInvestedLabel,
    required this.totalProfitLabel,
    required this.distributionsLabel,
    required this.hasData,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A1A), Color(0xFF0A0A0A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1A1A).withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_graph_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Performance snapshot',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Total invested',
                  value: totalInvestedLabel,
                  subdued: !hasData,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Profit received',
                  value: totalProfitLabel,
                  subdued: !hasData,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Paid out',
                  value: distributionsLabel,
                  subdued: !hasData,
                  isCompact: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final bool subdued;
  final bool isCompact;

  const _MetricTile({
    required this.label,
    required this.value,
    this.subdued = false,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: subdued ? Colors.white70 : Colors.white,
                fontSize: isCompact ? 16 : 18,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EarningsSummary {
  final double totalInvested;
  final double totalProfit;
  final int distributedCount;

  const _EarningsSummary({
    required this.totalInvested,
    required this.totalProfit,
    required this.distributedCount,
  });

  factory _EarningsSummary.fromInvestments(List<InvestmentModel> investments) {
    final totalInvested = investments.fold<double>(
      0,
      (sum, investment) => sum + investment.amount,
    );
    final totalProfit = investments.fold<double>(
      0,
      (sum, investment) => sum + (investment.profitAmountUsd ?? 0),
    );
    final distributedCount = investments.where((investment) {
      final status = investment.distributionStatus?.toLowerCase();
      return status == 'distributed' || status == 'recorded_on_chain';
    }).length;

    return _EarningsSummary(
      totalInvested: totalInvested,
      totalProfit: totalProfit,
      distributedCount: distributedCount,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool hasDistribution;
  final String? status;

  const _StatusBadge({required this.hasDistribution, this.status});

  @override
  Widget build(BuildContext context) {
    final color = hasDistribution ? AppTheme.success : AppTheme.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        hasDistribution
            ? 'Profit Distributed'
            : (status == 'claim_requested'
                ? 'Claim Requested'
                : (status == 'profit_available'
                    ? 'Action Required'
                    : 'Awaiting Distribution')),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributedProfitsSection extends ConsumerWidget {
  final String userId;
  final String userName;

  const _DistributedProfitsSection({
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final distributionsAsync = ref.watch(investorDistributionsProvider(userId));
    final withdrawalsAsync = ref.watch(investorWithdrawalsProvider(userId));

    return distributionsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (distributions) {
        if (distributions.isEmpty) return const SizedBox.shrink();
        final withdrawals = withdrawalsAsync.valueOrNull ?? [];
        final withdrawalByDistId = <String, WithdrawalRequestRecord>{
          for (final w in withdrawals) w.distributionId: w,
        };

        return Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.account_balance_wallet_outlined,
                      size: 18, color: AppTheme.success),
                  SizedBox(width: 8),
                  Text(
                    'Distributed Profits & Withdrawals',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...distributions.map((dist) {
                final req = withdrawalByDistId[dist.id];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dist.startupName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Profit: ${AppFormatters.currency(dist.profitAmountUsd)}',
                              style: const TextStyle(
                                color: AppTheme.success,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (req == null)
                        ElevatedButton(
                          onPressed: () => _showWithdrawalDialog(
                            context,
                            ref,
                            dist: dist,
                          ),
                          child: const Text('Request Withdrawal'),
                        )
                      else if (req.status == 'pending')
                        const Chip(
                          label: Text('Pending Admin',
                              style: TextStyle(fontSize: 12)),
                        )
                      else if (req.status == 'processing')
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Chip(
                              label: Text('Processing',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () => ref
                                  .read(profitWithdrawalRepositoryProvider)
                                  .markWithdrawalSuccessful(req.id),
                              child: const Text('Confirm Received'),
                            ),
                          ],
                        )
                      else
                        const Chip(
                          label: Text('Successful',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.success)),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showWithdrawalDialog(
    BuildContext context,
    WidgetRef ref, {
    required ProfitDistributionRecord dist,
  }) async {
    final bankController = TextEditingController();
    final titleController = TextEditingController();
    final accountController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Withdraw ${AppFormatters.currency(dist.profitAmountUsd)}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: bankController,
                decoration: const InputDecoration(
                  labelText: 'Bank Name',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Account Title',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: accountController,
                decoration: const InputDecoration(
                  labelText: 'Account Number / IBAN',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Submit Request'),
          ),
        ],
      ),
    );

    if (submitted == true) {
      await ref.read(profitWithdrawalRepositoryProvider).submitWithdrawalRequest(
            distributionId: dist.id,
            investorId: userId,
            investorName: userName,
            startupName: dist.startupName,
            amountUsd: dist.profitAmountUsd,
            bankName: bankController.text,
            accountTitle: titleController.text,
            accountNumber: accountController.text,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Withdrawal request sent to Admin!'),
          ),
        );
      }
    }

    bankController.dispose();
    titleController.dispose();
    accountController.dispose();
  }
}
