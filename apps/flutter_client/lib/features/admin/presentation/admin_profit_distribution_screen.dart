import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../services/firebase_service.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../investments/data/profit_withdrawal_repository.dart';

class AdminProfitDistributionScreen extends ConsumerStatefulWidget {
  const AdminProfitDistributionScreen({super.key});

  @override
  ConsumerState<AdminProfitDistributionScreen> createState() =>
      _AdminProfitDistributionScreenState();
}

class _AdminProfitDistributionScreenState
    extends ConsumerState<AdminProfitDistributionScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in as Admin.')),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Profit Distributions & Withdrawals'),
        backgroundColor: AppTheme.surface,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            color: AppTheme.surface,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: _TabChip(
                    label: 'Distribute Profit',
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TabChip(
                    label: 'Withdrawal Requests',
                    selected: _tabIndex == 1,
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _tabIndex == 0
                ? _DistributeProfitTab(adminId: user.uid)
                : const _WithdrawalRequestsTab(),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppTheme.primary
                : AppTheme.border.withValues(alpha: 0.6),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _DistributeProfitTab extends ConsumerWidget {
  final String adminId;
  const _DistributeProfitTab({required this.adminId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseService.firestore
          .collection(FirebaseService.investmentsCollection)
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text('No approved investments found to distribute profit.'),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>? ?? {};
            final startupName = data['startupName'] as String? ?? 'Startup';
            final startupId = data['startupId'] as String? ?? '';
            final roundId = data['roundId'] as String? ?? '';
            final investorId = data['investorId'] as String? ?? '';
            final investorName = data['investorName'] as String? ?? 'Investor';
            final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;

            return Card(
              elevation: 0,
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: AppTheme.border.withValues(alpha: 0.6)),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                title: Text(
                  '$investorName • $startupName',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Invested: ${AppFormatters.currency(amount)}',
                ),
                trailing: ElevatedButton.icon(
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Distribute'),
                  onPressed: () => _showDistributeDialog(
                    context,
                    ref,
                    startupId: startupId,
                    startupName: startupName,
                    roundId: roundId,
                    investmentId: doc.id,
                    investorId: investorId,
                    investorName: investorName,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDistributeDialog(
    BuildContext context,
    WidgetRef ref, {
    required String startupId,
    required String startupName,
    required String roundId,
    required String investmentId,
    required String investorId,
    required String investorName,
  }) async {
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Distribute Profit — $startupName'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Investor: $investorName'),
              const SizedBox(height: 12),
              TextFormField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Profit Amount (USD)',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final val = double.tryParse(v ?? '');
                  if (val == null || val <= 0) {
                    return 'Enter a valid profit amount';
                  }
                  return null;
                },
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
            child: const Text('Distribute & Notify'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final profitAmount = double.parse(amountController.text.trim());
      await ref
          .read(profitWithdrawalRepositoryProvider)
          .distributeProfitToInvestor(
            startupId: startupId,
            startupName: startupName,
            roundId: roundId,
            investmentId: investmentId,
            investorId: investorId,
            investorName: investorName,
            profitAmountUsd: profitAmount,
            adminId: adminId,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profit of ${AppFormatters.currency(profitAmount)} distributed and $investorName notified!',
            ),
          ),
        );
      }
    }
    amountController.dispose();
  }
}

class _WithdrawalRequestsTab extends ConsumerWidget {
  const _WithdrawalRequestsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawalsAsync = ref.watch(allWithdrawalsAdminProvider);
    return withdrawalsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (requests) {
        if (requests.isEmpty) {
          return const Center(child: Text('No withdrawal requests yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: requests.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final req = requests[index];
            return Card(
              elevation: 0,
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: AppTheme.border.withValues(alpha: 0.6)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${req.investorName} • ${req.startupName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        _StatusBadge(status: req.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Amount: ${AppFormatters.currency(req.amountUsd)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.success,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Bank: ${req.bankName} | Title: ${req.accountTitle} | Acc/IBAN: ${req.accountNumber}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (req.status == 'pending')
                          ElevatedButton.icon(
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text('Send Profit (Mark Processing)'),
                            onPressed: () => ref
                                .read(profitWithdrawalRepositoryProvider)
                                .markWithdrawalProcessing(
                                  requestId: req.id,
                                  investorId: req.investorId,
                                  startupName: req.startupName,
                                  amountUsd: req.amountUsd,
                                ),
                          ),
                        if (req.status == 'processing')
                          ElevatedButton.icon(
                            icon: const Icon(Icons.check_circle_outline,
                                size: 16),
                            label: const Text('Mark Successful'),
                            onPressed: () => ref
                                .read(profitWithdrawalRepositoryProvider)
                                .markWithdrawalSuccessful(req.id),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      'successful' => AppTheme.success,
      'processing' => Colors.orange,
      _ => AppTheme.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
