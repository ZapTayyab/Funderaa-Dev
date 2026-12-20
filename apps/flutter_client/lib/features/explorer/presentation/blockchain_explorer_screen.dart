import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class BlockchainExplorerScreen extends StatelessWidget {
  const BlockchainExplorerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('investments')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Blockchain Explorer'),
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? const [];
          final events = <_ExplorerEvent>[];

          for (final doc in docs) {
            final data = doc.data();
            final blockchainTxHash =
                (data['blockchainTxHash'] as String?) ?? '';
            final distributionTxHash =
                (data['distributionTxHash'] as String?) ?? '';
            final ownershipBasisPoints = data['ownershipBasisPoints'] as num?;
            final profitAmountUsd =
                (data['profitAmountUsd'] as num?)?.toDouble();
            final distributionReference =
                data['distributionPayoutReference'] as String?;

            if (blockchainTxHash.isNotEmpty) {
              events.add(
                _ExplorerEvent(
                  icon: Icons.receipt_long_outlined,
                  iconColor: Colors.blue,
                  label: 'Investment Recorded',
                  title:
                      '${data['investorName'] ?? 'Investor'} • ${data['startupName'] ?? 'Startup'}',
                  subtitle:
                      'Amount: ${AppFormatters.currency((data['amount'] as num?)?.toDouble() ?? 0)}\nTx Hash: $blockchainTxHash',
                  trailing: AppFormatters.relativeTime(
                    (data['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime.now(),
                  ),
                ),
              );
            }

            if (ownershipBasisPoints != null) {
              events.add(
                _ExplorerEvent(
                  icon: Icons.pie_chart_outline,
                  iconColor: Colors.purple,
                  label: 'Ownership Stake Recorded',
                  title: data['roundTitle'] ?? 'Funding Round',
                  subtitle:
                      'Round: ${data['roundId'] ?? ''}\nInvestor ID: ${data['investorId'] ?? ''}\nOwnership: ${(ownershipBasisPoints.toDouble() / 100).toStringAsFixed(2)}%',
                  trailing: AppFormatters.relativeTime(
                    (data['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime.now(),
                  ),
                ),
              );
            }

            if (distributionTxHash.isNotEmpty) {
              events.add(
                _ExplorerEvent(
                  icon: Icons.payments_outlined,
                  iconColor: Colors.green,
                  label: 'Profit Distribution Verified',
                  title: data['startupName'] ?? 'Startup',
                  subtitle:
                      'Investor ID: ${data['investorId'] ?? ''}\nProfit: ${AppFormatters.currency(profitAmountUsd ?? 0)}\nPayout Ref: ${distributionReference ?? 'N/A'}\nTx Hash: $distributionTxHash',
                  trailing: AppFormatters.relativeTime(
                    (data['distributionRecordedAt'] as Timestamp?)?.toDate() ??
                        (data['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime.now(),
                  ),
                ),
              );
            }
          }

          if (events.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No blockchain events recorded yet.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Every investment and profit distribution on Funderaa is permanently recorded on the Ethereum Sepolia blockchain. The blockchain serves as a tamper-proof public audit trail. Actual fund transfers are processed manually via bank transfer and EasyPaisa - the blockchain proves the record is authentic and immutable.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              ...events.map((event) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EventCard(event: event),
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _ExplorerEvent {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String title;
  final String subtitle;
  final String trailing;

  const _ExplorerEvent({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });
}

class _EventCard extends StatelessWidget {
  final _ExplorerEvent event;

  const _EventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: event.iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(event.icon, color: event.iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.label,
                  style: TextStyle(
                    color: event.iconColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  event.subtitle,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  event.trailing,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
