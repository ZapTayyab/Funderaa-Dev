import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/firebase_service.dart';
import '../../../services/blockchain_service.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/models/investment_model.dart';

class AdminClaimReviewScreen extends ConsumerStatefulWidget {
  const AdminClaimReviewScreen({super.key});

  @override
  ConsumerState<AdminClaimReviewScreen> createState() =>
      _AdminClaimReviewScreenState();
}

class _AdminClaimReviewScreenState
    extends ConsumerState<AdminClaimReviewScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Claim Reviews'),
        backgroundColor: AppTheme.surface,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseService.firestore
            .collection(FirebaseService.investmentsCollection)
            .where('distributionStatus', isEqualTo: 'claim_requested')
            .orderBy('distributionRecordedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}',
                  style: const TextStyle(color: AppTheme.error)),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 64, color: AppTheme.success),
                  SizedBox(height: 16),
                  Text('No pending claims',
                      style: TextStyle(
                          fontSize: 16, color: AppTheme.textSecondary)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final investment = InvestmentModel.fromFirestore(doc);
              return _ClaimCard(
                investment: investment,
                rawData: data,
                onComplete: () => _completeDistribution(investment, data),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _completeDistribution(
      InvestmentModel investment, Map<String, dynamic> data) async {
    String method = 'bank_transfer';
    final referenceController = TextEditingController();
    String txHash = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Complete Distribution'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Investor: ${investment.investorName}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('Profit: \$${(investment.profitAmountUsd ?? 0).toStringAsFixed(2)}',
                  style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: method,
                items: const [
                  DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Transfer')),
                  DropdownMenuItem(value: 'easypaisa', child: Text('EasyPaisa')),
                  DropdownMenuItem(value: 'jazzcash', child: Text('JazzCash')),
                ],
                onChanged: (v) => setState(() => method = v ?? 'bank_transfer'),
                decoration: const InputDecoration(labelText: 'Payout Method'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: referenceController,
                decoration: const InputDecoration(
                  labelText: 'Transaction Reference',
                  hintText: 'Bank receipt / EasyPaisa ID',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'Record on Blockchain & Complete',
                  onPressed: () async {
                    final refText = referenceController.text.trim();
                    if (refText.isEmpty) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Please enter a transaction reference')),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop(true);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) return;
    final refText = referenceController.text.trim();
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final profitAmountCents = ((investment.profitAmountUsd ?? 0) * 100).round();
      final investmentAmountCents = (investment.amount * 100).round();
      final totalRoundValueCents = ((investment.companyValuationAtDistribution ?? 0) * 100).round();
      final distributionId =
          'dist_${investment.roundId}_${investment.investorId}_${DateTime.now().millisecondsSinceEpoch}';

      final receipt = await BlockchainService.recordProfitDistribution(
        distributionId: distributionId,
        roundId: investment.roundId,
        startupId: investment.startupId,
        investorId: investment.investorId,
        investmentAmountCents: investmentAmountCents,
        totalRoundValueCents: totalRoundValueCents,
        ownershipBasisPoints: investment.ownershipBasisPoints ?? 0,
        profitAmountCents: profitAmountCents,
        payoutMethod: method,
        payoutReference: refText,
      );

      txHash = receipt.txHash;

      final batch = FirebaseFirestore.instance.batch();
      batch.update(
        FirebaseFirestore.instance
            .collection(FirebaseService.investmentsCollection)
            .doc(investment.id),
        {
          'distributionStatus': 'recorded_on_chain',
          'distributionTxHash': receipt.txHash,
          'distributionRecordedAt': FieldValue.serverTimestamp(),
          'distributionPayoutMethod': method,
          'distributionPayoutReference': refText,
        },
      );
      batch.update(
        FirebaseFirestore.instance
            .collection('fundingRounds')
            .doc(investment.roundId),
        {
          'totalDistributedUsd': FieldValue.increment(investment.profitAmountUsd ?? 0),
          'lastDistributionAt': FieldValue.serverTimestamp(),
        },
      );
      await batch.commit();

      await FirebaseFirestore.instance
          .collection('notifications')
          .add({
            'userId': investment.investorId,
            'type': 'payment_approved',
            'title': 'Payout Completed',
            'message':
                'Your profit of \$${(investment.profitAmountUsd ?? 0).toStringAsFixed(2)} has been distributed.',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
            'metadata': {
              'investmentId': investment.id,
              'txHash': receipt.txHash,
            },
          });
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to complete distribution: $e')),
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Distribution completed: ${txHash.substring(0, 10)}...')),
    );
    if (txHash.isNotEmpty) {
      await launchUrl(
        Uri.parse('https://sepolia.etherscan.io/tx/$txHash'),
        mode: LaunchMode.externalApplication,
      );
    }
  }
}

class _ClaimCard extends StatelessWidget {
  final InvestmentModel investment;
  final Map<String, dynamic> rawData;
  final VoidCallback onComplete;

  const _ClaimCard({
    required this.investment,
    required this.rawData,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final payoutDetails =
        rawData['investorPayoutDetails'] as Map<String, dynamic>?;
    final method = payoutDetails?['method'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.warningLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.person, color: AppTheme.warning),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(investment.investorName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    Text(investment.startupName,
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.warningLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text('Claim Requested',
                    style: TextStyle(
                        color: AppTheme.warning,
                        fontSize: 10,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Row('Profit owed',
              '\$${(investment.profitAmountUsd ?? 0).toStringAsFixed(2)}'),
          _Row('Ownership',
              '${(investment.ownershipPercent ?? 0).toStringAsFixed(2)}%'),
          if (method.isNotEmpty) _Row('Payout method', _prettyMethod(method)),
          const Divider(height: 24),
          const Text('Investor Payout Details',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          if (payoutDetails != null) ...[
            ...payoutDetails.entries
                .where((e) => e.key != 'method')
                .map((e) => _Row(
                      e.key[0].toUpperCase() + e.key.substring(1),
                      e.value?.toString() ?? '',
                    )),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onComplete,
              icon: const Icon(Icons.check_circle, size: 18),
              label: const Text('Process & Record on Blockchain'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _prettyMethod(String value) => switch (value) {
        'bank_transfer' => 'Bank Transfer',
        'easypaisa' => 'EasyPaisa',
        'jazzcash' => 'JazzCash',
        _ => value,
      };
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
