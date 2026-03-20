import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/auth_notifier.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() =>
      _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _masterCtrl;
  late AnimationController _particleCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _orbitCtrl;

  // Animations
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _contentOpacity;
  late Animation<Offset> _contentSlide;

  // Onboarding
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardData(
      icon: Icons.rocket_launch_rounded,
      title: 'Launch Your Startup',
      subtitle:
          'Build your profile, pitch to investors, and raise the capital you need to scale faster.',
      gradient: AppTheme.primaryGradient,
    ),
    _OnboardData(
      icon: Icons.trending_up_rounded,
      title: 'Invest With Confidence',
      subtitle:
          'Discover vetted high-potential startups and diversify your portfolio with ease.',
      gradient: AppTheme.greenGradient,
    ),
    _OnboardData(
      icon: Icons.link_rounded,
      title: 'Blockchain Secured',
      subtitle:
          'Every investment is recorded immutably on the Ethereum blockchain. Fully transparent.',
      gradient: AppTheme.blockchainGradient,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _masterCtrl.forward();
  }

  void _setupAnimations() {
    _masterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _logoScale = TweenSequence([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
    ]).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.0, 0.5),
    ));

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.0, 0.35, curve: Curves.easeIn),
    ));

    _contentOpacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.4, 0.8, curve: Curves.easeIn),
    ));

    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.4, 0.82, curve: Curves.easeOut),
    ));
  }

  @override
  void dispose() {
    _masterCtrl.dispose();
    _particleCtrl.dispose();
    _pulseCtrl.dispose();
    _orbitCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _navigate() {
  if (!mounted) return;
  // Wait for auth to resolve before navigating
  final auth = ref.read(authNotifierProvider);
  if (auth.isLoading) {
    // Auth still loading, wait a moment
    Future.delayed(const Duration(milliseconds: 500), _navigate);
    return;
  }
  context.go(
    auth.isAuthenticated ? RouteNames.dashboard : RouteNames.login,
  );
}

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOut,
      );
    } else {
      _navigate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.entryGradient,
        ),
        child: Stack(
          children: [
            // Background grid
            CustomPaint(
              painter: _GridPainter(),
              size: size,
            ),

            // Floating particles
            AnimatedBuilder(
              animation: _particleCtrl,
              builder: (_, __) => CustomPaint(
                painter:
                    _ParticlePainter(_particleCtrl.value),
                size: size,
              ),
            ),

            // Glow orbs
            Positioned(
              top: -80,
              right: -80,
              child: _GlowOrb(
                size: 300,
                color: AppTheme.primary.withOpacity(0.18),
              ),
            ),
            Positioned(
              bottom: size.height * 0.18,
              left: -100,
              child: _GlowOrb(
                size: 320,
                color: AppTheme.secondary.withOpacity(0.10),
              ),
            ),
            Positioned(
              top: size.height * 0.42,
              right: size.width * 0.05,
              child: _GlowOrb(
                size: 140,
                color: const Color(0xFF7B2FBE)
                    .withOpacity(0.08),
              ),
            ),

            // Main content
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 32),

                  // ── Logo ───────────────────────────────
                  AnimatedBuilder(
                    animation: Listenable.merge([
                      _masterCtrl,
                      _pulseCtrl,
                      _orbitCtrl,
                    ]),
                    builder: (_, __) => Opacity(
                      opacity: _logoOpacity.value.clamp(
                          0.0, 1.0),
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: _LogoWidget(
                          pulseScale: (Tween<double>(
                                    begin: 0.94,
                                    end: 1.06,
                                  )
                                      .animate(CurvedAnimation(
                                    parent: _pulseCtrl,
                                    curve: Curves.easeInOut,
                                  )))
                              .value,
                          orbitAngle:
                              (Tween<double>(
                                        begin: 0.0,
                                        end: 2 * pi,
                                      )
                                          .animate(
                                              CurvedAnimation(
                                    parent: _orbitCtrl,
                                    curve: Curves.linear,
                                  )))
                                  .value,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Brand name ─────────────────────────
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (_, __) => FadeTransition(
                      opacity: _contentOpacity,
                      child: SlideTransition(
                        position: _contentSlide,
                        child: Column(
                          children: [
                            // App name
                            RichText(
                              text: const TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Funder',
                                    style: TextStyle(
                                      fontSize: 38,
                                      fontWeight:
                                          FontWeight.w300,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'aa',
                                    style: TextStyle(
                                      fontSize: 38,
                                      fontWeight:
                                          FontWeight.w800,
                                      color:
                                          AppTheme.primary,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Tagline
                            Text(
                           'CONNECT  ·  FUND  ·  GROW',
                            style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 11,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w400,
                            ),
                           ),

                            const SizedBox(height: 18),

                            // Feature badges
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: const [
                                _Badge(
                                  icon: Icons.link_rounded,
                                  label: 'Blockchain',
                                  gradient: AppTheme
                                      .blockchainGradient,
                                ),
                                SizedBox(width: 8),
                                _Badge(
                                  icon: Icons.shield_outlined,
                                  label: 'Secure',
                                  gradient:
                                      AppTheme.greenGradient,
                                ),
                                SizedBox(width: 8),
                                _Badge(
                                  icon: Icons.bolt_rounded,
                                  label: 'Fast',
                                  gradient:
                                      AppTheme.goldGradient,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Stats bar ──────────────────────────
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (_, __) => FadeTransition(
                      opacity: _contentOpacity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 24,
                          ),
                          decoration: BoxDecoration(
                            color:
                                Colors.white.withOpacity(0.05),
                            borderRadius:
                                BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white
                                  .withOpacity(0.08),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceEvenly,
                            children: [
                              _Stat('500+', 'Startups'),
                              _VertLine(),
                              _Stat('\$2M+', 'Raised'),
                              _VertLine(),
                              _Stat('1K+', 'Investors'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Onboarding cards ───────────────────
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (_, __) => FadeTransition(
                      opacity: _contentOpacity,
                      child: SizedBox(
                        height: 138,
                        child: PageView.builder(
                          controller: _pageCtrl,
                          onPageChanged: (i) => setState(
                              () => _currentPage = i),
                          itemCount: _pages.length,
                          itemBuilder: (_, i) =>
                              _OnboardCard(
                                  page: _pages[i]),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Page dots ──────────────────────────
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (_, __) => FadeTransition(
                      opacity: _contentOpacity,
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: List.generate(
                          _pages.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(
                                milliseconds: 280),
                            curve: Curves.easeOut,
                            margin:
                                const EdgeInsets.symmetric(
                                    horizontal: 3),
                            width:
                                _currentPage == i ? 22 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(999),
                              color: _currentPage == i
                                  ? AppTheme.primary
                                  : Colors.white
                                      .withOpacity(0.2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // ── Skip / Next buttons ────────────────
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (_, __) => FadeTransition(
                      opacity: _contentOpacity,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          0,
                          24,
                          MediaQuery.of(context)
                                  .padding
                                  .bottom +
                              20,
                        ),
                        child: Row(
                          children: [
                            // Skip button
                            _SkipButton(onTap: _navigate),

                            const Spacer(),

                            // Next / Get Started
                            _NextButton(
                              isLast: _currentPage ==
                                  _pages.length - 1,
                              onTap: _nextPage,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────
class _OnboardData {
  final IconData icon;
  final String title;
  final String subtitle;
  final LinearGradient gradient;

  const _OnboardData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
  });
}

// ── Onboarding card ───────────────────────────────────────────
class _OnboardCard extends StatelessWidget {
  final _OnboardData page;
  const _OnboardCard({required this.page});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.055),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          // Icon container
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: page.gradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: page.gradient.colors.first
                      .withOpacity(0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              page.icon,
              color: Colors.white,
              size: 28,
            ),
          ),

          const SizedBox(width: 16),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  page.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  page.subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.52),
                    fontSize: 12,
                    height: 1.45,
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

// ── Logo with orbit rings ─────────────────────────────────────
class _LogoWidget extends StatelessWidget {
  final double pulseScale;
  final double orbitAngle;

  const _LogoWidget({
    required this.pulseScale,
    required this.orbitAngle,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      height: 156,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer orbit
          Transform.rotate(
            angle: orbitAngle,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primary.withOpacity(0.22),
                  width: 1,
                ),
              ),
              child: Stack(
                children: [
                  // Orbiting dot
                  Positioned(
                    top: 5,
                    left: 65,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.secondary,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.secondary,
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Inner orbit (counter-rotating)
          Transform.rotate(
            angle: -orbitAngle * 1.6,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.07),
                  width: 1,
                ),
              ),
            ),
          ),

          // Pulse glow
          Transform.scale(
            scale: pulseScale,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.primary.withOpacity(0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Core logo circle
          Container(
            width: 78,
            height: 78,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: Color(0x661A73E8),
                  blurRadius: 28,
                  spreadRadius: 4,
                ),
                BoxShadow(
                  color: Color(0x221A73E8),
                  blurRadius: 50,
                  spreadRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.rocket_launch_rounded,
              size: 38,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Skip button ───────────────────────────────────────────────
class _SkipButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SkipButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          child: Text(
            'Skip',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
}

// ── Next / Get Started button ─────────────────────────────────
class _NextButton extends StatelessWidget {
  final bool isLast;
  final VoidCallback onTap;
  const _NextButton({required this.isLast, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 26,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.4),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isLast ? 'Get Started' : 'Next',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                isLast
                    ? Icons.arrow_forward_rounded
                    : Icons.chevron_right_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      );
}

// ── Small supporting widgets ──────────────────────────────────
class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final LinearGradient gradient;

  const _Badge({
    required this.icon,
    required this.label,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 11),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.primary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.42),
              fontSize: 11,
            ),
          ),
        ],
      );
}

class _VertLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 28,
        color: Colors.white.withOpacity(0.1),
      );
}

// ── Custom painters ───────────────────────────────────────────
class _ParticlePainter extends CustomPainter {
  final double progress;
  _ParticlePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 36; i++) {
      final x = (i * 137.508 % size.width +
              progress * ((i % 7) - 3) * 11) %
          size.width;
      final y = (i * 97.3 % size.height +
              progress * ((i % 5) - 2) * 8) %
          size.height;
      final opacity = 0.05 + (i % 5) * 0.025;
      paint.color = Colors.white.withOpacity(opacity);
      canvas.drawCircle(
        Offset(x, y),
        1.0 + (i % 3) * 0.7,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => true;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.022)
      ..strokeWidth = 1;
    const spacing = 46.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(
          Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(
          Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, Colors.transparent],
          ),
        ),
      );
}