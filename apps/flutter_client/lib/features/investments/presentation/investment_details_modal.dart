import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/investment_model.dart';
import 'package:google_fonts/google_fonts.dart';

class InvestmentDetailsModal extends StatelessWidget {
  final InvestmentModel investment;

  const InvestmentDetailsModal({super.key, required this.investment});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: const BoxDecoration(
        color: Color(0xFFFAFAFB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF8A929E), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(investment.startupName, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1A1A1A))),
              const Spacer(),
              Text(AppFormatters.currency(investment.amount), style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF3B82F6))),
            ],
          ),
          const SizedBox(height: 8),
          Text(investment.roundTitle, style: const TextStyle(color: Color(0xFF525A66))),
          const SizedBox(height: 32),
          const Text('INVESTMENT PROGRESS', style: TextStyle(color: Color(0xFF6B7280), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 20),
          _buildStepper(),
          const SizedBox(height: 32),
          _buildDetailsCard(),
          const SizedBox(height: 24),
          if (investment.blockchainTxHash != null)
            _buildBlockchainCard(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    final status = investment.paymentStatus ?? 'pending';
    
    final steps = [
      _StepInfo(title: 'Proof Submitted', status: _getStatus(status, 'awaiting_transfer', true)),
      _StepInfo(title: 'Admin Verification', status: _getStatus(status, 'under_review', false)),
      _StepInfo(title: 'Escrow Confirmed', status: _getStatus(status, 'confirmed', false)),
      _StepInfo(title: 'Funds Released', status: investment.escrowStatus == 'released' ? 'completed' : 'pending'),
    ];

    return Column(
      children: List.generate(steps.length, (index) {
        final step = steps[index];
        final isLast = index == steps.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                _buildCircle(step.status),
                if (!isLast) Container(width: 2, height: 30, color: step.status == 'completed' ? const Color(0xFF3B82F6) : const Color(0x14000000)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(step.title, style: TextStyle(color: step.status == 'pending' ? const Color(0xFF6B7280) : (step.status == 'active' ? const Color(0xFF3B82F6) : const Color(0xFF1A1A1A)), fontWeight: step.status == 'active' ? FontWeight.bold : FontWeight.normal)),
                    const SizedBox(height: 4),
                    if (step.status == 'active')
                       Text(_getSubText(index, status), style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11)),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  String _getStatus(String currentStatus, String stepStatus, bool isFirst) {
    // Current statuses: awaiting_transfer, under_review, confirmed, failed
    if (currentStatus == 'failed') return 'failed';
    
    if (currentStatus == 'confirmed' ||
        currentStatus == 'approved' ||
        currentStatus == 'in_escrow' ||
        currentStatus == 'escrow') {
      return 'completed';
    }

    if (currentStatus == stepStatus) return 'active';

    if (stepStatus == 'awaiting_transfer') return 'completed'; // If we are here, proof is submitted or higher

    if (currentStatus == 'under_review' && stepStatus == 'awaiting_transfer') return 'completed';
    
    return 'pending';
  }

  String _getSubText(int index, String status) {
    if (index == 0 && status == 'awaiting_transfer') return 'Please submit your transfer receipt.';
    if (index == 1 && status == 'under_review') return 'Our team is verifying your payment. (24-48h)';
    if (index == 2 && investment.escrowStatus == 'pending') return 'Waiting for funding round to close.';
    return '';
  }

  Widget _buildCircle(String status) {
    if (status == 'completed') return const Icon(Icons.check_circle, color: Color(0xFF3B82F6), size: 20);
    if (status == 'active') return Container(width: 20, height: 20, decoration: BoxDecoration(color: const Color(0xFF3B82F6).withValues(alpha:0.2), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF3B82F6), width: 4)));
    if (status == 'failed') return const Icon(Icons.cancel, color: Color(0xFFB91C1C), size: 20);
    return Container(width: 20, height: 20, decoration: BoxDecoration(color: const Color(0x14000000), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF8A929E), width: 2)));
  }

  Widget _buildDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x14000000))),
      child: Column(
        children: [
          _Row('Reference', investment.id.substring(0, 8).toUpperCase()),
          _Row('Payment Status', (investment.paymentStatus ?? 'pending').toUpperCase()),
          _Row('Escrow Status', (investment.escrowStatus ?? 'pending').toUpperCase()),
          _Row('Date', AppFormatters.date(investment.createdAt)),
        ],
      ),
    );
  }

  Widget _buildBlockchainCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF3B82F6).withValues(alpha:0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha:0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha:0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha:0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.grid_view_rounded, color: Color(0xFF3B82F6), size: 12),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'BLOCKCHAIN AUDIT RECORD',
                    style: TextStyle(
                      color: Color(0xFF3B82F6),
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: investment.blockchainTxHash!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('TX Hash copied to clipboard'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: Color(0xFF1E3A8A),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withValues(alpha:0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, color: Color(0xFF3B82F6), size: 10),
                      SizedBox(width: 4),
                      Text('COPY', style: TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.w900, fontSize: 9)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              investment.blockchainTxHash!,
              style: const TextStyle(
                color: Color(0xFF1A1A1A),
                fontSize: 11,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.lock_outline, color: Color(0xFF8A929E), size: 10),
              SizedBox(width: 4),
              Text(
                'IMMUTABLE TRANSACTION RECORD ON ETHEREUM',
                style: TextStyle(color: Color(0xFF8A929E), fontSize: 8, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepInfo {
  final String title;
  final String status; // completed, active, pending, failed
  _StepInfo({required this.title, required this.status});
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
          Text(value, style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
