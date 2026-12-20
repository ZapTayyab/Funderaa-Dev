import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/payment_submission_model.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../core/routing/route_names.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminPaymentReviewScreen extends ConsumerStatefulWidget {
  const AdminPaymentReviewScreen({super.key});

  @override
  ConsumerState<AdminPaymentReviewScreen> createState() => _AdminPaymentReviewScreenState();
}

class _AdminPaymentReviewScreenState extends ConsumerState<AdminPaymentReviewScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Payment Verification'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(RouteNames.adminPaymentSettings),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _SubmissionList(status: 'pending'),
          _SubmissionList(status: 'approved'),
          _SubmissionList(status: 'rejected'),
        ],
      ),
    );
  }
}

class _SubmissionList extends ConsumerWidget {
  final String status;
  const _SubmissionList({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StreamBuilder<List<PaymentSubmissionModel>>(
      stream: FirebaseFirestore.instance
          .collection('paymentSubmissions')
          .where('status', isEqualTo: status)
          .orderBy('submittedAt', descending: true)
          .snapshots()
          .map((snap) => snap.docs.map((doc) => PaymentSubmissionModel.fromFirestore(doc)).toList()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }
        final list = snapshot.data ?? [];
        if (list.isEmpty) {
          return EmptyStateView(
            title: 'No ${status.toUpperCase()} submissions',
            icon: Icons.payments_outlined,
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await Future.delayed(const Duration(milliseconds: 500));
          },
          color: AppTheme.primary,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final submission = list[index];
              return _SubmissionCard(submission: submission);
            },
          ),
        );
      },
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  final PaymentSubmissionModel submission;
  const _SubmissionCard({required this.submission});

  @override
  Widget build(BuildContext context) {
    final statusColor = submission.status == 'approved' 
        ? AppTheme.success 
        : (submission.status == 'rejected' ? AppTheme.error : AppTheme.warning);

    return PremiumCard(
      onTap: () => context.push(RouteNames.adminPaymentDetail.replaceAll(':submissionId', submission.id)),
      accentColor: statusColor,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(_getIcon(submission.paymentMethod), color: statusColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(submission.investorName, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(submission.startupName, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                   Text('PKR ${AppFormatters.number(submission.totalPKR)}', style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w800)),
                   Text('\$${submission.amountUsd}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _InfoChip(label: 'REF', value: submission.referenceCode),
              _InfoChip(label: 'METHOD', value: submission.paymentMethod.toUpperCase()),
              Text(
                _timeAgo(submission.submittedAt),
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getIcon(String method) {
    return switch (method) {
      'bank' => Icons.account_balance,
      'easypaisa' => Icons.wallet,
      'jazzcash' => Icons.payments,
      _ => Icons.payment,
    };
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _InfoChip({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppTheme.surfaceVariant, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
          Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
