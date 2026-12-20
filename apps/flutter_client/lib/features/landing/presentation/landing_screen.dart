import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/routing/route_names.dart';
import '../../../shared/widgets/app_install_banner.dart';

// ── Palette ────────────────────────────────────────────────────────────────
const _bg = Color(0xFF07090C);
const _surface = Color(0xFF0D1117);
const _cardBg = Color(0xFF0C1017);
const _border = Color(0xFF1E293B);
const _borderSoft = Color(0xFF334155);
const _divider = Color(0xFF1E293B);
const _blue = Color(0xFF3B82F6);
const _blueBright = Color(0xFF60A5FA);
const _muted = Color(0xFF94A3B8);
const _navPillBg = Color(0xFF0D131F);
const _navBorder = Color(0xFF192231);
const _metricBorder = Color(0xFF192231);

const _playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.funderaa.app';

Future<void> _openPlayStore() async {
  final uri = Uri.parse(_playStoreUrl);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    await launchUrl(uri);
  }
}

/// Builds an Inter-based [TextStyle] from the app theme.
///
/// The theme already configures Inter (`AppTheme.lightTheme`), so this avoids
/// triggering a per-widget runtime Google Fonts fetch during layout, which can
/// fail asynchronously when `fonts.gstatic.com` is blocked or unreachable.
TextStyle _inter(
  BuildContext context, {
  double? fontSize,
  FontWeight? fontWeight,
  double? height,
  double? letterSpacing,
  Color? color,
}) {
  final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  return base.copyWith(
    fontSize: fontSize,
    fontWeight: fontWeight,
    height: height,
    letterSpacing: letterSpacing,
    color: color,
  );
}

/// Centered, max-width (1200px) content shell with consistent padding.
Widget _shell({
  required Widget child,
  double horizontal = 24,
  double vertical = 0,
  EdgeInsetsGeometry? padding,
  Alignment alignment = Alignment.center,
}) {
  return Align(
    alignment: alignment,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1200),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: vertical,
              ),
          child: child,
        ),
      ),
    ),
  );
}

Widget _primaryButton(String label, VoidCallback onPressed,
    {bool dense = false}) {
  return FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: _blue,
      foregroundColor: Colors.white,
      minimumSize: const Size(64, 40),
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 16 : 22,
        vertical: dense ? 12 : 16,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
    ),
    child: Text(label),
  );
}

Widget _ghostButton(String label, VoidCallback onPressed,
    {IconData? icon, bool dense = false}) {
  return OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.white.withValues(alpha: 0.04),
      side: const BorderSide(color: _borderSoft),
      minimumSize: const Size(64, 40),
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 16 : 20,
        vertical: dense ? 12 : 16,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16),
          const SizedBox(width: 8),
        ],
        Text(label),
      ],
    ),
  );
}

class LandingScreen extends ConsumerStatefulWidget {
  const LandingScreen({super.key});

  @override
  ConsumerState<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends ConsumerState<LandingScreen> {
  final GlobalKey _heroKey = GlobalKey();
  final GlobalKey _metricsKey = GlobalKey();
  final GlobalKey _focusKey = GlobalKey();
  final GlobalKey _partnershipKey = GlobalKey();
  final GlobalKey _ctaKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  int _activeNavIndex = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateActiveSection);
  }

  GlobalKey _sectionKeyFor(int index) {
    return switch (index) {
      0 => _heroKey,
      1 => _metricsKey,
      2 => _focusKey,
      3 => _partnershipKey,
      _ => _ctaKey,
    };
  }

  void _handleNavTap(int index) {
    final targetContext = _sectionKeyFor(index).currentContext;
    setState(() => _activeNavIndex = index);
    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      alignment: 0.08,
      duration: const Duration(milliseconds: 680),
      curve: Curves.easeOutCubic,
    );
  }

  void _updateActiveSection() {
    var active = 0;
    const anchor = 118.0;
    for (var i = 0; i < 5; i++) {
      final context = _sectionKeyFor(i).currentContext;
      final renderObject = context?.findRenderObject();
      if (renderObject is RenderBox && renderObject.hasSize) {
        final top = renderObject.localToGlobal(Offset.zero).dy;
        if (top <= anchor) active = i;
      }
    }
    if (active != _activeNavIndex && mounted) {
      setState(() => _activeNavIndex = active);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateActiveSection);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Keep the full navigation row off tablet-sized viewports so its
            // links and actions never collide. The compact layout remains
            // intentionally spacious until there is room for every control.
            final wide = constraints.maxWidth >= 1180;
            return Column(
              children: [
                const AppInstallBanner(),
                _Nav(
                  wide: wide,
                  activeIndex: _activeNavIndex,
                  onNavTap: _handleNavTap,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Hero(key: _heroKey, wide: wide),
                        _MetricsSection(key: _metricsKey, wide: wide),
                        _Partnership(key: _partnershipKey, wide: wide),
                        _Focus(key: _focusKey, wide: wide),
                        _Testimonials(wide: wide),
                        _Cta(key: _ctaKey, wide: wide),
                        _Footer(wide: wide),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Navbar ─────────────────────────────────────────────────────────────────
const _navLabels = [
  'Home',
  'How It Works',
  'For Founders',
  'Verification',
];
const _navTargetIndices = [0, 1, 3, 4];

class _Nav extends StatelessWidget {
  final bool wide;
  final int activeIndex;
  final ValueChanged<int> onNavTap;
  const _Nav({
    required this.wide,
    required this.activeIndex,
    required this.onNavTap,
  });

  @override
  Widget build(BuildContext context) {
    final bar = ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: _bg.withValues(alpha: 0.88),
            border: const Border(
              bottom: BorderSide(color: _navBorder),
            ),
          ),
          child: _shell(
            horizontal: wide ? 28 : 20,
            vertical: 18,
            child: Row(
              children: [
                const Text.rich(
                  TextSpan(
                    text: 'Funderaa',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                      letterSpacing: -0.4,
                    ),
                    children: [
                      TextSpan(text: '.', style: TextStyle(color: _blue)),
                    ],
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 20),
                  Flexible(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < _navLabels.length; i++) ...[
                              if (i > 0) const SizedBox(width: 20),
                              _NavLink(
                                _navLabels[i],
                                active: activeIndex == _navTargetIndices[i],
                                onTap: () => onNavTap(_navTargetIndices[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                ] else
                  const Expanded(child: SizedBox()),
                if (wide) ...[
                  TextButton(
                    onPressed: _openPlayStore,
                    style: ButtonStyle(
                      minimumSize: const WidgetStatePropertyAll(Size(64, 40)),
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.hovered)
                            ? Colors.white
                            : _muted,
                      ),
                      overlayColor: WidgetStatePropertyAll(
                        _blue.withValues(alpha: 0.08),
                      ),
                      shape: WidgetStatePropertyAll(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      textStyle: const WidgetStatePropertyAll(
                        TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    child: const Text('Get Android App'),
                  ),
                  const SizedBox(width: 8),
                ],
                _LaunchAppButton(compact: !wide),
              ],
            ),
          ),
        ),
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, -14 * (1 - t)),
          child: child,
        ),
      ),
      child: bar,
    );
  }
}

class _LaunchAppButton extends StatefulWidget {
  final bool compact;
  const _LaunchAppButton({this.compact = false});

  @override
  State<_LaunchAppButton> createState() => _LaunchAppButtonState();
}

class _LaunchAppButtonState extends State<_LaunchAppButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: _hovered ? _blue : _navPillBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _hovered ? _blueBright : _blue),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.go(RouteNames.login),
            borderRadius: BorderRadius.circular(999),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.compact ? 'Launch' : 'Launch App',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: _hovered ? 3 : 0),
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      builder: (context, dx, child) => Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: _blueBright,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavLink(this.label, {this.active = false, required this.onTap});

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final color = active
        ? _blue
        : _hovered
            ? Colors.white
            : _muted;
    final indicatorWidth = active
        ? 28.0
        : _hovered
            ? 18.0
            : 0.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -1.5 : 0, 0),
          transformAlignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
                child: Text(widget.label),
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: indicatorWidth,
                height: 2,
                decoration: BoxDecoration(
                  color: active || _hovered ? _blue : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: _blue.withValues(alpha: 0.55),
                            blurRadius: 6,
                          ),
                        ]
                      : const [],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hero ───────────────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  final bool wide;
  const _Hero({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    final content = _shell(
      alignment: Alignment.topCenter,
      padding: EdgeInsets.only(
        left: wide ? 56 : 24,
        right: wide ? 56 : 24,
        top: wide ? 104 : 48,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _TrustBadge(),
          SizedBox(height: wide ? 50 : 28),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 760 : 1200),
            child: Text.rich(
              const TextSpan(
                children: [
                  TextSpan(
                    text: 'We Are An Innovative\n',
                    style: TextStyle(color: Colors.white),
                  ),
                  TextSpan(
                    text: 'On-Chain Startup\n',
                    style: TextStyle(color: _blue),
                  ),
                  TextSpan(
                    text: 'Investment Platform',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
              style: _inter(
                context,
                fontSize: wide ? 54 : 34,
                height: 1.08,
                letterSpacing: -1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(height: wide ? 18 : 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: const Text(
              'Partnering with founders who share our vision.\n'
              'We fund bold ideas, build lasting value,\n'
              'and shape a smarter tomorrow.',
              style: TextStyle(color: _muted, fontSize: 15, height: 1.55),
            ),
          ),
          if (!wide) const SizedBox(height: 24),
        ],
      ),
    );

    return Container(
      color: _bg,
      constraints: BoxConstraints(minHeight: wide ? 680 : 660),
      child: Stack(
        children: [
          Positioned(
            left: wide ? null : -28,
            right: wide ? 0 : -28,
            top: wide ? 0 : 330,
            bottom: wide ? 0 : null,
            height: wide ? null : 300,
            width: wide ? MediaQuery.sizeOf(context).width * 0.72 : null,
            child: const ColorFiltered(
              colorFilter: ColorFilter.mode(
                Color(0x5907090C),
                BlendMode.darken,
              ),
              child: _AnimatedHeroMap(),
            ),
          ),
          if (wide)
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      stops: [0.0, 0.38, 0.62, 1.0],
                      colors: [
                        _bg,
                        _bg,
                        Color(0xCC07090C),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: wide
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.14, 0.84, 1.0],
                          colors: [_bg, Colors.transparent, Colors.transparent, _bg],
                        )
                      : const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.34, 0.52, 1.0],
                          colors: [_bg, _bg, Color(0xCC07090C), Colors.transparent],
                        ),
                ),
              ),
            ),
          ),
          content,
        ],
      ),
    );
  }
}

class _AnimatedHeroMap extends StatefulWidget {
  const _AnimatedHeroMap();

  @override
  State<_AnimatedHeroMap> createState() => _AnimatedHeroMapState();
}

class _AnimatedHeroMapState extends State<_AnimatedHeroMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = Curves.easeInOut.transform(_controller.value);
        return Transform.scale(
          scale: 1.0 + wave * 0.018,
          alignment: Alignment.centerRight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: _blue.withValues(alpha: 0.10 + wave * 0.12),
                  blurRadius: 28 + wave * 18,
                  spreadRadius: wave * 3,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: Image.asset(
        'assets/images/hero-global-map.png',
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
      ),
    );
  }
}

class _TrustBadge extends StatelessWidget {
  const _TrustBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _blue,
              boxShadow: [
                BoxShadow(
                  color: _blue.withValues(alpha: 0.7),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Trusted by 500+ Global Investors',
            style: TextStyle(
              color: Color(0xFFE2E8F0),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricData {
  final String value;
  final String label;
  const _MetricData(this.value, this.label);
}

const _heroMetrics = <_MetricData>[
  _MetricData('100%', 'Verified Receipts'),
  _MetricData('\$2.4M+', 'Target Funding Rounds'),
  _MetricData('10+', 'Active Startups'),
  _MetricData('24/7', 'Real-Time ROI Tracking'),
];

class _MetricsSection extends StatelessWidget {
  final bool wide;
  const _MetricsSection({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = wide ? 56.0 : 24.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _shell(
          horizontal: horizontalPadding,
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _border,
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        _shell(
          padding: EdgeInsets.only(
            left: horizontalPadding,
            right: horizontalPadding,
            top: 72,
            bottom: 48,
          ),
          child: wide
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _heroMetrics.length; i++) ...[
                        if (i > 0) const SizedBox(width: 18),
                        Expanded(child: _MetricCard(data: _heroMetrics[i])),
                      ],
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _MetricCard(data: _heroMetrics[0])),
                          const SizedBox(width: 14),
                          Expanded(child: _MetricCard(data: _heroMetrics[1])),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _MetricCard(data: _heroMetrics[2])),
                          const SizedBox(width: 14),
                          Expanded(child: _MetricCard(data: _heroMetrics[3])),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatefulWidget {
  final _MetricData data;
  const _MetricCard({required this.data});

  @override
  State<_MetricCard> createState() => _MetricCardState();
}

class _MetricCardState extends State<_MetricCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered ? _blue : _metricBorder,
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.16),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ]
              : const [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              data.value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              data.label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final bool glass;
  const _Pill(this.text, {this.glass = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: glass
            ? Colors.black.withValues(alpha: 0.45)
            : _blue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _blue.withValues(alpha: glass ? 0.45 : 0.30),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!glass) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _blue,
                boxShadow: [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.7),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFFE2E8F0),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _blue.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _blue.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _blue,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _Partnership extends StatelessWidget {
  final bool wide;
  const _Partnership({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    final copy = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          const TextSpan(children: [
            TextSpan(text: 'Navigate ', style: TextStyle(color: Colors.white)),
            TextSpan(text: 'Verified ', style: TextStyle(color: _blue)),
            TextSpan(
                text: 'Startup Funding', style: TextStyle(color: Colors.white)),
          ]),
          style: _inter(
            context,
            fontSize: wide ? 32 : 28,
            fontWeight: FontWeight.w700,
            height: 1.12,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Founders submit their pitch for admin verification, launch structured funding rounds, and distribute returns with a transparent, blockchain-backed record.',
          style: TextStyle(color: _muted, height: 1.6, fontSize: 14),
        ),
        const SizedBox(height: 24),
        _primaryButton('Start Raising', () => context.go(RouteNames.register)),
      ],
    );

    final image = _HoverZoomImage(
      url:
          'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=1000&q=80',
      height: wide ? 340 : 250,
      radius: wide ? 18 : 16,
      bottomFade: true,
      overlay: const _Pill(
        'Admin Vetted • KYC & Smart Contract Verified',
        glass: true,
      ),
    );

    return _shell(
      vertical: 72,
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: image),
                const SizedBox(width: 56),
                Expanded(flex: 5, child: copy),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                image,
                const SizedBox(height: 32),
                copy,
              ],
            ),
    );
  }
}

// ── Focus cards ────────────────────────────────────────────────────────────
class _FocusCardData {
  final String url;
  final String tag;
  final String title;
  final String desc;
  const _FocusCardData(this.url, this.tag, this.title, this.desc);
}

const _focusCards = <_FocusCardData>[
  _FocusCardData(
    'https://images.unsplash.com/photo-1551288049-bebda4e38f71?auto=format&fit=crop&w=800&q=80',
    'DATA & AI',
    'Data & AI Enterprise',
    'Scalable machine learning infrastructure and B2B intelligence platforms.',
  ),
  _FocusCardData(
    'https://images.unsplash.com/photo-1639762681485-074b7f938ba0?auto=format&fit=crop&w=800&q=80',
    'FINTECH & WEB3',
    'Future Fintech & Web3',
    'Decentralized payment rails, smart escrow, and on-chain financial tools.',
  ),
  _FocusCardData(
    'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
    'AUTOMATION',
    'Smart Automation',
    'Next-generation developer tooling, cloud workflows, and industrial IoT.',
  ),
];

class _Focus extends StatelessWidget {
  final bool wide;
  const _Focus({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    return _shell(
      vertical: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            const TextSpan(children: [
              TextSpan(
                  text: 'The Fields We ',
                  style: TextStyle(color: Colors.white)),
              TextSpan(text: 'Focus On', style: TextStyle(color: _blue)),
            ]),
            textAlign: TextAlign.center,
            style: _inter(
              context,
              fontSize: wide ? 36 : 26,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 44),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = _focusCards
                  .map((d) => _FocusCard(data: d))
                  .toList(growable: false);
              if (wide && constraints.maxWidth >= 760) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 20),
                      Expanded(child: cards[i]),
                    ],
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    cards[i],
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  final _FocusCardData data;
  const _FocusCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return _HoverLift(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HoverZoomImage(
              url: data.url,
              height: 210,
              radius: 0,
              bordered: false,
              shadow: false,
              bottomFade: true,
              fadeColor: _surface,
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Tag(data.tag),
                  const SizedBox(height: 12),
                  Text(
                    data.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data.desc,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12.5,
                      height: 1.5,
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

// ── Testimonials ───────────────────────────────────────────────────────────
class _TestimonialData {
  final String quote;
  final String name;
  final String role;
  final String avatarUrl;
  final bool featured;
  const _TestimonialData(
      this.quote, this.name, this.role, this.avatarUrl, this.featured);
}

const _testimonials = <_TestimonialData>[
  _TestimonialData(
    'Raising became clearer and more accountable from day one.',
    'Ayesha Khan',
    'Founder, Lumen Labs',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
    false,
  ),
  _TestimonialData(
    'Funderaa gives me confidence through Ethereum-backed receipts.',
    'Hamza Malik',
    'Seed Investor',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
    true,
  ),
  _TestimonialData(
    'The structure let our team focus on building while capital moved transparently.',
    'Sarah Ahmed',
    'Founder, Gridline',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=200&q=80',
    false,
  ),
];

class _Testimonials extends StatelessWidget {
  final bool wide;
  const _Testimonials({required this.wide});

  @override
  Widget build(BuildContext context) {
    return _shell(
      vertical: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            const TextSpan(children: [
              TextSpan(
                  text: 'See What Our ', style: TextStyle(color: Colors.white)),
              TextSpan(text: 'Community Says', style: TextStyle(color: _blue)),
            ]),
            textAlign: TextAlign.center,
            style: _inter(
              context,
              fontSize: wide ? 36 : 26,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 44),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = _testimonials
                  .map((d) => _TestimonialCard(data: d))
                  .toList(growable: false);
              if (wide && constraints.maxWidth >= 760) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 20),
                      Expanded(child: cards[i]),
                    ],
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    cards[i],
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TestimonialCard extends StatelessWidget {
  final _TestimonialData data;
  const _TestimonialCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return _HoverLift(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: data.featured ? const Color(0xFF0E1522) : _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: data.featured ? _blue : _border,
            width: data.featured ? 1.5 : 1,
          ),
          boxShadow: data.featured
              ? [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.12),
                    blurRadius: 30,
                    offset: const Offset(0, 14),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.format_quote_rounded, color: _blue, size: 26),
            const SizedBox(height: 14),
            Text(
              data.quote,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _Avatar(data.avatarUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.role,
                        style: const TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatefulWidget {
  final String url;
  const _Avatar(this.url);

  @override
  State<_Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<_Avatar> {
  static const double _size = 42;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: SizedBox(
        width: _size,
        height: _size,
        child: ClipOval(
          child: AnimatedScale(
            scale: _hovered ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Image.network(
              widget.url,
              fit: BoxFit.cover,
              width: _size,
              height: _size,
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF172033), Color(0xFF0B1220)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── CTA ────────────────────────────────────────────────────────────────────
class _Cta extends StatelessWidget {
  final bool wide;
  const _Cta({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    return _shell(
      vertical: 72,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF263B5E)),
          boxShadow: [
            BoxShadow(
              color: _blue.withValues(alpha: 0.08),
              blurRadius: 44,
              offset: const Offset(0, 22),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0E1522), Color(0xFF07090C)],
              ),
            ),
            child: CustomPaint(
              painter: const _CtaGeometricPainter(),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.45),
                    radius: 0.95,
                    colors: [Color(0x2E3B82F6), Colors.transparent],
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  vertical: 64,
                  horizontal: wide ? 48 : 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      const TextSpan(children: [
                        TextSpan(
                            text: 'Our Approach To Building The\n',
                            style: TextStyle(color: Colors.white)),
                        TextSpan(
                            text: 'Future Of Investing',
                            style: TextStyle(color: _blue)),
                      ]),
                      textAlign: TextAlign.center,
                      style: _inter(
                        context,
                        fontSize: wide ? 36 : 26,
                        fontWeight: FontWeight.w700,
                        height: 1.12,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: const Text(
                        'Join a more connected way to build the future �?" transparent capital, on-chain receipts, and real-time returns.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 15,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        _primaryButton('Get Started on Web',
                            () => context.go(RouteNames.register)),
                        _ghostButton('Get Android App', _openPlayStore,
                            dense: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CtaGeometricPainter extends CustomPainter {
  const _CtaGeometricPainter();


  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF041338), Color(0xFF071D54)],
        ).createShader(Offset.zero & size),
    );

    canvas.save();
    canvas.translate(size.width * .5, size.height * .5);
    canvas.rotate(-math.pi / 4);
    final bandPaint = Paint()..color = const Color(0x730A2E7A);
    canvas.drawRect(
        Rect.fromLTWH(-size.width, -size.height * .9, size.width * 1.5,
            size.height * .18),
        bandPaint);
    bandPaint.color = const Color(0x99020B24);
    canvas.drawRect(
        Rect.fromLTWH(-size.width, -size.height * .56, size.width * 1.5,
            size.height * .13),
        bandPaint);
    final capsule = Rect.fromLTWH(-size.width * .28, -size.height * .30,
        size.width * 1.13, size.height * .44);
    canvas.drawRRect(
        RRect.fromRectAndRadius(capsule, Radius.circular(capsule.height / 2)),
        Paint()
          ..shader = const LinearGradient(
                  colors: [Color(0xFF0D42B5), Color(0xFF1660EB)])
              .createShader(capsule));
    canvas.drawRect(
        Rect.fromLTWH(-size.width * .3, -size.height * .27, size.width * 1.18,
            size.height * .14),
        Paint()..color = const Color(0x94030D29));
    canvas.drawRect(
        Rect.fromLTWH(-size.width * .1, size.height * .2, size.width * 1.2,
            size.height * .24),
        Paint()..color = const Color(0x8C0C3899));
    canvas.restore();

    final dotsPath = _capsulePath(size);
    canvas.drawPath(dotsPath, Paint()..color = const Color(0x730A2C78));
    canvas.save();
    canvas.clipPath(dotsPath);
    for (var x = size.width * .45; x < size.width + 8; x += 7.5) {
      for (var y = size.height * .48; y < size.height + 8; y += 7.5) {
        final t = ((x / size.width - .48) * .65 + (y / size.height) * .45)
            .clamp(0.0, 1.0);
        canvas.drawCircle(
            Offset(x, y),
            .4 + (2.85 - .4) * t,
            Paint()
              ..color = const Color(0xFF1961E8).withValues(alpha: .18 + .77 * t));
      }
    }
    canvas.restore();

    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x88040C1E), Colors.transparent], radius: .78)
              .createShader(Offset.zero & size));

    canvas.restore();
  }

  Path _capsulePath(Size size) {
    final path = Path();
    final center = Offset(size.width * .72, size.height * .92);
    final radius = size.height * .36;
    path.addOval(Rect.fromCircle(center: center, radius: radius));
    return path;
  }

  @override
  bool shouldRepaint(covariant _CtaGeometricPainter oldDelegate) => false;
}

// ── Footer ─────────────────────────────────────────────────────────────────
class _Footer extends StatelessWidget {
  final bool wide;
  const _Footer({required this.wide});

  @override
  Widget build(BuildContext context) {
    final brand = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text.rich(
          TextSpan(
            text: 'Funderaa',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
            children: [TextSpan(text: '.', style: TextStyle(color: _blue))],
          ),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: const Text(
            'Connect. Fund. Grow. Ethereum-verified startup investing.',
            style: TextStyle(color: _muted, fontSize: 12.5, height: 1.6),
          ),
        ),
        const SizedBox(height: 20),
        const Row(
          children: [
            _SocialIcon(Icons.language),
            SizedBox(width: 10),
            _SocialIcon(Icons.code),
            SizedBox(width: 10),
            _SocialIcon(Icons.share_outlined),
          ],
        ),
      ],
    );

    final linkColumns = wide
        ? const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _FooterColumn('Platform', [
                  'Explore Startups',
                  'For Founders',
                  'How It Works',
                  'Verification',
                ]),
              ),
              Expanded(
                child: _FooterColumn('Resources', [
                  'Smart Receipts',
                  'Profit Distribution',
                  'Android App',
                  'Security',
                ]),
              ),
              Expanded(
                child: _FooterColumn('Legal', [
                  'Privacy Policy',
                  'Terms of Service',
                  'Data Deletion',
                ]),
              ),
            ],
          )
        : const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FooterColumn('Platform', [
                'Explore Startups',
                'For Founders',
                'How It Works',
                'Verification',
              ]),
              SizedBox(height: 28),
              _FooterColumn('Resources', [
                'Smart Receipts',
                'Profit Distribution',
                'Android App',
                'Security',
              ]),
              SizedBox(height: 28),
              _FooterColumn('Legal', [
                'Privacy Policy',
                'Terms of Service',
                'Data Deletion',
              ]),
            ],
          );

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _border)),
      ),
      child: _shell(
        vertical: 56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: brand),
                  const SizedBox(width: 40),
                  Expanded(flex: 6, child: linkColumns),
                ],
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  brand,
                  const SizedBox(height: 36),
                  linkColumns,
                ],
              ),
            const SizedBox(height: 44),
            Container(height: 1, color: _divider),
            const SizedBox(height: 22),
            const Text(
              '© 2026 Funderaa. All rights reserved.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  final String title;
  final List<String> items;
  const _FooterColumn(this.title, this.items);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 16),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Text(
              item,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final IconData icon;
  const _SocialIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.02),
        border: Border.all(color: _border),
      ),
      child: Icon(icon, size: 17, color: _muted),
    );
  }
}

// ── Shared interaction widgets ─────────────────────────────────────────────
class _HoverZoomImage extends StatefulWidget {
  final String url;
  final double height;
  final double radius;
  final Widget? overlay;
  final bool bottomFade;
  final bool bordered;
  final bool shadow;
  final Color fadeColor;

  const _HoverZoomImage({
    required this.url,
    required this.height,
    this.radius = 16,
    this.overlay,
    this.bottomFade = false,
    this.bordered = true,
    this.shadow = true,
    this.fadeColor = _bg,
  });

  @override
  State<_HoverZoomImage> createState() => _HoverZoomImageState();
}

class _HoverZoomImageState extends State<_HoverZoomImage> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: SizedBox(
        width: double.infinity,
        height: widget.height,
        child: Stack(
          // Bounded stack: the parent SizedBox supplies finite width & height.
          fit: StackFit.expand,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: widget.shadow && _hovered
                        ? const Color(0x263B82F6)
                        : Colors.transparent,
                    blurRadius: _hovered ? 24.0 : 0.0,
                    offset: Offset(0, _hovered ? 8.0 : 0.0),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: AnimatedScale(
                  scale: _hovered ? 1.07 : 1.0,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  child: Image.network(
                    widget.url,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF111827),
                            Color(0xFF07090C),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.bordered)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color:
                            _hovered ? _blue.withValues(alpha: 0.6) : _border,
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.bottomFade)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          widget.fadeColor.withValues(alpha: 0.9),
                        ],
                        stops: const [0.55, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.overlay != null)
              Positioned(
                left: 16,
                bottom: 16,
                child: widget.overlay!,
              ),
          ],
        ),
      ),
    );
  }
}

class _HoverLift extends StatefulWidget {
  final Widget child;
  const _HoverLift({required this.child});

  @override
  State<_HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<_HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -6.0 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _hovered ? const Color(0x263B82F6) : Colors.transparent,
              blurRadius: _hovered ? 28.0 : 0.0,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}
