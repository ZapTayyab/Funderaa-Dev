import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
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
import '../domain/payment_notifier.dart';
import 'manual_payment_instructions_screen.dart';
import '../../../shared/widgets/investor_contract_modal.dart';
import '../../profile/domain/profile_notifier.dart';
import '../../../core/deep_links/payment_deep_link_service.dart';
import '../../../services/payment_rail_service.dart';
import 'payment_webview_screen.dart';

class _C {
  static const Color bg = Color(0xFFFAFAFB);
  static const Color surface1 = Color(0xFFFFFFFF);
  static const Color surface2 = Color(0xFFF5F6F8);
  static const Color surface3 = Color(0xFFEEEFF2);
  static const Color borderSubtle = Color(0x0F000000);
  static const Color borderDefault = Color(0x1F000000);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF525A66);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFB45309);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningText = Color(0xFF92400E);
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
  PaymentMethodType _rail = PaymentMethodType.safepay;
  String? _checkoutError;

  // Currency conversion state
  dynamic _credentials;
  bool _isPKRInput = false; // Whether the user is currently typing in PKR
  final _pkrController =
      TextEditingController(); // To store the PKR value if needed

  @override
  void initState() {
    super.initState();
    final user = ref.read(authNotifierProvider).user;
    _riskAcknowledged = user?.hasAgreedToTerms ?? false;
    _loadCredentials();

    // Sync controllers
    _amountController.addListener(_onUsdChanged);
    _pkrController.addListener(_onPkrChanged);
  }

  Future<void> _loadCredentials() async {
    final creds =
        await ref.read(paymentNotifierProvider.notifier).getCredentials();
    if (mounted) {
      setState(() {
        _credentials = creds;
      });
      // Trigger update calculation once rate is loaded
      if (_isPKRInput) {
        _onPkrChanged();
      } else {
        _onUsdChanged();
      }
    }
  }

  void _onUsdChanged() {
    if (_isPKRInput) return;
    final rate = _credentials?.exchangeRate ?? 278.0;
    final usd = double.tryParse(_amountController.text);

    if (usd == null || usd == 0) {
      if (_pkrController.text.isNotEmpty) {
        _pkrController.removeListener(_onPkrChanged);
        _pkrController.clear();
        _pkrController.addListener(_onPkrChanged);
      }
    } else {
      final pkr = usd * rate;
      _pkrController.removeListener(_onPkrChanged);
      _pkrController.text = pkr.toStringAsFixed(0);
      _pkrController.addListener(_onPkrChanged);
    }
    if (mounted) setState(() {});
  }

  void _onPkrChanged() {
    if (!_isPKRInput) return;
    final rate = _credentials?.exchangeRate ?? 278.0;
    final pkr = double.tryParse(_pkrController.text);

    if (pkr == null || pkr == 0) {
      if (_amountController.text.isNotEmpty) {
        _amountController.removeListener(_onUsdChanged);
        _amountController.clear();
        _amountController.addListener(_onUsdChanged);
      }
    } else {
      final usd = pkr / rate;
      _amountController.removeListener(_onUsdChanged);
      _amountController.text = usd.toStringAsFixed(2);
      _amountController.addListener(_onUsdChanged);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountController.dispose();
    _pkrController.dispose();
    super.dispose();
  }

  Future<void> _invest(FundingRoundModel round) async {
    if (!round.isOpen) {
      context.showSnackBar(
        'This funding round is closed and is no longer accepting investments.',
        isError: true,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (!_riskAcknowledged) {
      context.showSnackBar(
        'Please acknowledge the risk disclosure before proceeding.',
        isError: true,
      );
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user != null && !user.hasAgreedToTerms) {
      await ref.read(profileNotifierProvider.notifier).agreeToTerms();
      if (!mounted) return;
    }

    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount < round.minInvestment) {
      context.showSnackBar(
        'Minimum investment is \$${round.minInvestment}',
        isError: true,
      );
      return;
    }

    final confirmed = await _showConfirmSheet(round, amount, _rail);
    if (confirmed != true || !mounted) return;

    if (_rail == PaymentMethodType.safepay) {
      await _startSafepay(round, amount);
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Initializing secure payment...';
    });

    try {
      final investmentId = await ref
          .read(paymentNotifierProvider.notifier)
          .initializeManualInvestment(
            roundId: widget.roundId,
            amount: amount,
            startupId: widget.startupId,
          );

      if (!mounted) return;
      if (investmentId == null) {
        setState(() {
          _isLoading = false;
          _statusMessage = '';
        });
        final error = ref.read(paymentNotifierProvider).error;
        context.showSnackBar(
          error ?? 'Investment initialization failed',
          isError: true,
        );
        return;
      }

      setState(() {
        _isLoading = false;
        _statusMessage = '';
      });

      context.showSnackBar('Investment Secured Successfully!', isError: false);

      // Add a small delay for a premium feel
      await Future.delayed(const Duration(milliseconds: 1000));
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ManualPaymentInstructionsScreen(
            investmentId: investmentId,
            amountUsd: amount,
            roundId: widget.roundId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _statusMessage = '';
      });
      context.showSnackBar(
        'Initialization failed: ${e.toString()}',
        isError: true,
      );
    }
  }

  Future<void> _startSafepay(FundingRoundModel round, double amountUsd) async {
    final user = ref.read(authNotifierProvider).user;
    if (user == null) {
      context.showSnackBar('Please sign in again to continue.', isError: true);
      return;
    }
    final rate = (_credentials?.exchangeRate as num?)?.toDouble() ?? 278.0;
    final processingFee = amountUsd * 0.02;
    final platformFee = amountUsd * 0.05;
    final totalCharge = amountUsd + processingFee;
    final amountPkr = (totalCharge * rate).round();

    setState(() {
      _isLoading = true;
      _statusMessage = 'Creating secure Safepay checkout...';
      _checkoutError = null;
    });

    final result = await ref.read(paymentRailServiceProvider).initiateCheckout(
          CheckoutRequest(
            roundId: widget.roundId,
            startupId: widget.startupId,
            userId: user.uid,
            amountPkr: amountPkr,
            investorEmail: user.email,
            paymentMethod: PaymentMethodType.safepay,
            amountUsd: amountUsd,
            investorName: user.displayName,
            startupName: round.startupName,
            roundTitle: round.title,
            startupLogoUrl: round.startupLogoUrl,
            investorProcessingFeeAmount: processingFee,
            platformSuccessFeeAmount: platformFee,
            totalChargeAmount: totalCharge,
            exchangeRate: rate,
          ),
        );

    if (!mounted) return;

    switch (result) {
      case SafepayCheckoutSuccess():
        setState(() {
          _isLoading = false;
          _statusMessage = '';
        });
        final returnEvent = await Navigator.of(context).push<PaymentReturnEvent>(
          MaterialPageRoute(
            builder: (_) => SafepayWebViewScreen(
              checkoutUrl: result.checkoutUrl.toString(),
              trackerToken: result.trackerToken,
              environment: result.environment,
              roundId: widget.roundId,
              startupId: widget.startupId,
            ),
          ),
        );
        if (!mounted) return;
        if (returnEvent != null) {
          ref.read(pendingPaymentReturnProvider.notifier).state = returnEvent;
          context.go(returnEvent.routeLocation);
        }
      case CheckoutFailure():
        setState(() {
          _isLoading = false;
          _statusMessage = '';
          _checkoutError = result.message;
        });
      case ManualProofSuccess():
        setState(() {
          _isLoading = false;
          _statusMessage = '';
        });
    }
  }

  Future<bool?> _showConfirmSheet(
    FundingRoundModel round,
    double amount, [
    PaymentMethodType rail = PaymentMethodType.safepay,
  ]) {
    final isSafepay = rail == PaymentMethodType.safepay;
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _C.surface1,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(_R.lg))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(_Sp.s6, _Sp.s4, _Sp.s6,
            _Sp.s6 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                        color: _C.surface3,
                        borderRadius: BorderRadius.circular(_R.pill)))),
            const SizedBox(height: _Sp.s5),
            const Text('Confirm Investment',
                style: TextStyle(
                    color: _C.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Review the details below before confirming.',
                style: TextStyle(color: _C.textSecondary, fontSize: 13)),
            const SizedBox(height: _Sp.s5),
            _buildDivider(),
            _ConfirmRow('Company', round.startupName),
            _ConfirmRow('Round', round.title),
            _ConfirmRow('Investment', AppFormatters.currency(amount),
                highlight: true),
            _ConfirmRow(
              'Payment Rail',
              isSafepay ? 'Safepay Sandbox' : 'Manual Payment Proof',
            ),
            const _ConfirmRow('Processing Fee', '2% investor fee'),
            const _ConfirmRow('Network', 'Ethereum Sepolia'),
            _ConfirmRow(
              'Settlement',
              isSafepay
                  ? 'Escrow after verified webhook'
                  : 'Admin review of bank proof',
            ),
            _buildDivider(),
            const SizedBox(height: _Sp.s2),
            Container(
              padding: const EdgeInsets.all(_Sp.s3),
              decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(_R.sm),
                  border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.14))),
              child: const Row(children: [
                Icon(Icons.info_outline, color: AppTheme.primary, size: 14),
                SizedBox(width: _Sp.s2),
                Expanded(
                    child: Text(
                        'Escrow is only confirmed by the verified server webhook, never from the redirect alone.',
                        style:
                            TextStyle(color: Color(0xFF1E3A8A), fontSize: 11)))
              ]),
            ),
            const SizedBox(height: _Sp.s5),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _C.borderDefault),
                          foregroundColor: _C.textSecondary,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(_R.sm))),
                      child: const Text('Cancel'))),
              const SizedBox(width: _Sp.s3),
              Expanded(
                  flex: 2,
                  child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(_R.sm))),
                      child: Text(isSafepay ? 'Continue to Safepay' : 'Confirm & Invest',
                          style: const TextStyle(fontWeight: FontWeight.w700))))
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() =>
      const Divider(color: _C.borderSubtle, height: 20, thickness: 1);

  @override
  Widget build(BuildContext context) {
    final roundAsync = ref.watch(roundDetailProvider(widget.roundId));
    final paymentState = ref.watch(paymentNotifierProvider);

    return Scaffold(
      backgroundColor: _C.bg,
      body: roundAsync.when(
        loading: () =>
            const Center(child: LoadingIndicator(color: AppTheme.primary)),
        error: (e, _) => ErrorView(message: e.toString()),
        data: (round) {
          if (round == null) {
            return const ErrorView(message: 'Funding round not found');
          }
          if (_receipt != null) {
            return _SuccessView(receipt: _receipt!, round: round);
          }
          if (!round.isOpen) {
            return const ErrorView(
              message:
                  'This funding round is closed and is no longer accepting investments.',
            );
          }
          return _InvestFormView(
            round: round,
            amountController: _amountController,
            formKey: _formKey,
            isLoading: _isLoading || paymentState.isLoading,
            statusMessage: _statusMessage.isNotEmpty
                ? _statusMessage
                : paymentState.statusMessage,
            riskAcknowledged: _riskAcknowledged,
            onRiskChanged: (v) =>
                setState(() => _riskAcknowledged = v ?? false),
            onInvest: () => _invest(round),
            isPKRInput: _isPKRInput,
            onCurrencyToggle: (v) => setState(() {
              _isPKRInput = v;
              // Reset focus to trigger fresh calculations if needed
            }),
            pkrController: _pkrController,
            exchangeRate: _credentials?.exchangeRate ?? 278.0,
            selectedRail: _rail,
            onRailChanged: (rail) => setState(() {
              _rail = rail;
              _checkoutError = null;
            }),
            checkoutError: _checkoutError,
            onSwitchManual: () => setState(() {
              _rail = PaymentMethodType.manualBank;
              _checkoutError = null;
            }),
          );
        },
      ),
    );
  }
}

class _InvestFormView extends StatelessWidget {
  final FundingRoundModel round;
  final TextEditingController amountController;
  final GlobalKey<FormState> formKey;
  final bool isLoading;
  final String statusMessage;
  final bool riskAcknowledged;
  final void Function(bool?) onRiskChanged;
  final VoidCallback onInvest;
  final bool isPKRInput;
  final Function(bool) onCurrencyToggle;
  final TextEditingController pkrController;
  final double exchangeRate;
  final PaymentMethodType selectedRail;
  final ValueChanged<PaymentMethodType> onRailChanged;
  final String? checkoutError;
  final VoidCallback onSwitchManual;

  const _InvestFormView({
    required this.round,
    required this.amountController,
    required this.formKey,
    required this.isLoading,
    required this.statusMessage,
    required this.riskAcknowledged,
    required this.onRiskChanged,
    required this.onInvest,
    required this.isPKRInput,
    required this.onCurrencyToggle,
    required this.pkrController,
    required this.exchangeRate,
    required this.selectedRail,
    required this.onRailChanged,
    required this.checkoutError,
    required this.onSwitchManual,
  });

  @override
  Widget build(BuildContext context) {
    final isSafepay = selectedRail == PaymentMethodType.safepay;
    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          backgroundColor: _C.bg,
          foregroundColor: _C.textPrimary,
          title: Text('Invest',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _C.textPrimary)),
          pinned: true,
          elevation: 0,
        ),
        SliverPadding(
          padding: const EdgeInsets.all(_Sp.s4),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Header Card
              Container(
                padding: const EdgeInsets.all(_Sp.s5),
                decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(_R.lg),
                    boxShadow: [
                      BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.35),
                          blurRadius: 24,
                          offset: const Offset(0, 8))
                    ]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const _Pill('OPEN ROUND'),
                      const Spacer(),
                      Row(children: [
                        const Icon(Icons.calendar_today_outlined,
                            color: Colors.white70, size: 12),
                        const SizedBox(width: 4),
                        Text('Closes ${AppFormatters.date(round.deadline)}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12))
                      ])
                    ]),
                    const SizedBox(height: _Sp.s3),
                    Text(round.startupName,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3)),
                    Text(round.title,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: _Sp.s4),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(_R.pill),
                        child: LinearProgressIndicator(
                            value: round.progressPercent / 100,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white),
                            minHeight: 8)),
                    const SizedBox(height: _Sp.s2),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              '${round.progressPercent.toStringAsFixed(0)}% funded',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          Text(
                              '${AppFormatters.currencyCompact(round.raisedAmount)} of ${AppFormatters.currencyCompact(round.targetAmount)}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12))
                        ]),
                  ],
                ),
              ),
              const SizedBox(height: _Sp.s4),
              // Metrics
              Row(children: [
                Expanded(
                    child: _MetricTile(
                        label: 'Min Investment',
                        value:
                            AppFormatters.currencyCompact(round.minInvestment),
                        icon: Icons.trending_up_rounded)),
                const SizedBox(width: _Sp.s3),
                Expanded(
                    child: _MetricTile(
                        label: 'Remaining',
                        value: AppFormatters.currencyCompact(
                            round.remainingAmount),
                        icon: Icons.account_balance_wallet_outlined)),
                const SizedBox(width: _Sp.s3),
                Expanded(
                    child: _MetricTile(
                        label: 'Investors',
                        value: round.investorCount.toString(),
                        icon: Icons.people_outline)),
              ]),
              const SizedBox(height: _Sp.s4),
              // Input Card
              Container(
                padding: const EdgeInsets.all(_Sp.s4),
                decoration: BoxDecoration(
                    color: _C.surface1,
                    borderRadius: BorderRadius.circular(_R.md),
                    border: Border.all(color: _C.borderSubtle)),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              isPKRInput
                                  ? 'Investment Amount (PKR)'
                                  : 'Investment Amount (USD)',
                              style: const TextStyle(
                                  color: _C.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500)),
                          Container(
                            height: 28,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                                color: _C.surface2,
                                borderRadius: BorderRadius.circular(_R.pill),
                                border: Border.all(color: _C.borderSubtle)),
                            child: Row(children: [
                              _CurrencyToggleBtn(
                                  label: 'USD',
                                  isActive: !isPKRInput,
                                  onTap: () => onCurrencyToggle(false)),
                              _CurrencyToggleBtn(
                                  label: 'PKR',
                                  isActive: isPKRInput,
                                  onTap: () => onCurrencyToggle(true)),
                            ]),
                          ),
                        ],
                      ),
                      const SizedBox(height: _Sp.s3),
                      TextFormField(
                        controller:
                            isPKRInput ? pkrController : amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d{0,2}'))
                        ],
                        validator: (v) =>
                            Validators.positiveNumber(v, fieldName: 'Amount'),
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: _C.textPrimary),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          prefixIcon: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(width: 12),
                                    Text(isPKRInput ? 'Rs.' : '\$',
                                        style: GoogleFonts.jetBrainsMono(
                                            color: _C.textMuted,
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold))
                                  ])),
                          hintText: '0.00',
                          hintStyle: GoogleFonts.jetBrainsMono(
                              fontSize: 32, color: _C.textMuted),
                          filled: true,
                          fillColor: _C.surface2,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(_R.sm),
                              borderSide:
                                  const BorderSide(color: _C.borderDefault)),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(_R.sm),
                              borderSide:
                                  const BorderSide(color: _C.borderDefault)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(_R.sm),
                              borderSide: const BorderSide(
                                  color: AppTheme.primary, width: 2)),
                        ),
                      ),
                      const SizedBox(height: _Sp.s2),
                      Center(
                        child: ValueListenableBuilder(
                          valueListenable:
                              isPKRInput ? pkrController : amountController,
                          builder: (context, _, __) {
                            final usd =
                                double.tryParse(amountController.text) ?? 0;
                            final pkr =
                                double.tryParse(pkrController.text) ?? 0;
                            return Text(
                                isPKRInput
                                    ? '≈ \$${AppFormatters.number(usd)} USD'
                                    : '≈ PKR ${AppFormatters.number(pkr)}',
                                style: TextStyle(
                                    color:
                                        AppTheme.primary.withValues(alpha: 0.8),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5));
                          },
                        ),
                      ),
                      const SizedBox(height: _Sp.s4),
                      const Text('Quick select',
                          style: TextStyle(color: _C.textMuted, fontSize: 11)),
                      const SizedBox(height: _Sp.s2),
                      Wrap(
                        spacing: _Sp.s2,
                        runSpacing: _Sp.s2,
                        children: (isPKRInput
                                ? [25000, 50000, 100000, 500000, 1000000]
                                : [500, 1000, 5000, 10000, 25000])
                            .map((amt) => GestureDetector(
                                  onTap: () {
                                    if (isPKRInput) {
                                      pkrController.text = amt.toString();
                                    } else {
                                      amountController.text = amt.toString();
                                    }
                                  },
                                  child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: _Sp.s3,
                                          vertical: _Sp.s1 + 2),
                                      decoration: BoxDecoration(
                                          color: _C.surface3,
                                          borderRadius:
                                              BorderRadius.circular(_R.pill),
                                          border: Border.all(
                                              color: _C.borderDefault)),
                                      child: Text(
                                          isPKRInput
                                              ? 'Rs. ${amt >= 1000 ? '${(amt / 1000).toStringAsFixed(0)}k' : amt}'
                                              : '\$${amt >= 1000 ? '${amt ~/ 1000}K' : amt}',
                                          style: const TextStyle(
                                              color: _C.textSecondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500))),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: _Sp.s4),
              // Risk Section
              Container(
                  padding: const EdgeInsets.all(_Sp.s4),
                  decoration: BoxDecoration(
                      color: _C.warningBg,
                      borderRadius: BorderRadius.circular(_R.md),
                      border:
                          Border.all(color: _C.warning.withValues(alpha: 0.3))),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(children: [
                          Icon(Icons.warning_amber_rounded,
                              color: _C.warning, size: 16),
                          SizedBox(width: _Sp.s2),
                          Text('Risk Disclosure',
                              style: TextStyle(
                                  color: _C.warning,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13))
                        ]),
                        const SizedBox(height: _Sp.s2),
                        const Text(
                            'Investing in early-stage startups involves significant risk. Only invest capital you can afford to lose.',
                            style: TextStyle(
                                color: _C.warningText,
                                fontSize: 12,
                                height: 1.5)),
                        InkWell(
                            onTap: () async {
                              final agreed =
                                  await InvestorContractModal.show(context);
                              if (agreed == true) onRiskChanged(true);
                            },
                            child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                    'Read Detailed Risk Disclosure & Terms →',
                                    style: TextStyle(
                                        color: _C.warning,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        decoration:
                                            TextDecoration.underline)))),
                        const SizedBox(height: _Sp.s4),
                        GestureDetector(
                            onTap: () => onRiskChanged(!riskAcknowledged),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                              color: _C.warning))),
                                  const SizedBox(width: _Sp.s2),
                                  const Expanded(
                                      child: Text(
                                          'I acknowledge that I have read and understand the Risks and Policies above.',
                                          style: TextStyle(
                                              color: _C.warningText,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              height: 1.5)))
                                ]))
                      ])),
              const SizedBox(height: _Sp.s6),
              // Payment rail selector
              Container(
                padding: const EdgeInsets.all(_Sp.s4),
                decoration: BoxDecoration(
                  color: _C.surface1,
                  borderRadius: BorderRadius.circular(_R.md),
                  border: Border.all(color: _C.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment method',
                      style: TextStyle(
                        color: _C.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Safepay checkout is automated. Bank proof and EasyPaisa are reviewed manually.',
                      style: TextStyle(
                        color: _C.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: _Sp.s3),
                    _RailOption(
                      label: 'Safepay Sandbox',
                      subtitle: 'Card / bank checkout with verified webhook',
                      icon: Icons.verified_user_outlined,
                      selected: selectedRail == PaymentMethodType.safepay,
                      onTap: () => onRailChanged(PaymentMethodType.safepay),
                    ),
                    const SizedBox(height: _Sp.s2),
                    _RailOption(
                      label: 'Bank Proof',
                      subtitle: 'Manual Payment Proof fallback',
                      icon: Icons.account_balance_outlined,
                      selected: selectedRail == PaymentMethodType.manualBank,
                      onTap: () => onRailChanged(PaymentMethodType.manualBank),
                    ),
                    const SizedBox(height: _Sp.s2),
                    _RailOption(
                      label: 'EasyPaisa',
                      subtitle: 'Manual wallet transfer proof',
                      icon: Icons.account_balance_wallet_outlined,
                      selected: selectedRail == PaymentMethodType.easypaisa,
                      onTap: () => onRailChanged(PaymentMethodType.easypaisa),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: _Sp.s4),
              if (checkoutError != null) ...[
                Container(
                  padding: const EdgeInsets.all(_Sp.s4),
                  decoration: BoxDecoration(
                    color: _C.warningBg,
                    borderRadius: BorderRadius.circular(_R.md),
                    border: Border.all(
                      color: _C.warning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline, color: _C.warning, size: 17),
                          SizedBox(width: 8),
                          Text(
                            'Safepay could not start',
                            style: TextStyle(
                              color: _C.warning,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        checkoutError!,
                        style: const TextStyle(
                          color: _C.warningText,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: onSwitchManual,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _C.warning,
                          side: BorderSide(
                            color: _C.warning.withValues(alpha: 0.45),
                          ),
                          minimumSize: const Size.fromHeight(44),
                        ),
                        child: const Text('Switch to Manual Payment Proof'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: _Sp.s4),
              ],
              if (isLoading)
                Container(
                    padding: const EdgeInsets.all(_Sp.s4),
                    decoration: BoxDecoration(
                        color: _C.surface1,
                        borderRadius: BorderRadius.circular(_R.md),
                        border: Border.all(color: _C.borderDefault)),
                    child: Row(children: [
                      const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.primary)),
                      const SizedBox(width: _Sp.s3),
                      Expanded(
                          child: Text(statusMessage,
                              style: const TextStyle(
                                  color: _C.textSecondary, fontSize: 13)))
                    ]))
              else
                GradientButton(
                    label: isSafepay
                        ? 'Continue to Safepay'
                        : 'Submit Manual Payment Proof',
                    gradient: AppTheme.primaryGradient,
                    icon: Icons.lock_rounded,
                    onPressed: onInvest),
              const SizedBox(height: _Sp.s8),
            ]),
          ),
        ),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  final BlockchainReceipt receipt;
  final FundingRoundModel round;
  const _SuccessView({required this.receipt, required this.round});
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: _C.bg,
      body: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle_outline, color: _C.success, size: 80),
        const SizedBox(height: 24),
        const Text('Investment Confirmed',
            style: TextStyle(
                color: _C.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 32),
        GradientButton(
            label: 'Back to Dashboard',
            onPressed: () => context.go('/dashboard'))
      ])));
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _MetricTile(
      {required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(_Sp.s3),
      decoration: BoxDecoration(
          color: _C.surface1,
          borderRadius: BorderRadius.circular(_R.md),
          border: Border.all(color: _C.borderSubtle)),
      child: Column(children: [
        Icon(icon, color: _C.textMuted, size: 16),
        const SizedBox(height: 4),
        Text(value,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _C.textPrimary),
            textAlign: TextAlign.center),
        Text(label,
            style: const TextStyle(color: _C.textMuted, fontSize: 10),
            textAlign: TextAlign.center)
      ]));
}

class _ConfirmRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _ConfirmRow(this.label, this.value, {this.highlight = false});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label,
            style: const TextStyle(color: _C.textSecondary, fontSize: 13)),
        Text(value,
            style: TextStyle(
                color: highlight ? AppTheme.primary : _C.textPrimary,
                fontSize: 13,
                fontWeight: highlight ? FontWeight.bold : FontWeight.w500))
      ]));
}

class _Pill extends StatelessWidget {
  final String label;
  const _Pill(this.label);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(_R.pill)),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8)));
}

class _RailOption extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RailOption({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _C.textPrimary : _C.surface2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _C.textPrimary : _C.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : _C.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: selected ? Colors.white : _C.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: selected ? Colors.white70 : _C.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 18,
                color: selected ? Colors.white : _C.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrencyToggleBtn extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _CurrencyToggleBtn(
      {required this.label, required this.isActive, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
              color: isActive ? AppTheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(_R.pill)),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                  color: isActive ? Colors.white : _C.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.bold))));
}
