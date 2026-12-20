import 'package:flutter/foundation.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/payment_submission_model.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../domain/payment_notifier.dart';

import '../../../core/routing/route_names.dart';

Future<void> showSubmissionReceivedDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Expanded(
            child: Text(
              'Submission Received',
              style: TextStyle(color: Color(0xFF1A1A1A)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                color: Color(0xFF525A66), size: 20),
            tooltip: 'Close',
            onPressed: () =>
                Navigator.of(dialogContext, rootNavigator: true).pop(),
          ),
        ],
      ),
      content: const Text(
        'Your payment proof has been submitted for verification. Admin will review it within 24-48 hours.',
        style: TextStyle(color: Color(0xFF525A66)),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(dialogContext, rootNavigator: true).pop(),
          child: const Text('Close'),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext, rootNavigator: true).pop();
            if (!context.mounted) return;
            context.go(RouteNames.myInvestments);
          },
          child: const Text('View My Investments'),
        ),
      ],
    ),
  );
}

class ManualPaymentInstructionsScreen extends ConsumerStatefulWidget {
  final String investmentId;
  final double amountUsd;
  final String roundId;

  const ManualPaymentInstructionsScreen({
    super.key,
    required this.investmentId,
    required this.amountUsd,
    required this.roundId,
  });

  @override
  ConsumerState<ManualPaymentInstructionsScreen> createState() =>
      _ManualPaymentInstructionsScreenState();
}

class _ManualPaymentInstructionsScreenState
    extends ConsumerState<ManualPaymentInstructionsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _transactionController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedMethod = 'bank'; // 'bank', 'easypaisa', 'jazzcash'
  XFile? _receiptImage;
  bool _isUploading = false;
  PaymentCredentialsModel? _credentials;
  bool _isLoadingCredentials = true;

  @override
  void initState() {
    super.initState();
    _loadCredentials();
  }

  Future<void> _loadCredentials() async {
    final creds =
        await ref.read(paymentNotifierProvider.notifier).getCredentials();
    if (mounted) {
      String initialMethod = 'bank';
      if (creds != null) {
        if (creds.bank.isEnabled) {
          initialMethod = 'bank';
        } else if (creds.ubl.isEnabled) {
          initialMethod = 'ubl';
        } else if (creds.easypaisa.isEnabled) {
          initialMethod = 'easypaisa';
        } else if (creds.jazzcash.isEnabled) {
          initialMethod = 'jazzcash';
        }
      }
      setState(() {
        _credentials = creds;
        _isLoadingCredentials = false;
        _selectedMethod = initialMethod;
      });
    }
  }

  @override
  void dispose() {
    _transactionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    // Use aggressive compression to stay under Firestore 1MB document limit.
    // Base64 encoding increases size by ~33%, so we aim for < 700KB.
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (image != null) {
      setState(() => _receiptImage = image);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_receiptImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please upload a payment receipt screenshot')),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      // Convert image to Base64 string (Permanent solution for Storage 403 errors)
      final bytes = await _receiptImage!.readAsBytes();
      final base64Image =
          'data:image/${_receiptImage!.path.split('.').last};base64,${base64Encode(bytes)}';

      // Submit via function
      final submissionId =
          await ref.read(paymentNotifierProvider.notifier).submitPaymentProof(
                investmentId: widget.investmentId,
                transactionId: _transactionController.text.trim(),
                paymentMethod: _selectedMethod,
                receiptBase64: base64Image,
                additionalNotes: _notesController.text.trim(),
              );

      if (submissionId != null && mounted) {
        await showSubmissionReceivedDialog(context);
      } else if (mounted) {
        final errorMsg = ref.read(paymentNotifierProvider).error ??
            'Unknown error occurred.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Submission failed: $errorMsg'),
              backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Submission failed: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('$label copied to clipboard'),
          duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(paymentNotifierProvider);
    if (_isLoadingCredentials) {
      return const Scaffold(
        backgroundColor: Color(0xFFFAFAFB),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_credentials == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFFAFAFB),
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const Center(
            child: Text('Failed to load payment credentials',
                style: TextStyle(color: Color(0xFF1A1A1A)))),
      );
    }

    final exchangeRate = _credentials!.exchangeRate;
    final feePercent = _credentials!.processingFeePercent;
    final amountPKR = widget.amountUsd * exchangeRate;
    final feePKR = amountPKR * (feePercent / 100);
    final totalPKR = amountPKR + feePKR;
    final refCode = "FDR-${widget.investmentId.substring(0, 8).toUpperCase()}";

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Payment Instructions',
            style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // STEP 1: SELECT METHOD
            const _SectionHeader(number: '1', title: 'Choose Payment Method'),
            const SizedBox(height: 12),
            _buildPaymentMethods(),
            const SizedBox(height: 24),

            // STEP 2: TRANSFER DETAILS
            const _SectionHeader(number: '2', title: 'Transfer Amount'),
            const SizedBox(height: 12),
            _buildAmountCard(amountPKR, feePKR, totalPKR, refCode),
            const SizedBox(height: 24),

            // STEP 3: SUBMIT PROOF
            const _SectionHeader(number: '3', title: 'Submit Payment Proof'),
            const SizedBox(height: 12),
            _buildSubmissionForm(),
            const SizedBox(height: 32),

            // STEP 4: NEXT STEPS
            _buildNextSteps(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethods() {
    return Column(
      children: [
        if (_credentials!.bank.isEnabled)
          _MethodCard(
            title: 'HBL Bank Transfer',
            subtitle: _credentials!.bank.bankName,
            icon: Icons.account_balance,
            isSelected: _selectedMethod == 'bank',
            onTap: () => setState(() => _selectedMethod = 'bank'),
            details: [
              _DetailRow(
                  label: 'Account Title',
                  value: _credentials!.bank.accountTitle,
                  onCopy: () =>
                      _copy(_credentials!.bank.accountTitle, 'Title')),
              _DetailRow(
                  label: 'Account No',
                  value: _credentials!.bank.accountNumber,
                  onCopy: () => _copy(
                      _credentials!.bank.accountNumber, 'Account Number')),
              _DetailRow(
                  label: 'IBAN',
                  value: _credentials!.bank.iban,
                  onCopy: () => _copy(_credentials!.bank.iban, 'IBAN')),
            ],
          ),
        if (_credentials!.ubl.isEnabled) ...[
          if (_credentials!.bank.isEnabled) const SizedBox(height: 12),
          _MethodCard(
            title: 'UBL Bank Transfer',
            subtitle: _credentials!.ubl.bankName,
            icon: Icons.account_balance,
            isSelected: _selectedMethod == 'ubl',
            onTap: () => setState(() => _selectedMethod = 'ubl'),
            details: [
              _DetailRow(
                  label: 'Account Title',
                  value: _credentials!.ubl.accountTitle,
                  onCopy: () => _copy(_credentials!.ubl.accountTitle, 'Title')),
              _DetailRow(
                  label: 'Account No',
                  value: _credentials!.ubl.accountNumber,
                  onCopy: () =>
                      _copy(_credentials!.ubl.accountNumber, 'Account Number')),
              _DetailRow(
                  label: 'IBAN',
                  value: _credentials!.ubl.iban,
                  onCopy: () => _copy(_credentials!.ubl.iban, 'IBAN')),
            ],
          ),
        ],
        if ((_credentials!.bank.isEnabled || _credentials!.ubl.isEnabled) &&
            (_credentials!.easypaisa.isEnabled ||
                _credentials!.jazzcash.isEnabled))
          const SizedBox(height: 12),
        if (_credentials!.easypaisa.isEnabled)
          _MethodCard(
            title: 'EasyPaisa',
            subtitle: 'Mobile Wallet',
            icon: Icons.wallet,
            isSelected: _selectedMethod == 'easypaisa',
            onTap: () => setState(() => _selectedMethod = 'easypaisa'),
            details: [
              _DetailRow(
                  label: 'Account Title',
                  value: _credentials!.easypaisa.accountTitle,
                  onCopy: () =>
                      _copy(_credentials!.easypaisa.accountTitle, 'Title')),
              _DetailRow(
                  label: 'Mobile No',
                  value: _credentials!.easypaisa.mobileNumber,
                  onCopy: () => _copy(
                      _credentials!.easypaisa.mobileNumber, 'Mobile Number')),
            ],
          ),
        if (_credentials!.easypaisa.isEnabled &&
            _credentials!.jazzcash.isEnabled)
          const SizedBox(height: 12),
        if (_credentials!.jazzcash.isEnabled)
          _MethodCard(
            title: 'JazzCash',
            subtitle: 'Mobile Wallet',
            icon: Icons.payments,
            isSelected: _selectedMethod == 'jazzcash',
            onTap: () => setState(() => _selectedMethod = 'jazzcash'),
            details: [
              _DetailRow(
                  label: 'Account Title',
                  value: _credentials!.jazzcash.accountTitle,
                  onCopy: () =>
                      _copy(_credentials!.jazzcash.accountTitle, 'Title')),
              _DetailRow(
                  label: 'Mobile No',
                  value: _credentials!.jazzcash.mobileNumber,
                  onCopy: () => _copy(
                      _credentials!.jazzcash.mobileNumber, 'Mobile Number')),
            ],
          ),
      ],
    );
  }

  Widget _buildAmountCard(
      double pkr, double fee, double total, String refCode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Text('EXACT AMOUNT TO SEND',
              style: TextStyle(
                  color: Color(0xFF525A66),
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('PKR ${AppFormatters.number(total)}',
              style: GoogleFonts.outfit(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1A1A1A))),
          Text('(Equivalent to \$${widget.amountUsd} + 2% fee)',
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
          const SizedBox(height: 20),
          const Divider(color: Color(0x1A000000)),
          const SizedBox(height: 16),
          _AmountRow(
              label: 'Investment', value: 'PKR ${AppFormatters.number(pkr)}'),
          _AmountRow(
              label: 'Processing Fee (2%)',
              value: 'PKR ${AppFormatters.number(fee)}'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('REFERENCE CODE (MANDATORY)',
                          style: TextStyle(
                              color: Color(0xFF3B82F6),
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(refCode,
                          style: GoogleFonts.jetBrainsMono(
                              color: const Color(0xFF1A1A1A),
                              fontWeight: FontWeight.bold,
                              fontSize: 18)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, color: Color(0xFF3B82F6), size: 20),
                  onPressed: () => _copy(refCode, 'Reference Code'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309), size: 14),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Include this reference in your transfer description or your payment cannot be verified.',
                  style: TextStyle(color: Color(0xFFB45309), fontSize: 11),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Transaction ID / Receipt Number',
              style: TextStyle(color: Color(0xFF1A1A1A), fontSize: 14)),
          const SizedBox(height: 8),
          TextFormField(
            controller: _transactionController,
            style: const TextStyle(color: Color(0xFF1A1A1A)),
            decoration:
                _inputDecoration('Enter your bank/EasyPaisa transaction ID'),
            validator: (v) => v!.isEmpty ? 'Transaction ID is required' : null,
          ),
          const SizedBox(height: 16),
          const Text('Upload Receipt Screenshot',
              style: TextStyle(color: Color(0xFF1A1A1A), fontSize: 14)),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickImage,
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x1A000000)),
              ),
              child: _receiptImage == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined,
                            color: Color(0xFF6B7280), size: 32),
                        SizedBox(height: 8),
                        Text('Tap to select image',
                            style: TextStyle(color: Color(0xFF6B7280))),
                      ],
                    )
                  : Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: kIsWeb
                              ? Image.network(_receiptImage!.path,
                                  width: double.infinity,
                                  height: 150,
                                  fit: BoxFit.cover)
                              : Image.file(File(_receiptImage!.path),
                                  width: double.infinity,
                                  height: 150,
                                  fit: BoxFit.cover),
                        ),
                        const Positioned(
                          right: 8,
                          bottom: 8,
                          child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.edit,
                                  color: Colors.white, size: 16)),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Additional Notes (Optional)',
              style: TextStyle(color: Color(0xFF1A1A1A), fontSize: 14)),
          const SizedBox(height: 8),
          TextFormField(
            controller: _notesController,
            maxLines: 3,
            maxLength: 200,
            style: const TextStyle(color: Color(0xFF1A1A1A)),
            decoration: _inputDecoration('Any details you\'d like to add...'),
          ),
          const SizedBox(height: 24),
          GradientButton(
            label: _isUploading ? 'Submitting...' : 'Submit for Verification',
            onPressed: (_isUploading) ? null : _submit,
            isLoading: _isUploading,
          ),
        ],
      ),
    );
  }

  Widget _buildNextSteps() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x1A000000)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What Happens Next?',
              style: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
          _StepRow(step: '1', text: 'Submit your payment proof (receipt + ID)'),
          _StepRow(step: '2', text: 'Admin verifies within 24-48 hours'),
          _StepRow(
              step: '3',
              text: 'Investment confirmed and recorded on blockchain'),
          _StepRow(step: '4', text: 'Funds held in escrow until round closes'),
          _StepRow(
              step: '5',
              text: 'Funds released to startup when target is reached'),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF8A929E)),
      filled: true,
      fillColor: const Color(0xFFFFFFFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x1A000000))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: const Color(0xFF3B82F6).withValues(alpha: 0.5))),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String number;
  final String title;
  const _SectionHeader({required this.number, required this.title});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: const Color(0xFF3B82F6),
          child: Text(number,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 12),
        Text(title,
            style: const TextStyle(
                color: Color(0xFF1A1A1A),
                fontWeight: FontWeight.bold,
                fontSize: 16)),
      ],
    );
  }
}

class _MethodCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final List<Widget> details;

  const _MethodCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? const Color(0xFF3B82F6) : const Color(0x1A000000)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: isSelected ? const Color(0xFF3B82F6) : const Color(0xFF6B7280)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              color: Color(0xFF1A1A1A),
                              fontWeight: FontWeight.bold)),
                      Text(subtitle,
                          style: const TextStyle(
                              color: Color(0xFF6B7280), fontSize: 12)),
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: Color(0xFF3B82F6), size: 20),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(height: 16),
              const Divider(color: Color(0x1A000000)),
              ...details,
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onCopy;
  const _DetailRow(
      {required this.label, required this.value, required this.onCopy});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 10)),
                Text(value,
                    style:
                        const TextStyle(color: Color(0xFF525A66), fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, size: 16, color: Color(0xFF6B7280)),
            onPressed: onCopy,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  const _AmountRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
          Text(value,
              style: const TextStyle(
                  color: Color(0xFF1A1A1A), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String step;
  final String text;
  const _StepRow({required this.step, required this.text});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.10), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(step,
                style: const TextStyle(
                    color: Color(0xFF3B82F6),
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: const TextStyle(color: Color(0xFF525A66), fontSize: 12))),
        ],
      ),
    );
  }
}
