import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/firebase_service.dart';
import '../../auth/domain/auth_notifier.dart';
import '../domain/investment_notifier.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/investment_model.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/notification_bell.dart';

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
          _Header(
            userName: user.displayName,
            onProfileTap: () => context.push(RouteNames.profile),
            onNotificationsTap: () => context.push(RouteNames.notifications),
          ),
          Expanded(
            child: investmentsAsync.when(
              loading: () => const Center(child: LoadingIndicator()),
              error: (e, _) => ErrorView(
                message: e.toString(),
                onRetry: () =>
                    ref.invalidate(myInvestmentsProvider(user.uid)),
              ),
              data: (investments) {
                final summary = _EarningsSummary.fromInvestments(investments);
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
                    itemCount: investments.length + 2,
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
                        return const SizedBox(height: 4);
                      }

                      final investment = investments[index - 2];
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

class _Header extends StatelessWidget {
  final String userName;
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationsTap;

  const _Header({
    required this.userName,
    required this.onProfileTap,
    required this.onNotificationsTap,
  });

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }

  String _firstName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final initials =
        userName.trim().isNotEmpty ? userName.trim()[0].toUpperCase() : 'U';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 20,
        20,
        20,
      ),
      decoration: BoxDecoration(
        gradient: AppTheme.entryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Good ${_greeting()}, ${_firstName(userName)}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
                const SizedBox(height: 2),
                const Text(
                  'My Earnings',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onNotificationsTap,
            child: const NotificationBell(),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  final InvestmentModel investment;

  const _EarningsCard({required this.investment});

  @override
  Widget build(BuildContext context) {
    final hasDistribution = (investment.distributionTxHash ?? '').isNotEmpty ||
        investment.distributionStatus == 'distributed' ||
        investment.distributionStatus == 'recorded_on_chain';
    final isProfitAvailable = investment.distributionStatus == 'profit_available';
    final isClaimRequested = investment.distributionStatus == 'claim_requested';

    final ownershipPercent = investment.ownershipPercent ?? 0;
    final profitAmount = investment.profitAmountUsd ?? 0;
    final payoutMethod = investment.distributionPayoutMethod ?? 'manual';
    final payoutReference = investment.distributionPayoutReference ?? 'Pending';
    final distributionDate = investment.distributionRecordedAt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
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
          _InfoRow(
            label: 'Your investment',
            value: AppFormatters.currency(investment.amount),
          ),
          _InfoRow(
            label: 'Your ownership',
            value: '${ownershipPercent.toStringAsFixed(2)}%',
          ),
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
              label: 'Company valuation at distribution',
              value: AppFormatters.currency(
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
                border: Border.all(color: AppTheme.warning.withOpacity(0.5)),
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
                border: Border.all(color: AppTheme.info.withOpacity(0.5)),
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
                  ? AppTheme.success.withOpacity(0.08)
                  : AppTheme.border.withOpacity(0.12),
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
    final controller = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Claim Profit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your bank account details (IBAN, Title, Bank Name) or EasyPaisa/JazzCash details to receive your funds:',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'e.g. PK32 HABB 0000 0000 0000 0000\nBank AL Habib\nJohn Doe',
                ),
              ),
            ],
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
                      final details = controller.text.trim();
                      if (details.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter account details')),
                        );
                        return;
                      }

                      setState(() => isSubmitting = true);
                      try {
                        await _submitClaim(details);
                      } catch (e) {
                        if (ctx.mounted) {
                          setState(() => isSubmitting = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to submit claim: $e')),
                          );
                        }
                        return;
                      }

                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Claim submitted successfully.')),
                        );
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Submit Claim'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitClaim(String details) async {
    await FirebaseService.firestore
        .collection(FirebaseService.investmentsCollection)
        .doc(investment.id)
        .update({
      'distributionStatus': 'claim_requested',
      'investorAccountDetails': details,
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
          colors: [Color(0xFF163B68), Color(0xFF0F2743)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2743).withOpacity(0.18),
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
                  color: Colors.white.withOpacity(0.12),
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
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.72),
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
        color: color.withOpacity(0.12),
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
