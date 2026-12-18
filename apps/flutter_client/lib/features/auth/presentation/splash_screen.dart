import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../domain/auth_notifier.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/storage/device_preferences.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  bool _isChecking = true;
  bool _showOnboarding = false;

  late AnimationController _masterCtrl;
  late AnimationController _auroraCtrl;

  late Animation<double> _iconScale;
  late Animation<double> _shimmerProgress;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;
  late Animation<double> _contentOpacity;
  late Animation<Offset> _contentSlide;
  late Animation<double> _cardOpacity;
  late Animation<Offset> _cardSlide;

  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardData(
      title: 'Launch Your Startup',
      subtitle:
          'Build your profile, pitch to investors, and raise the capital you need to scale faster.',
    ),
    _OnboardData(
      title: 'Invest With Confidence',
      subtitle:
          'Discover vetted high-potential startups and diversify your portfolio with ease.',
    ),
    _OnboardData(
      title: 'Blockchain Secured',
      subtitle:
          'Every investment is recorded immutably on the Ethereum blockchain. Fully transparent.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkFirstLaunch();
  }

  void _checkFirstLaunch() {
    final hasSeenOnboarding =
        ref.read(onboardingControllerProvider).hasSeenOnboarding;

    if (hasSeenOnboarding) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigate());
      return;
    }

    if (!mounted) return;
    setState(() {
      _isChecking = false;
      _showOnboarding = true;
    });
    _setupAnimations();
    _masterCtrl.forward();
  }

  void _setupAnimations() {
    _masterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));

    _auroraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    // Phase 1: Icon (0-490ms)
    _iconScale = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOutBack),
    ));

    // Phase 1b: Shimmer passes over once (280-840ms)
    _shimmerProgress =
        Tween<double>(begin: -1.0, end: 2.0).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.2, 0.6, curve: Curves.easeInOut),
    ));

    // Phase 2: Text fades in from below (490-910ms)
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.35, 0.65, curve: Curves.decelerate),
    ));

    _textSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.35, 0.65, curve: Curves.decelerate),
    ));

    // Phase 3a: Stats wipe open (630-1050ms)
    _contentOpacity =
        Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.45, 0.75, curve: Curves.easeOut),
    ));

    _contentSlide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.45, 0.75, curve: Curves.easeOutCubic),
    ));

    // Phase 3b: Card stagger delay (770-1190ms)
    _cardOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.55, 0.85, curve: Curves.easeOut),
    ));

    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.55, 0.85, curve: Curves.easeOutCubic),
    ));
  }

  @override
  void dispose() {
    if (_showOnboarding) {
      _masterCtrl.dispose();
      _auroraCtrl.dispose();
      _pageCtrl.dispose();
    }
    super.dispose();
  }

  void _navigate() {
    if (!mounted) return;
    final auth = ref.read(authNotifierProvider);
    if (auth.isLoading) {
      Future.delayed(const Duration(milliseconds: 50), _navigate);
      return;
    }
    context.go(auth.isAuthenticated ? RouteNames.dashboard : RouteNames.login);
  }

  Future<void> _completeOnboarding() async {
    await ref.read(onboardingControllerProvider.notifier).markSeen();
    _navigate();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageCtrl.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0E1A),
        body: SizedBox.shrink(),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        children: [
          // Stunning Apple-style Aurora / Mesh Gradient Background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _auroraCtrl,
              builder: (context, child) {
                final t = _auroraCtrl.value * 2 * math.pi;
                final size = MediaQuery.of(context).size;
                return Stack(
                  children: [
                    // Core dark background
                    Container(color: const Color(0xFF0A0E1A)),

                    // Orb 1: Electric Blue
                    Positioned(
                      left: size.width * 0.5 + math.cos(t) * 120 - 250,
                      top: size.height * 0.3 + math.sin(t) * 80 - 250,
                      child: Container(
                        width: 500,
                        height: 500,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFF1E60FF).withOpacity(0.45),
                              const Color(0xFF1E60FF).withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Orb 2: Deep Purple
                    Positioned(
                      right:
                          size.width * 0.5 + math.cos(t + math.pi) * 150 - 300,
                      bottom: size.height * 0.2 +
                          math.sin(t + math.pi / 2) * 100 -
                          300,
                      child: Container(
                        width: 600,
                        height: 600,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFF7B2FBE).withOpacity(0.35),
                              const Color(0xFF7B2FBE).withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Orb 3: Cyan/Teal
                    Positioned(
                      left: size.width * 0.2 +
                          math.cos(t + math.pi / 1.5) * 80 -
                          200,
                      top: size.height * 0.6 +
                          math.sin(t - math.pi / 3) * 150 -
                          200,
                      child: Container(
                        width: 400,
                        height: 400,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFF00B4D8).withOpacity(0.25),
                              const Color(0xFF00B4D8).withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),
                  // Phase 1: Animated Icon
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _iconScale.value,
                        child: ShaderMask(
                          shaderCallback: (bounds) {
                            return LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.transparent,
                                Colors.white.withOpacity(0.8),
                                Colors.transparent,
                              ],
                              stops: [
                                _shimmerProgress.value - 0.2,
                                _shimmerProgress.value,
                                _shimmerProgress.value + 0.2,
                              ],
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.srcATop,
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E60FF).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.rocket_launch_rounded,
                              size: 36,
                              color: Color(0xFF1E60FF),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  // Phase 2: Animated Text
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (context, child) {
                      return FadeTransition(
                        opacity: _textOpacity,
                        child: SlideTransition(
                          position: _textSlide,
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      'Funderaa',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                  // Phase 3a: Stats
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (context, child) {
                      return FadeTransition(
                        opacity: _contentOpacity,
                        child: SlideTransition(
                          position: _contentSlide,
                          child: child,
                        ),
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStat('500+', 'Startups'),
                        Container(
                            width: 1,
                            height: 32,
                            color: Colors.white.withOpacity(0.1)),
                        _buildStat('\$2M+', 'Raised'),
                        Container(
                            width: 1,
                            height: 32,
                            color: Colors.white.withOpacity(0.1)),
                        _buildStat('1K+', 'Investors'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                  // Phase 3b: Onboarding Card
                  AnimatedBuilder(
                    animation: _masterCtrl,
                    builder: (context, child) {
                      return FadeTransition(
                        opacity: _cardOpacity,
                        child: SlideTransition(
                          position: _cardSlide,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: const Color(0xFF111624),
                        borderRadius: BorderRadius.circular(24),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.05)),
                      ),
                      child: Stack(
                        children: [
                          PageView.builder(
                            controller: _pageCtrl,
                            onPageChanged: (i) =>
                                setState(() => _currentPage = i),
                            itemCount: _pages.length,
                            itemBuilder: (context, i) =>
                                _OnboardPage(data: _pages[i]),
                          ),
                          Positioned(
                            bottom: 24,
                            left: 24,
                            right: 24,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Dots
                                Row(
                                  children: List.generate(
                                    _pages.length,
                                    (i) => AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      margin: const EdgeInsets.only(right: 6),
                                      height: 6,
                                      width: _currentPage == i ? 20 : 6,
                                      decoration: BoxDecoration(
                                        color: _currentPage == i
                                            ? const Color(0xFF1E60FF)
                                            : Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                ),
                                // Next / Complete Button
                                GestureDetector(
                                  onTap: _nextPage,
                                  behavior: HitTestBehavior.opaque,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E60FF),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _currentPage == _pages.length - 1
                                          ? 'Get Started'
                                          : 'Next',
                                      style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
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
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.4),
          ),
        ),
      ],
    );
  }
}

class _OnboardData {
  final String title;
  final String subtitle;
  const _OnboardData({required this.title, required this.subtitle});
}

class _OnboardPage extends StatelessWidget {
  final _OnboardData data;
  const _OnboardPage({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.title,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.subtitle,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.white.withOpacity(0.5),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
