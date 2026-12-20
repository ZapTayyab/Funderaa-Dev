import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/storage/device_preferences.dart';
import '../../../../core/theme/funderaa_colors.dart';
import '../../../../core/theme/funderaa_typography.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../auth/presentation/widgets/auth_backdrop.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _ambientController;
  int _index = 0;

  static const _slides = [
    _SlideData(
      title: 'Fund startups with dual-ledger clarity',
      subtitle:
          'Back admin-vetted ventures with instant payment tracking and immutable Ethereum Sepolia audit receipts.',
      kind: _SlideKind.ledger,
    ),
    _SlideData(
      title: 'Pay seamlessly with Safepay or bank proof',
      subtitle:
          'Use automated Safepay sandbox checkout for instant escrow updates, or submit manual bank proof anytime as a fallback.',
      kind: _SlideKind.transfer,
    ),
    _SlideData(
      title: 'Track ownership and profits in one place',
      subtitle:
          'Monitor live round progress, basis-point stakes, and blockchain-verified profit payouts from your phone.',
      kind: _SlideKind.scenarios,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4800),
    )..repeat();
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_index < _slides.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    await ref.read(onboardingControllerProvider.notifier).markSeen();
    if (!mounted) return;
    context.go(ref.read(authNotifierProvider).isAuthenticated
        ? RouteNames.dashboard
        : RouteNames.login);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      backgroundColor: FunderaaColors.canvasPearl,
      body: AuthBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 16, 0),
                child: Row(
                  children: [
                    const FunderaaMark(size: 18),
                    const SizedBox(width: 9),
                    Text(
                      'Funderaa',
                      style: FunderaaTypography.sectionTitle.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const Spacer(),
                    if (_index < _slides.length - 1)
                      TextButton(
                        onPressed: _finish,
                        child: Text(
                          'Skip',
                          style: FunderaaTypography.caption.copyWith(
                            color: FunderaaColors.mutedLabel,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemCount: _slides.length,
                  itemBuilder: (context, i) => _SlideArtwork(
                    data: _slides[i],
                    animation: _ambientController,
                    reduceMotion: reduceMotion,
                  ),
                ),
              ),
              GlassCard(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                opacity: 0.82,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: Column(
                        key: ValueKey(_index),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_slides[_index].title, style: FunderaaTypography.h2),
                          const SizedBox(height: 9),
                          Text(
                            _slides[_index].subtitle,
                            style: FunderaaTypography.body.copyWith(fontSize: 13.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: const EdgeInsets.only(right: 7),
                            width: i == _index ? 22 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? FunderaaColors.obsidianCharcoal
                                  : const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _next,
                        child: Text(
                          _index == _slides.length - 1 ? 'Get Started' : 'Continue',
                        ),
                      ),
                    ),
                    if (_index == _slides.length - 1) ...[
                      const SizedBox(height: 5),
                      Center(
                        child: TextButton(
                          onPressed: _finish,
                          child: const Text('I already have an account'),
                        ),
                      ),
                    ],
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

enum _SlideKind { ledger, transfer, scenarios }

class _SlideData {
  const _SlideData({
    required this.title,
    required this.subtitle,
    required this.kind,
  });

  final String title;
  final String subtitle;
  final _SlideKind kind;
}

class _SlideArtwork extends StatelessWidget {
  const _SlideArtwork({
    required this.data,
    required this.animation,
    required this.reduceMotion,
  });

  final _SlideData data;
  final Animation<double> animation;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 10),
      child: switch (data.kind) {
        _SlideKind.ledger => _LedgerArtwork(
            animation: animation,
            reduceMotion: reduceMotion,
          ),
        _SlideKind.transfer => _TransferArtwork(
            animation: animation,
            reduceMotion: reduceMotion,
          ),
        _SlideKind.scenarios => _ScenarioArtwork(animation: animation),
      },
    );
  }
}

class _LedgerArtwork extends StatelessWidget {
  const _LedgerArtwork({required this.animation, required this.reduceMotion});

  final Animation<double> animation;
  final bool reduceMotion;

  static const _tokens = [
    ('\$', FunderaaColors.obsidianCharcoal),
    ('₮', FunderaaColors.tetherTeal),
    ('Ξ', Color(0xFF1E293B)),
    ('₿', FunderaaColors.obsidianCharcoal),
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = reduceMotion ? 0.25 : animation.value;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 260,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 222,
                      height: 70,
                      decoration: BoxDecoration(
                        gradient: FunderaaColors.obsidianPill,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                            spreadRadius: -8,
                          ),
                        ],
                      ),
                    ),
                    for (var i = 0; i < _tokens.length; i++)
                      Positioned(
                        left: 44 + (((t * 1.6 + i / _tokens.length) % 1.0) * 146),
                        child: Transform.translate(
                          offset: Offset(0, (i.isEven ? -1 : 1) * 62),
                          child: _FloatingToken(
                            symbol: _tokens[i].$1,
                            color: _tokens[i].$2,
                            delay: i,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: FunderaaColors.successGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Sepolia Receipt · Verified',
                              style: FunderaaTypography.caption.copyWith(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingToken extends StatelessWidget {
  const _FloatingToken({
    required this.symbol,
    required this.color,
    required this.delay,
  });

  final String symbol;
  final Color color;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 55,
      height: 55,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.12),
            blurRadius: 24,
            offset: Offset(0, 12 + delay.toDouble()),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Text(
        symbol,
        style: TextStyle(
          color: color,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TransferArtwork extends StatelessWidget {
  const _TransferArtwork({required this.animation, required this.reduceMotion});

  final Animation<double> animation;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = reduceMotion ? 0.0 : animation.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            FittedBox(
              child: Text(
                'GLOBAL TRANSFER',
                style: TextStyle(
                  fontSize: 74,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -4,
                  color: FunderaaColors.wordmarkGhost.withValues(alpha: 0.8),
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(-44, -6 + 8 * (1 - (2 * t - 1).abs())),
              child: Transform.rotate(
                angle: -0.13,
                child: const _TransferCard(
                  title: 'Safepay Sandbox',
                  subtitle: 'PKR · Automated escrow',
                  accent: FunderaaColors.cobaltAccent,
                  icon: Icons.bolt_rounded,
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(52, 34 - 6 * (1 - (2 * t - 1).abs())),
              child: Transform.rotate(
                angle: 0.10,
                child: const _TransferCard(
                  title: 'USDC / ETH',
                  subtitle: 'On-chain proof',
                  accent: FunderaaColors.tetherTeal,
                  icon: Icons.link_rounded,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 185,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.14),
            blurRadius: 32,
            offset: const Offset(0, 18),
            spreadRadius: -10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: 20),
          Text(title, style: FunderaaTypography.sectionTitle.copyWith(fontSize: 14)),
          const SizedBox(height: 3),
          Text(subtitle, style: FunderaaTypography.caption.copyWith(fontSize: 10.5)),
        ],
      ),
    );
  }
}

class _ScenarioArtwork extends StatefulWidget {
  const _ScenarioArtwork({required this.animation});

  final Animation<double> animation;

  @override
  State<_ScenarioArtwork> createState() => _ScenarioArtworkState();
}

class _ScenarioArtworkState extends State<_ScenarioArtwork> {
  final ScrollController _controller = ScrollController();
  int _current = 0;
  Timer? _timer;

  static const _scenarios = [
    ('Investors', 'Vetted rounds & basis points', Icons.trending_up_rounded),
    ('Founders', 'Launch rounds transparently', Icons.rocket_launch_outlined),
    ('Organizations', 'Escrow & audit trails', Icons.account_balance_outlined),
    ('Family & Friends', 'Private co-investment tracking', Icons.people_outline),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!mounted || !_controller.hasClients) return;
      _current = (_current + 1) % _scenarios.length;
      _controller.animateTo(
        _current * 174,
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _controller,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          children: [
            for (final item in _scenarios) ...[
              Container(
                width: 158,
                height: 196,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.09),
                      blurRadius: 26,
                      offset: const Offset(0, 16),
                      spreadRadius: -10,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 64,
                      decoration: BoxDecoration(
                        color: FunderaaColors.obsidianCharcoal,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(item.$3, color: Colors.white, size: 26),
                      ),
                    ),
                    const Spacer(),
                    Text(item.$1, style: FunderaaTypography.sectionTitle.copyWith(fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      item.$2,
                      style: FunderaaTypography.caption.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
            ],
          ],
        ),
      ),
    );
  }
}
