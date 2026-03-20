import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../domain/investment_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../funding_rounds/domain/round_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../services/blockchain_service.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/error_view.dart';
import 'package:uuid/uuid.dart';

// ── Design constants local to this file ────────────────────
class _C {
  static const Color bg = Color(0xFF0A0F1E);
  static const Color surface1 = Color(0xFF111827);
  static const Color surface2 = Color(0xFF1A2035);
  static const Color surface3 = Color(0xFF1E293B);
  static const Color borderSubtle = Color(0x14FFFFFF);
  static const Color borderDefault = Color(0x1FFFFFFF);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF475569);
  static const Color success = Color(0xFF00C896);
  static const Color successBg = Color(0xFF0A2E22);
  static const Color warning = Color(0xFFFFB300);
  static const Color warningBg = Color(0xFF2E1F00);
  static const Color warningText = Color(0xFFFFD54F);
}

class _Sp {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
}

class _R {
  static const double sm = 10.0;
  static const double md = 14.0;
  static const double lg = 20.0;
  static const double pill = 999.0;
}

// ── Screen ──────────────────────────────────────────────────
class InvestScreen extends ConsumerStatefulWidget {
  final String startupId;
  final String roundId;

  const InvestScreen({
    super.key,
    required this.startupId,
    required this.roundId,
  });

  @override
  ConsumerState<InvestScreen> createState() => _InvestScreenState();
}

class _InvestScreenState extends ConsumerState<InvestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  bool _isLoading = false;
  bool _riskAcknowledged = false;
  BlockchainReceipt? _receipt;
  String _statusMessage = '';

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _invest(FundingRoundModel round) async {
    if (!_formKey.currentState!.validate()) return;

    if (!_riskAcknowledged) {
      context.showSnackBar(
        'Please acknowledge the risk disclosure before proceeding.',
        isError: true,
      );
      return;
    }

    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount < round.minInvestment) {
      context.showSnackBar(
        'Minimum investment is ${AppFormatters.currency(round.minInvestment)}',
        isError: true,
      );
      return;
    }

    final confirmed = await _showConfirmSheet(round, amount);
    if (confirmed != true || !mounted) return;

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    setState(() {
      _isLoading = true;
      _statusMessage = 'Validating investment parameters...';
    });

    try {
      final investmentId = const Uuid().v4();

      setState(
          () => _statusMessage = 'Recording investment in database...');
      await ref.read(investFormNotifierProvider.notifier).invest({
        'roundId': widget.roundId,
        'startupId': widget.startupId,
        'amount': amount,
        'investmentId': investmentId,
      });

      setState(
          () => _statusMessage = 'Writing to Ethereum blockchain...');
      final receipt = await BlockchainService.recordInvestment(
        investmentId: investmentId,
        investorId: user.uid,
        startupId: widget.startupId,
        roundId: widget.roundId,
        amountUsd: amount,
      );

      if (mounted) {
        setState(() {
          _receipt = receipt;
          _isLoading = false;
          _statusMessage = '';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = '';
        });
        context.showSnackBar(
          ref.read(investFormNotifierProvider).error?.message ??
              'Investment submission failed. Please try again.',
          isError: true,
        );
      }
    }
  }

  Future<bool?> _showConfirmSheet(
      FundingRoundModel round, double amount) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _C.surface1,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(_R.lg),
        ),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          _Sp.s6,
          _Sp.s4,
          _Sp.s6,
          _Sp.s6 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: _C.surface3,
                  borderRadius: BorderRadius.circular(_R.pill),
                ),
              ),
            ),
            const SizedBox(height: _Sp.s5),

            // Title
            const Text(
              'Confirm Investment',
              style: TextStyle(
                color: _C.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Review the details below before confirming.',
              style: TextStyle(
                color: _C.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: _Sp.s5),

            // Details
            _buildDivider(),
            _ConfirmRow('Company', round.startupName),
            _ConfirmRow('Round', round.title),
            _ConfirmRow(
                'Investment', AppFormatters.currency(amount),
                highlight: true),
            _ConfirmRow('Platform Fee', 'None (0%)'),
            _ConfirmRow('Network', 'Ethereum Sepolia'),
            _ConfirmRow('Settlement', 'Instant'),
            _buildDivider(),

            const SizedBox(height: _Sp.s2),

            // Receipt note
            Container(
              padding: const EdgeInsets.all(_Sp.s3),
              decoration: BoxDecoration(
                color: const Color(0xFF0A1628),
                borderRadius: BorderRadius.circular(_R.sm),
                border: Border.all(
                  color: AppTheme.primary.withOpacity(0.3),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline,
                      color: AppTheme.primary, size: 14),
                  SizedBox(width: _Sp.s2),
                  Expanded(
                    child: Text(
                      'You will receive a blockchain receipt with a '
                      'verifiable transaction hash upon confirmation.',
                      style: TextStyle(
                        color: Color(0xFF4FC3F7),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: _Sp.s5),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: _C.borderDefault),
                      foregroundColor: _C.textSecondary,
                      minimumSize:
                          const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(_R.sm),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: _Sp.s3),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      minimumSize:
                          const Size.fromHeight(48),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(_R.sm),
                      ),
                    ),
                    child: const Text(
                      'Confirm & Invest',
                      style: TextStyle(
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() => const Divider(
        color: _C.borderSubtle,
        height: 20,
        thickness: 1,
      );

  @override
  Widget build(BuildContext context) {
    final roundAsync = ref.watch(roundDetailProvider(widget.roundId));

    return Scaffold(
      backgroundColor: _C.bg,
      body: roundAsync.when(
        loading: () => const Scaffold(
          backgroundColor: _C.bg,
          body: Center(
              child: LoadingIndicator(color: AppTheme.primary)),
        ),
        error: (e, _) =>
            Scaffold(body: ErrorView(message: e.toString())),
        data: (round) {
          if (round == null) {
            return const Scaffold(
              body: ErrorView(message: 'Funding round not found'),
            );
          }
          final r = round as FundingRoundModel;
          if (_receipt != null) {
            return _SuccessView(receipt: _receipt!, round: r);
          }
          return _InvestFormView(
            round: r,
            amountController: _amountController,
            formKey: _formKey,
            isLoading: _isLoading,
            statusMessage: _statusMessage,
            riskAcknowledged: _riskAcknowledged,
            onRiskChanged: (v) =>
                setState(() => _riskAcknowledged = v ?? false),
            onInvest: () => _invest(r),
          );
        },
      ),
    );
  }
}

// ── Form view ───────────────────────────────────────────────
class _InvestFormView extends StatelessWidget {
  final FundingRoundModel round;
  final TextEditingController amountController;
  final GlobalKey<FormState> formKey;
  final bool isLoading;
  final String statusMessage;
  final bool riskAcknowledged;
  final void Function(bool?) onRiskChanged;
  final VoidCallback onInvest;

  const _InvestFormView({
    required this.round,
    required this.amountController,
    required this.formKey,
    required this.isLoading,
    required this.statusMessage,
    required this.riskAcknowledged,
    required this.onRiskChanged,
    required this.onInvest,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // App bar
        SliverAppBar(
          backgroundColor: _C.bg,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Invest',
            style: TextStyle(
              color: _C.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          pinned: true,
          elevation: 0,
        ),

        SliverPadding(
          padding: const EdgeInsets.all(_Sp.s4),
          sliver: SliverList(
            delegate: SliverChildListDelegate([

              // ── Round header card ──────────────────────
              Container(
                padding: const EdgeInsets.all(_Sp.s5),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(_R.lg),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Pill('OPEN ROUND'),
                        const Spacer(),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              color: Colors.white70,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Closes ${AppFormatters.date(round.deadline)}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: _Sp.s3),
                    Text(
                      round.startupName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      round.title,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: _Sp.s4),

                    // Progress bar
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(_R.pill),
                      child: LinearProgressIndicator(
                        value: round.progressPercent / 100,
                        backgroundColor:
                            Colors.white.withOpacity(0.2),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(
                                Colors.white),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: _Sp.s2),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${round.progressPercent.toStringAsFixed(0)}% funded',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${AppFormatters.currencyCompact(round.raisedAmount)} '
                          'of ${AppFormatters.currencyCompact(round.targetAmount)}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: _Sp.s4),

              // ── Metrics row ────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      label: 'Min Investment',
                      value: AppFormatters.currencyCompact(
                          round.minInvestment),
                      icon: Icons.trending_up_rounded,
                    ),
                  ),
                  const SizedBox(width: _Sp.s3),
                  Expanded(
                    child: _MetricTile(
                      label: 'Remaining',
                      value: AppFormatters.currencyCompact(
                          round.remainingAmount),
                      icon:
                          Icons.account_balance_wallet_outlined,
                    ),
                  ),
                  const SizedBox(width: _Sp.s3),
                  Expanded(
                    child: _MetricTile(
                      label: 'Investors',
                      value: round.investorCount.toString(),
                      icon: Icons.people_outline,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: _Sp.s4),

              // ── Blockchain badge ───────────────────────
              Container(
                padding: const EdgeInsets.all(_Sp.s4),
                decoration: BoxDecoration(
                  color: _C.surface1,
                  borderRadius: BorderRadius.circular(_R.md),
                  border: Border.all(
                    color: const Color(0xFF7B2FBE)
                        .withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: AppTheme.blockchainGradient,
                        borderRadius:
                            BorderRadius.circular(_R.sm),
                      ),
                      child: const Icon(Icons.link,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: _Sp.s3),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Blockchain Protected',
                            style: TextStyle(
                              color: _C.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Investment recorded immutably on Ethereum Sepolia. Smart contract verified.',
                            style: TextStyle(
                              color: _C.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: _Sp.s4),

              // ── Amount input ───────────────────────────
              Container(
                padding: const EdgeInsets.all(_Sp.s4),
                decoration: BoxDecoration(
                  color: _C.surface1,
                  borderRadius: BorderRadius.circular(_R.md),
                  border: Border.all(color: _C.borderSubtle),
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Investment Amount (USD)',
                        style: TextStyle(
                          color: _C.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: _Sp.s3),
                      TextFormField(
                        controller: amountController,
                        keyboardType:
                            const TextInputType
                                .numberWithOptions(
                                    decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d{0,2}'),
                          ),
                        ],
                        validator: (v) =>
                            Validators.positiveNumber(
                          v,
                          fieldName: 'Amount',
                        ),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: _C.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.attach_money,
                            color: _C.textMuted,
                          ),
                          hintText: '0.00',
                          hintStyle: GoogleFonts.jetBrainsMono(
                            fontSize: 32,
                            color: _C.textMuted,
                          ),
                          filled: true,
                          fillColor: _C.surface2,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(_R.sm),
                            borderSide: const BorderSide(
                                color: _C.borderDefault),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(_R.sm),
                            borderSide: const BorderSide(
                                color: _C.borderDefault),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(_R.sm),
                            borderSide: const BorderSide(
                              color: AppTheme.primary,
                              width: 2,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(_R.sm),
                            borderSide: BorderSide(
                                color: AppTheme.error),
                          ),
                          errorStyle: const TextStyle(
                              color: AppTheme.error),
                        ),
                      ),

                      const SizedBox(height: _Sp.s3),

                      // Quick amount chips
                      const Text(
                        'Quick select',
                        style: TextStyle(
                          color: _C.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: _Sp.s2),
                      Wrap(
                        spacing: _Sp.s2,
                        runSpacing: _Sp.s2,
                        children: [
                          500,
                          1000,
                          5000,
                          10000,
                          25000,
                        ]
                            .map(
                              (amt) => GestureDetector(
                                onTap: () =>
                                    amountController.text =
                                        amt.toString(),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    horizontal: _Sp.s3,
                                    vertical: _Sp.s1 + 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _C.surface3,
                                    borderRadius:
                                        BorderRadius.circular(
                                            _R.pill),
                                    border: Border.all(
                                        color: _C.borderDefault),
                                  ),
                                  child: Text(
                                    '\$${amt >= 1000 ? '${amt ~/ 1000}K' : amt}',
                                    style: const TextStyle(
                                      color: _C.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: _Sp.s4),

              // ── Risk disclosure ────────────────────────
              Container(
                padding: const EdgeInsets.all(_Sp.s4),
                decoration: BoxDecoration(
                  color: _C.warningBg,
                  borderRadius: BorderRadius.circular(_R.md),
                  border: Border.all(
                    color: _C.warning.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: _C.warning,
                          size: 16,
                        ),
                        SizedBox(width: _Sp.s2),
                        Text(
                          'Risk Disclosure',
                          style: TextStyle(
                            color: _C.warning,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: _Sp.s2),
                    const Text(
                      'Investing in early-stage startups involves significant risk, '
                      'including potential loss of your entire investment. '
                      'Returns are not guaranteed and past performance is not '
                      'indicative of future results. Only invest capital you can '
                      'afford to lose. This is not financial advice.',
                      style: TextStyle(
                        color: _C.warningText,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: _Sp.s3),
                    GestureDetector(
                      onTap: () =>
                          onRiskChanged(!riskAcknowledged),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: riskAcknowledged,
                              onChanged: onRiskChanged,
                              activeColor: _C.warning,
                              checkColor: Colors.black,
                              side: const BorderSide(
                                  color: _C.warning),
                              materialTapTargetSize:
                                  MaterialTapTargetSize
                                      .shrinkWrap,
                            ),
                          ),
                          const SizedBox(width: _Sp.s2),
                          const Expanded(
                            child: Text(
                              'I have read and understand the risk disclosure. '
                              'I accept full responsibility for this investment decision.',
                              style: TextStyle(
                                color: _C.warningText,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: _Sp.s6),

              // ── CTA or loading ─────────────────────────
              if (isLoading) ...[
                Container(
                  padding: const EdgeInsets.all(_Sp.s4),
                  decoration: BoxDecoration(
                    color: _C.surface1,
                    borderRadius: BorderRadius.circular(_R.md),
                    border:
                        Border.all(color: _C.borderDefault),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: _Sp.s3),
                      Expanded(
                        child: Text(
                          statusMessage,
                          style: const TextStyle(
                            color: _C.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                GradientButton(
                  label: 'Confirm Investment',
                  gradient: AppTheme.primaryGradient,
                  icon: Icons.verified_rounded,
                  onPressed: onInvest,
                ),
              ],

              const SizedBox(height: _Sp.s8),
            ]),
          ),
        ),
      ],
    );
  }
}

// ── Success view ────────────────────────────────────────────
class _SuccessView extends StatelessWidget {
  final BlockchainReceipt receipt;
  final FundingRoundModel round;

  const _SuccessView({
    required this.receipt,
    required this.round,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(_Sp.s6),
          child: Column(
            children: [
              const SizedBox(height: _Sp.s8),

              // Success icon
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: AppTheme.greenGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00C896)
                          .withOpacity(0.4),
                      blurRadius: 32,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),

              const SizedBox(height: _Sp.s5),

              const Text(
                'Investment Confirmed',
                style: TextStyle(
                  color: _C.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: _Sp.s2),
              Text(
                'Investment submitted successfully. Your position in '
                '${round.startupName} has been recorded.',
                style: const TextStyle(
                  color: _C.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: _Sp.s6),

              // Blockchain receipt card
              Container(
                padding: const EdgeInsets.all(_Sp.s5),
                decoration: BoxDecoration(
                  color: _C.surface1,
                  borderRadius: BorderRadius.circular(_R.lg),
                  border: Border.all(
                    color: const Color(0xFF7B2FBE)
                        .withOpacity(0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient:
                                AppTheme.blockchainGradient,
                            borderRadius:
                                BorderRadius.circular(_R.sm),
                          ),
                          child: const Icon(Icons.link,
                              color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: _Sp.s3),
                        const Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Blockchain Receipt',
                              style: TextStyle(
                                color: _C.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Ethereum Sepolia Testnet',
                              style: TextStyle(
                                color: _C.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (receipt.isMock)
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _C.warningBg,
                              borderRadius:
                                  BorderRadius.circular(
                                      _R.pill),
                              border: Border.all(
                                color: _C.warning
                                    .withOpacity(0.3),
                              ),
                            ),
                            child: const Text(
                              'DEMO',
                              style: TextStyle(
                                color: _C.warning,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const Divider(
                        color: _C.borderSubtle, height: 24),

                    // Receipt rows
                    _ReceiptRow('Transaction Hash',
                        receipt.shortHash),
                    _ReceiptRow('Network', receipt.network),
                    _ReceiptRow(
                      'Status',
                      '✓ Confirmed',
                      valueColor: _C.success,
                    ),
                    _ReceiptRow(
                      'Timestamp',
                      AppFormatters.dateTime(
                          receipt.timestamp),
                    ),
                    _ReceiptRow(
                      'Investment',
                      AppFormatters.currency(
                          receipt.amountUsd),
                    ),

                    const SizedBox(height: _Sp.s4),

                    // Copy TX hash
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(
                            text: receipt.txHash));
                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Transaction hash copied to clipboard',
                            ),
                            backgroundColor: _C.success,
                            behavior:
                                SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                      _R.sm),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding:
                            const EdgeInsets.all(_Sp.s3),
                        decoration: BoxDecoration(
                          color: _C.surface2,
                          borderRadius:
                              BorderRadius.circular(_R.sm),
                          border: Border.all(
                              color: _C.borderDefault),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.copy_rounded,
                              color: _C.textMuted,
                              size: 14,
                            ),
                            const SizedBox(width: _Sp.s2),
                            Expanded(
                              child: Text(
                                receipt.txHash,
                                style:
                                    GoogleFonts.jetBrainsMono(
                                  fontSize: 11,
                                  color: _C.textMuted,
                                ),
                                overflow:
                                    TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: _Sp.s2),
                            const Text(
                              'Copy',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: _Sp.s4),

              // Legal footer
              Container(
                padding: const EdgeInsets.all(_Sp.s4),
                decoration: BoxDecoration(
                  color: _C.surface1,
                  borderRadius: BorderRadius.circular(_R.md),
                  border:
                      Border.all(color: _C.borderSubtle),
                ),
                child: const Text(
                  'This investment confirmation is for record-keeping purposes only. '
                  'VentureLink does not provide financial advice. All investments '
                  'are subject to the platform terms and conditions. '
                  'Transaction hash is permanently stored on the Ethereum blockchain.',
                  style: TextStyle(
                    color: _C.textMuted,
                    fontSize: 11,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: _Sp.s6),

              GradientButton(
                label: 'Return to Dashboard',
                gradient: AppTheme.primaryGradient,
                icon: Icons.dashboard_outlined,
                onPressed: () => context.go('/dashboard'),
              ),

              const SizedBox(height: _Sp.s8),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Supporting widgets ───────────────────────────────────────
class _Pill extends StatelessWidget {
  final String label;
  const _Pill(this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(_R.pill),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      );
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(_Sp.s3),
        decoration: BoxDecoration(
          color: _C.surface1,
          borderRadius: BorderRadius.circular(_R.md),
          border: Border.all(color: _C.borderSubtle),
        ),
        child: Column(
          children: [
            Icon(icon, color: _C.textMuted, size: 16),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _C.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              label,
              style: const TextStyle(
                color: _C.textMuted,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

class _ConfirmRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final Color? valueColor;

  const _ConfirmRow(
    this.label,
    this.value, {
    this.highlight = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _C.textSecondary,
                fontSize: 13,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: valueColor ??
                    (highlight
                        ? AppTheme.primary
                        : _C.textPrimary),
                fontSize: 13,
                fontWeight: highlight
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ],
        ),
      );
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ReceiptRow(
    this.label,
    this.value, {
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _C.textMuted,
                fontSize: 12,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: valueColor ?? _C.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}