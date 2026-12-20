import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../domain/payment_notifier.dart';
import '../../../core/deep_links/payment_deep_link_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/funderaa_colors.dart';
import '../../../core/extensions/context_extensions.dart';

/// Hosted Safepay checkout in an in-app WebView.
///
/// The redirect only returns a [PaymentReturnEvent]. It never marks an
/// investment as paid; Firestore escrow status is written by the signed
/// server webhook and observed by My Investments.
class SafepayWebViewScreen extends StatefulWidget {
  final String checkoutUrl;
  final String trackerToken;
  final String environment;
  final String roundId;
  final String startupId;

  const SafepayWebViewScreen({
    super.key,
    required this.checkoutUrl,
    required this.trackerToken,
    this.environment = 'sandbox',
    required this.roundId,
    required this.startupId,
  });

  @override
  State<SafepayWebViewScreen> createState() => _SafepayWebViewScreenState();
}

class _SafepayWebViewScreenState extends State<SafepayWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(FunderaaColors.canvasPearl)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null && uri.scheme.toLowerCase() == 'funderaa') {
              _handleReturn(uri);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() => _isLoading = false);
              context.showSnackBar(
                'Could not load Safepay checkout. Please try again.',
                isError: true,
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  void _handleReturn(Uri uri) {
    if (_completed) return;
    final parsed = PaymentDeepLinkService.parse(uri);
    if (parsed == null) return;
    _completed = true;
    Navigator.of(context).pop(
      PaymentReturnEvent(
        status: parsed.status,
        trackerToken: parsed.trackerToken ?? widget.trackerToken,
        roundId: parsed.roundId ?? widget.roundId,
        startupId: parsed.startupId ?? widget.startupId,
        amountPkr: parsed.amountPkr,
      ),
    );
  }

  Future<void> _confirmExit() async {
    if (_completed) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FunderaaColors.pureWhite,
        title: const Text('Cancel checkout?'),
        content: const Text(
          'Your investment will not be submitted. You can return to Safepay checkout or use Manual Payment Proof instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continue Payment'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Cancel Payment',
              style: TextStyle(color: FunderaaColors.dangerRed),
            ),
          ),
        ],
      ),
    );
    if (leave == true && mounted && !_completed) {
      _completed = true;
      Navigator.of(context).pop(
        PaymentReturnEvent(
          status: PaymentReturnStatus.cancelled,
          trackerToken: widget.trackerToken,
          roundId: widget.roundId,
          startupId: widget.startupId,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: FunderaaColors.canvasPearl,
        appBar: AppBar(
          backgroundColor: FunderaaColors.pureWhite,
          foregroundColor: FunderaaColors.obsidianCharcoal,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: FunderaaColors.slateBody),
            onPressed: _confirmExit,
          ),
          title: const Text(
            'Secure Payment',
            style: TextStyle(
              color: FunderaaColors.obsidianCharcoal,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          actions: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: FunderaaColors.successGreen.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    color: FunderaaColors.successGreen,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.environment == 'production'
                        ? 'Safepay'
                        : 'Safepay Sandbox',
                    style: const TextStyle(
                      color: FunderaaColors.successGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: FunderaaColors.obsidianCharcoal.withValues(alpha: 0.08),
            ),
          ),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: FunderaaColors.cobaltAccent,
                  strokeWidth: 2.5,
                ),
              ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: FunderaaColors.obsidianCharcoal.withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_outlined,
                          color: Colors.white, size: 14),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Redirect confirms checkout only. Escrow is verified by webhook.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentWebViewScreen extends ConsumerStatefulWidget {
  final String checkoutUrl;
  final String investmentId;
  final String paymentReferenceId;

  const PaymentWebViewScreen({
    super.key,
    required this.checkoutUrl,
    required this.investmentId,
    required this.paymentReferenceId,
  });

  @override
  ConsumerState<PaymentWebViewScreen> createState() =>
      _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState
    extends ConsumerState<PaymentWebViewScreen> {
  late WebViewController _controller;
  bool _isLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initWebView();
    _listenToPaymentStatus();
  }

  void _initWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppTheme.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onNavigationRequest: (request) {
            final url = request.url;
            // Catch PayFast return URLs
            if (url.contains('payment/success') ||
                url.contains('return_url') ||
                url.contains('funderaa://payment')) {
              _onPaymentSuccess();
              return NavigationDecision.prevent;
            }
            if (url.contains('payment/cancel') ||
                url.contains('cancel_url')) {
              _onPaymentCancelled();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            if (mounted) {
              context.showSnackBar(
                'Connection error: ${error.description}',
                isError: true,
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  // Listen to Firestore for payment status (handles ITN race condition)
  void _listenToPaymentStatus() {
    final repo = ref.read(paymentRepositoryProvider);
    repo.watchPaymentStatus(widget.investmentId).listen((status) {
      if (!mounted) return;
      if (status == 'committed' && !_isProcessing) {
        _isProcessing = true;
        _navigateToSuccess();
      } else if (status == 'failed') {
        _onPaymentFailed();
      }
    });
  }

  Future<void> _onPaymentSuccess() async {
    if (_isProcessing) return;
    _isProcessing = true;

    setState(() => _isLoading = true);

    // Show processing screen while confirming
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _ProcessingDialog(),
      );
    }

    try {
      await ref.read(paymentNotifierProvider.notifier).confirmPayment(
        paymentIntentId: widget.paymentReferenceId,
        investmentId: widget.investmentId,
      );

      if (mounted) {
        Navigator.of(context).pop(); // dismiss dialog
        _navigateToSuccess();
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // dismiss dialog
        // Even if confirm fails, Firestore listener will catch it
        // Show processing screen and let listener handle navigation
        _showPollingScreen();
      }
    }
  }

  void _showPollingScreen() {
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentPollingScreen(
            investmentId: widget.investmentId,
            paymentReferenceId: widget.paymentReferenceId,
          ),
        ),
      );
    }
  }

  void _navigateToSuccess() {
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(
            investmentId: widget.investmentId,
          ),
        ),
      );
    }
  }

  void _onPaymentCancelled() {
    if (mounted) {
      context.showSnackBar('Payment cancelled', isError: true);
      Navigator.of(context).pop();
    }
  }

  void _onPaymentFailed() {
    if (mounted) {
      context.showSnackBar('Payment failed. Please try again.', isError: true);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        title: const Text(
          'Secure Payment',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppTheme.textSecondary),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Cancel Payment?'),
                content: const Text(
                  'Are you sure you want to cancel this payment? Your investment will not be processed.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Continue Payment'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context);
                    },
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: AppTheme.error),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        // Security indicator
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 10),
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.successLight,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock, color: AppTheme.success, size: 12),
                SizedBox(width: 4),
                Text(
                  'Secure',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primary,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Payment polling screen (handles ITN race condition) ───────
class PaymentPollingScreen extends ConsumerStatefulWidget {
  final String investmentId;
  final String paymentReferenceId;

  const PaymentPollingScreen({
    super.key,
    required this.investmentId,
    required this.paymentReferenceId,
  });

  @override
  ConsumerState<PaymentPollingScreen> createState() =>
      _PaymentPollingScreenState();
}

class _PaymentPollingScreenState
    extends ConsumerState<PaymentPollingScreen> {
  @override
  void initState() {
    super.initState();
    // Listen to Firestore for status update
    final repo = ref.read(paymentRepositoryProvider);
    repo.watchPaymentStatus(widget.investmentId).listen((status) {
      if (!mounted) return;
      if (status == 'committed') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PaymentSuccessScreen(
              investmentId: widget.investmentId,
            ),
          ),
        );
      } else if (status == 'failed') {
        context.showSnackBar(
            'Payment failed. Please try again.', isError: true);
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(
                    color: AppTheme.primary,
                    strokeWidth: 3,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Confirming Payment',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'We are verifying your payment with the provider.\nThis usually takes a few seconds.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppTheme.primary, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Do not close the app. Your investment is being verified and recorded on the blockchain.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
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
      ),
    );
  }
}

// ── Payment success screen ────────────────────────────────────
class PaymentSuccessScreen extends ConsumerWidget {
  final String investmentId;

  const PaymentSuccessScreen({
    super.key,
    required this.investmentId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              // Success icon
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: AppTheme.greenGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.secondary.withValues(alpha: 0.4),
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
              const SizedBox(height: 24),
              const Text(
                'Investment Confirmed',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your payment was successful and your investment has been recorded.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              // Investment ID card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Investment ID',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          investmentId.substring(0, 8).toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Status',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '✓ Committed',
                          style: TextStyle(
                            color: AppTheme.success,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Blockchain',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'Recording on Ethereum...',
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Legal note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Investment submitted successfully. Transaction recorded on the Ethereum blockchain. This investment is subject to platform terms and conditions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              // Return to dashboard
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go('/dashboard'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Return to Dashboard',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Processing dialog ─────────────────────────────────────────
class _ProcessingDialog extends StatelessWidget {
  const _ProcessingDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: 20),
            Text(
              'Confirming Payment',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Please wait...',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}