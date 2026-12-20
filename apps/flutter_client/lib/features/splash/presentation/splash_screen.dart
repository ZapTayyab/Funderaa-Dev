import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/storage/device_preferences.dart';
import '../../../../core/theme/funderaa_colors.dart';
import '../../../../core/theme/funderaa_typography.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../auth/presentation/widgets/auth_backdrop.dart';

/// Pearl-canvas splash with a Swiss-geometric frame and liquid wordmark.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _navigationTimer;
  bool _didNavigate = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _controller.value = 1;
      _navigationTimer = Timer(const Duration(milliseconds: 600), _navigate);
    } else {
      _controller.forward();
      _navigationTimer = Timer(const Duration(milliseconds: 2200), _navigate);
    }
  }

  Future<void> _navigate() async {
    if (!mounted || _didNavigate) return;
    final onboarding = ref.read(onboardingControllerProvider);
    if (!onboarding.hasCompletedOnboarding) {
      _didNavigate = true;
      context.go(RouteNames.onboarding);
      return;
    }

    final auth = ref.read(authNotifierProvider);
    if (auth.isLoading) {
      _navigationTimer = Timer(const Duration(milliseconds: 120), _navigate);
      return;
    }
    _didNavigate = true;
    context.go(auth.isAuthenticated ? RouteNames.dashboard : RouteNames.login);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      backgroundColor: FunderaaColors.canvasPearl,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: FunderaaColors.pearlRadial),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _SplashFramePainter())),
            SafeArea(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value;
                  final frameOpacity = Curves.easeOut.transform((t / 0.22).clamp(0.0, 1.0));
                  final markT = CurvedAnimation(
                    parent: _controller,
                    curve: const Interval(0.18, 0.41, curve: Curves.easeOutCubic),
                  ).value;
                  final fill = reduceMotion
                      ? 0.68
                      : CurvedAnimation(
                          parent: _controller,
                          curve: const Interval(0.11, 0.70, curve: Curves.easeInOutCubic),
                        ).value *
                          0.68;
                  return Opacity(
                    opacity: t == 0 ? 0 : frameOpacity,
                    child: Transform.translate(
                      offset: Offset(0, (1 - frameOpacity) * 12),
                      child: Column(
                        children: [
                          const Spacer(flex: 3),
                          Opacity(
                            opacity: markT,
                            child: Transform.scale(
                              scale: 0.94 + markT * 0.06,
                              child: const FunderaaMark(size: 34),
                            ),
                          ),
                          const SizedBox(height: 42),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _LiquidWordmark(
                              fill: fill,
                              phase: reduceMotion ? 0.35 : t * 4.2,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Opacity(
                            opacity: markT,
                            child: Text(
                              'Dual-Ledger Venture Funding',
                              style: FunderaaTypography.caption.copyWith(
                                fontSize: 13,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                          const Spacer(flex: 4),
                          _ProgressTrack(progress: t),
                          const SizedBox(height: 36),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidWordmark extends StatelessWidget {
  const _LiquidWordmark({required this.fill, required this.phase});

  final double fill;
  final double phase;

  @override
  Widget build(BuildContext context) {
    final style = FunderaaTypography.wordmark.copyWith(
      fontSize: 144,
      color: FunderaaColors.wordmarkGhost,
    );
    final waveOffset = math.sin(phase * math.pi * 2) * 0.025;
    final level = (1 - fill) + waveOffset;
    return FittedBox(
      fit: BoxFit.fitWidth,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text('FUNDERAA', maxLines: 1, style: style),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [
                  Color(0x003B82F6),
                  Color(0xB393C5FD),
                  FunderaaColors.cobaltAccent,
                  FunderaaColors.cobaltDeep,
                  Color(0xFF1E293B),
                  Color(0xFF111827),
                ],
                stops: [
                  (level - 0.16).clamp(0.0, 1.0),
                  (level - 0.04).clamp(0.0, 1.0),
                  (level + 0.02).clamp(0.0, 1.0),
                  (level + 0.16).clamp(0.0, 1.0),
                  (level + 0.28).clamp(0.0, 1.0),
                  1.0,
                ],
              ).createShader(bounds);
            },
            child: Text(
              'FUNDERAA',
              maxLines: 1,
              style: style.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 4,
      decoration: BoxDecoration(
        color: FunderaaColors.obsidianCharcoal,
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: (0.08 + progress * 0.92).clamp(0.08, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

class _SplashFramePainter extends CustomPainter {
  const _SplashFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final muted = Paint()..color = const Color(0xFFE6E9EE);
    final white = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..color = FunderaaColors.cobaltAccent.withValues(alpha: 0.12);

    final r = math.min(size.width, size.height) * 0.52;
    canvas.drawCircle(const Offset(0, 0), r, muted);
    canvas.drawCircle(const Offset(0, 0), r - 32, white);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.1, size.height * 0.14), radius: r * 0.8),
      math.pi * 0.1,
      math.pi * 0.45,
      false,
      arc,
    );

    canvas.drawCircle(Offset(size.width + 12, size.height + 8), r * 0.86, muted);
    canvas.drawCircle(Offset(size.width + 12, size.height + 8), r * 0.60, white);

    final diamond = Path()
      ..moveTo(size.width - 42, 42)
      ..lineTo(size.width - 14, 70)
      ..lineTo(size.width - 42, 98)
      ..lineTo(size.width - 70, 70)
      ..close();
    canvas.drawPath(diamond, white);
    canvas.drawPath(
      diamond,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = FunderaaColors.obsidianCharcoal.withValues(alpha: 0.08),
    );

    final hairline = Paint()
      ..color = FunderaaColors.obsidianCharcoal.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width * 0.06, size.height * 0.84),
      Offset(size.width * 0.34, size.height * 0.56),
      hairline,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashFramePainter oldDelegate) => false;
}
