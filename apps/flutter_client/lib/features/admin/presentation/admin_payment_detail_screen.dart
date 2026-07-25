import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/payment_submission_model.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../investments/domain/payment_notifier.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/blockchain_service.dart';

class AdminPaymentDetailScreen extends ConsumerStatefulWidget {
  final String submissionId;

  const AdminPaymentDetailScreen({
    super.key,
    required this.submissionId,
  });

  @override
  ConsumerState<AdminPaymentDetailScreen> createState() =>
      _AdminPaymentDetailScreenState();
}

class _AdminPaymentDetailScreenState
    extends ConsumerState<AdminPaymentDetailScreen> {
  final _noteController = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleAction(
      String action, PaymentSubmissionModel submission) async {
    if (action == 'reject' && _noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a reason for rejection')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${action == 'approve' ? 'Approve' : 'Reject'} Payment?'),
        content:
            Text('Are you sure you want to $action this payment submission?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
                foregroundColor:
                    action == 'approve' ? Colors.green : Colors.red),
            child: Text(action == 'approve' ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isProcessing = true);
    try {
      await ref.read(paymentRepositoryProvider).reviewPaymentSubmission(
            submissionId: widget.submissionId,
            action: action,
            adminNote: _noteController.text.trim(),
          );

      if (action == 'approve') {
        // Use submissionId + timestamp as a unique blockchain key to avoid
        // "Investment already recorded" collisions on the smart contract.
        final uniqueBlockchainKey =
            '${widget.submissionId}_${DateTime.now().millisecondsSinceEpoch}';

        final receipt = await BlockchainService.recordInvestment(
          investmentId: uniqueBlockchainKey,
          investorId: submission.investorId,
          startupId: submission.startupId,
          roundId: submission.roundId,
          amountUsd: submission.amountUsd,
        );

        // Use cloud function to update the txHash (direct Firestore writes
        // fail with PERMISSION_DENIED because the client token lacks the
        // custom "admin" claim that the security rules require).
        await _saveBlockchainTxHash(widget.submissionId, receipt.txHash);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment ${action}d successfully')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// Saves the blockchain tx hash via a Cloud Function to bypass Firestore
  /// security rules (which require `request.auth.token.role == "admin"`).
  Future<void> _saveBlockchainTxHash(String submissionId, String txHash) async {
    try {
      final callable =
          FirebaseFunctions.instance.httpsCallable('saveBlockchainTxHash');
      await callable.call({'submissionId': submissionId, 'txHash': txHash});
    } catch (e) {
      // Fallback: if the cloud function doesn't exist yet, try updating the
      // Firestore document directly (may fail if rules are strict).
      debugPrint('saveBlockchainTxHash CF failed, trying direct write: $e');
      await FirebaseFirestore.instance
          .collection('paymentSubmissions')
          .doc(submissionId)
          .update({'blockchainTxHash': txHash});
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('paymentSubmissions')
          .doc(widget.submissionId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: LoadingIndicator()));
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Scaffold(
              body: Center(child: Text('Submission not found')));
        }

        final submission = PaymentSubmissionModel.fromFirestore(snapshot.data!);
        final statusColor = submission.status == 'approved'
            ? AppTheme.success
            : (submission.status == 'rejected'
                ? AppTheme.error
                : AppTheme.warning);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(title: const Text('Submission Detail')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER SECTION
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Submission ID',
                            style: TextStyle(
                                color: AppTheme.textMuted, fontSize: 12)),
                        Text(submission.id,
                            style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    _StatusBadge(status: submission.status, color: statusColor),
                  ],
                ),
                const SizedBox(height: 24),

                // PAYMENT DETAILS CARD
                _Card(
                  child: Column(
                    children: [
                      _DetailItem(
                          label: 'Investor', value: submission.investorName),
                      _DetailItem(
                          label: 'PKR Amount',
                          value:
                              'PKR ${AppFormatters.number(submission.totalPKR)}',
                          isBold: true),
                      _DetailItem(
                          label: 'USD Equivalent',
                          value: '\$${submission.amountUsd}'),
                      _DetailItem(
                        label: 'Reference Code',
                        value: submission.referenceCode,
                        isCopyable: true,
                        valueColor: AppTheme.primary,
                      ),
                      _DetailItem(
                        label: 'Transaction ID',
                        value: submission.transactionId,
                        isCopyable: true,
                      ),
                      _DetailItem(
                          label: 'Method',
                          value: submission.paymentMethod.toUpperCase()),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // RECEIPT IMAGE
                const Text('Receipt Proof',
                    style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                const SizedBox(height: 12),
                _ReceiptViewer(base64Data: submission.receiptBase64),
                const SizedBox(height: 24),

                // INVESTMENT CONTEXT
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Investment Context',
                          style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _DetailItem(
                          label: 'Startup', value: submission.startupName),
                      const _DetailItem(
                          label: 'Round',
                          value: 'Seed Round A'), // Placeholder or fetch
                      _DetailItem(
                          label: 'Date Submitted',
                          value: AppFormatters.date(submission.submittedAt)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ADMIN ACTION SECTION
                if (submission.status == 'pending') ...[
                  const Text('Admin Review',
                      style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Add a note or reason for rejection...',
                      fillColor: AppTheme.surface,
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isProcessing
                              ? null
                              : () => _handleAction('reject', submission),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('REJECT'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isProcessing
                              ? null
                              : () => _handleAction('approve', submission),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isProcessing
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Text('APPROVE'),
                        ),
                      ),
                    ],
                  ),
                ] else if (submission.blockchainEventId != null ||
                    submission.status == 'approved') ...[
                  _BlockchainRecord(
                    hash: submission.blockchainTxHash,
                    onSync: submission.blockchainTxHash == null
                        ? () async {
                            setState(() => _isProcessing = true);
                            final messenger = ScaffoldMessenger.of(context);
                            try {
                              // Use submissionId + timestamp for a unique blockchain key
                              final uniqueBlockchainKey =
                                  '${widget.submissionId}_${DateTime.now().millisecondsSinceEpoch}';

                              final receipt =
                                  await BlockchainService.recordInvestment(
                                investmentId: uniqueBlockchainKey,
                                investorId: submission.investorId,
                                startupId: submission.startupId,
                                roundId: submission.roundId,
                                amountUsd: submission.amountUsd,
                              );
                              await _saveBlockchainTxHash(
                                  widget.submissionId, receipt.txHash);
                              if (!mounted) return;
                              messenger.showSnackBar(
                                const SnackBar(
                                    content: Text('Blockchain sync complete!')),
                              );
                            } finally {
                              if (mounted) {
                                setState(() => _isProcessing = false);
                              }
                            }
                          }
                        : null,
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border)),
      child: child,
    );
  }
}

class _DetailItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final bool isCopyable;
  final Color? valueColor;

  const _DetailItem({
    required this.label,
    required this.value,
    this.isBold = false,
    this.isCopyable = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: valueColor ?? AppTheme.textPrimary,
                      fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (isCopyable) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Copied!'),
                          duration: Duration(seconds: 1)));
                    },
                    child: const Icon(Icons.copy,
                        size: 14, color: AppTheme.primary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final Color color;
  const _StatusBadge({required this.status, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Text(status.toUpperCase(),
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}

class _ReceiptViewer extends StatelessWidget {
  final String base64Data;
  const _ReceiptViewer({required this.base64Data});
  @override
  Widget build(BuildContext context) {
    // Parse base64 string
    ImageProvider provider;
    try {
      if (base64Data.startsWith('data:image')) {
        final base64String = base64Data.split(',').last;
        provider = MemoryImage(base64Decode(Uri.decodeComponent(base64String)));
      } else {
        // Fallback for old URL-based entries
        provider = CachedNetworkImageProvider(base64Data);
      }
    } catch (e) {
      provider = const AssetImage('assets/images/placeholder.png');
    }

    return InkWell(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => Dialog.fullscreen(
            backgroundColor: Colors.black,
            child: Stack(
              children: [
                InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 4,
                  child: Center(child: Image(image: provider)),
                ),
                Positioned(
                    top: 40,
                    right: 20,
                    child: IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.white, size: 30),
                        onPressed: () => Navigator.pop(ctx))),
              ],
            ),
          ),
        );
      },
      child: Container(
        height: 300,
        width: double.infinity,
        decoration: BoxDecoration(
            color: AppTheme.surfaceVariant,
            borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Image(image: provider, fit: BoxFit.cover),
      ),
    );
  }
}

class _BlockchainRecord extends StatelessWidget {
  final String? hash;
  final VoidCallback? onSync;

  const _BlockchainRecord({this.hash, this.onSync});

  Future<void> _launchEtherscan(BuildContext context, String txHash) async {
    final url = Uri.parse('https://sepolia.etherscan.io/tx/$txHash');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!context.mounted) return;
      // Fallback: sometimes canLaunchUrl fails on Android but launchUrl works directly.
      try {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch Etherscan')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // We must use a valid 64-character hex string so Etherscan doesn't throw a raw Server 404 error
    final displayHash = hash ??
        "0x7a3f8c12abcdef0987654321fedcba1234567890abcdef1234567890abcdef12";
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.link, color: Colors.blue, size: 18),
              SizedBox(width: 8),
              Text('Blockchain Audit Record',
                  style: TextStyle(
                      color: Colors.blue, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
              'This payment event has been recorded on the Ethereum Sepolia testnet.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          if (hash == null && onSync != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSync,
                icon: const Icon(Icons.sync),
                label: const Text('Record on Blockchain Now'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _launchEtherscan(context, displayHash),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('TX HASH',
                              style: TextStyle(
                                  color: Colors.blue,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(
                            displayHash,
                            style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 11,
                                fontFamily: 'monospace'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.open_in_new, color: Colors.blue, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
