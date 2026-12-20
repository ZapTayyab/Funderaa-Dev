import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../investments/domain/payment_notifier.dart';
import '../../../shared/widgets/gradient_button.dart';
import 'package:cloud_functions/cloud_functions.dart';

class AdminPaymentSettingsScreen extends ConsumerStatefulWidget {
  const AdminPaymentSettingsScreen({super.key});

  @override
  ConsumerState<AdminPaymentSettingsScreen> createState() => _AdminPaymentSettingsScreenState();
}

class _AdminPaymentSettingsScreenState extends ConsumerState<AdminPaymentSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // HBL Bank
  final _bankNameController = TextEditingController();
  final _bankTitleController = TextEditingController();
  final _bankNoController = TextEditingController();
  final _ibanController = TextEditingController();
  
  // UBL Bank
  final _ublNameController = TextEditingController();
  final _ublTitleController = TextEditingController();
  final _ublNoController = TextEditingController();
  final _ublIbanController = TextEditingController();
  
  // EasyPaisa
  final _epTitleController = TextEditingController();
  final _epNoController = TextEditingController();
  
  // JazzCash
  final _jcTitleController = TextEditingController();
  final _jcNoController = TextEditingController();
  
  // General
  final _rateController = TextEditingController();
  final _feeController = TextEditingController();

  bool _bankEnabled = true;
  bool _ublEnabled = true;
  bool _epEnabled = true;
  bool _jcEnabled = true;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final creds = await ref.read(paymentNotifierProvider.notifier).getCredentials();
      if (!mounted) return;
      
      if (creds != null) {
        _bankNameController.text = creds.bank.bankName;
        _bankTitleController.text = creds.bank.accountTitle;
        _bankNoController.text = creds.bank.accountNumber;
        _ibanController.text = creds.bank.iban;
        _bankEnabled = creds.bank.isEnabled;

        _ublNameController.text = creds.ubl.bankName;
        _ublTitleController.text = creds.ubl.accountTitle;
        _ublNoController.text = creds.ubl.accountNumber;
        _ublIbanController.text = creds.ubl.iban;
        _ublEnabled = creds.ubl.isEnabled;
        
        _epTitleController.text = creds.easypaisa.accountTitle;
        _epNoController.text = creds.easypaisa.mobileNumber;
        _epEnabled = creds.easypaisa.isEnabled;
        
        _jcTitleController.text = creds.jazzcash.accountTitle;
        _jcNoController.text = creds.jazzcash.mobileNumber;
        _jcEnabled = creds.jazzcash.isEnabled;
        
        _rateController.text = creds.exchangeRate.toString();
        _feeController.text = creds.processingFeePercent.toString();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load settings: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _bankTitleController.dispose();
    _bankNoController.dispose();
    _ibanController.dispose();
    _epTitleController.dispose();
    _epNoController.dispose();
    _jcTitleController.dispose();
    _jcNoController.dispose();
    _rateController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isSaving = true);
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('updatePaymentCredentials');
      await callable.call({
        'bank': {
          'bankName': _bankNameController.text.trim(),
          'accountTitle': _bankTitleController.text.trim(),
          'accountNumber': _bankNoController.text.trim(),
          'iban': _ibanController.text.trim(),
          'isEnabled': _bankEnabled,
        },
        'ubl': {
          'bankName': _ublNameController.text.trim(),
          'accountTitle': _ublTitleController.text.trim(),
          'accountNumber': _ublNoController.text.trim(),
          'iban': _ublIbanController.text.trim(),
          'isEnabled': _ublEnabled,
        },
        'easypaisa': {
          'accountTitle': _epTitleController.text.trim(),
          'mobileNumber': _epNoController.text.trim(),
          'isEnabled': _epEnabled,
        },
        'jazzcash': {
          'accountTitle': _jcTitleController.text.trim(),
          'mobileNumber': _jcNoController.text.trim(),
          'isEnabled': _jcEnabled,
        },
        'exchangeRate': double.parse(_rateController.text),
        'processingFeePercent': double.parse(_feeController.text),
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings updated successfully')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the notifier alive while we are on this screen
    ref.watch(paymentNotifierProvider);
    
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Payment Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Section(
                title: 'HBL BANK DETAILS',
                isEnabled: _bankEnabled,
                onToggle: (v) => setState(() => _bankEnabled = v),
                children: [
                  _Field(label: 'Bank Name', controller: _bankNameController),
                  _Field(label: 'Account Title', controller: _bankTitleController),
                  _Field(label: 'Account Number', controller: _bankNoController),
                  _Field(label: 'IBAN', controller: _ibanController),
                ],
              ),
              const SizedBox(height: 24),
              _Section(
                title: 'UBL BANK DETAILS',
                isEnabled: _ublEnabled,
                onToggle: (v) => setState(() => _ublEnabled = v),
                children: [
                  _Field(label: 'Bank Name', controller: _ublNameController),
                  _Field(label: 'Account Title', controller: _ublTitleController),
                  _Field(label: 'Account Number', controller: _ublNoController),
                  _Field(label: 'IBAN', controller: _ublIbanController),
                ],
              ),
              const SizedBox(height: 24),
              _Section(
                title: 'EASYPAISA DETAILS',
                isEnabled: _epEnabled,
                onToggle: (v) => setState(() => _epEnabled = v),
                children: [
                  _Field(label: 'Account Title', controller: _epTitleController),
                  _Field(label: 'Mobile Number', controller: _epNoController),
                ],
              ),
              const SizedBox(height: 24),
              _Section(
                title: 'JAZZCASH DETAILS',
                isEnabled: _jcEnabled,
                onToggle: (v) => setState(() => _jcEnabled = v),
                children: [
                  _Field(label: 'Account Title', controller: _jcTitleController),
                  _Field(label: 'Mobile Number', controller: _jcNoController),
                ],
              ),
              const SizedBox(height: 24),
              _Section(title: 'CONVERSION & FEES', children: [
                _Field(label: 'Exchange Rate (1 USD to PKR)', controller: _rateController, isNumeric: true),
                _Field(label: 'Processing Fee (%)', controller: _feeController, isNumeric: true),
              ]),
              const SizedBox(height: 40),
              GradientButton(
                label: _isSaving ? 'Saving...' : 'Save Settings',
                onPressed: _isSaving ? null : _save,
                isLoading: _isSaving,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool? isEnabled;
  final ValueChanged<bool>? onToggle;

  const _Section({
    required this.title,
    required this.children,
    this.isEnabled,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5)),
            if (onToggle != null)
              Switch.adaptive(
                value: isEnabled ?? true,
                onChanged: onToggle,
                activeThumbColor: Colors.blue,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Opacity(
          opacity: (isEnabled ?? true) ? 1.0 : 0.5,
          child: AbsorbPointer(
            absorbing: !(isEnabled ?? true),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(children: children),
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isNumeric;
  const _Field({required this.label, required this.controller, this.isNumeric = false});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            keyboardType: isNumeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppTheme.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
            ),
            validator: (v) => v!.isEmpty ? 'Required' : null,
          ),
        ],
      ),
    );
  }
}
