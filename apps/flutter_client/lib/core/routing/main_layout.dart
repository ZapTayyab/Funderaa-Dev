import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/domain/auth_notifier.dart';
import '../../shared/enums/user_role.dart';
import '../theme/app_theme.dart';
import '../../features/chatbot/presentation/chat_screen.dart';

/// Shell widget that wraps investor & founder tabs with a persistent bottom nav.
/// Admin users never see bottom navigation.
class MainLayout extends ConsumerWidget {
  final Widget child;
  const MainLayout({super.key, required this.child});

  // ── Tab definitions ──────────────────────────────────────
  static const _investorTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Funding', Icons.monetization_on_outlined,
        Icons.monetization_on_rounded, '/startups'),
    _TabDef('Analytics', Icons.pie_chart_outline,
        Icons.pie_chart_rounded, '/my-investments'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  static const _founderTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Funding', Icons.business_outlined, Icons.business,
        '/my-startups'),
    _TabDef('Raise', Icons.add_circle_outline, Icons.add_circle,
        '/startups/create'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  static const _adminTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Queue', Icons.pending_actions_rounded, Icons.pending_actions, '/admin/pending'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authNotifierProvider).user?.role;

    final tabs = switch (role) {
      UserRole.admin => _adminTabs,
      UserRole.entrepreneur => _founderTabs,
      _ => _investorTabs,
    };

    final location = GoRouterState.of(context).uri.toString();
    final int currentIndex = _resolveIndex(tabs, location);

    return Scaffold(
      body: Stack(
        children: [
          child,
          // FundLi animated floating button
          Positioned(
            right: 16,
            bottom: 76 + MediaQuery.of(context).padding.bottom,
            child: _FundLiBotFab(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChatScreen()),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: _VLBottomNav(
        tabs: tabs,
        currentIndex: currentIndex,
        onTap: (i) {
          final target = tabs[i].route;
          if (target != location) {
            context.go(target);
          }
        },
      ),
    );
  }

  int _resolveIndex(List<_TabDef> tabs, String location) {
    // Try exact match first, then prefix match
    for (int i = tabs.length - 1; i >= 0; i--) {
      if (location == tabs[i].route) return i;
    }
    for (int i = tabs.length - 1; i >= 0; i--) {
      if (location.startsWith(tabs[i].route) && tabs[i].route != '/dashboard') {
        return i;
      }
    }
    return 0; // default to Home
  }
}

// ── Tab definition ─────────────────────────────────────────
class _TabDef {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  const _TabDef(this.label, this.icon, this.activeIcon, this.route);
}

// ── Custom Bottom Nav ───────────────────────────────────────
class _VLBottomNav extends StatelessWidget {
  final List<_TabDef> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _VLBottomNav({
    required this.tabs,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      height: 60 + bottomInset,
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: AppTheme.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(tabs.length, (i) {
            final tab = tabs[i];
            final selected = i == currentIndex;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: _NavItem(
                  tab: tab,
                  selected: selected,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final _TabDef tab;
  final bool selected;

  const _NavItem({required this.tab, required this.selected});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 16 : 0,
              vertical: selected ? 4 : 0,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.primaryLight
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(
              selected ? tab.activeIcon : tab.icon,
              size: 22,
              color: selected ? AppTheme.primary : AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tab.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppTheme.primary : AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animated FundLi FAB ─────────────────────────────────
class _FundLiBotFab extends StatefulWidget {
  final VoidCallback onTap;
  const _FundLiBotFab({required this.onTap});

  @override
  State<_FundLiBotFab> createState() => _FundLiBotFabState();
}

class _FundLiBotFabState extends State<_FundLiBotFab>
    with TickerProviderStateMixin {
  // Entrance: slide up + fade in
  late final AnimationController _entranceCtrl;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  // Breathing pulse ring
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseScale;
  late final Animation<double> _pulseOpacity;

  // Tap bounce
  late final AnimationController _bounceCtrl;
  late final Animation<double> _bounceAnim;

  @override
  void initState() {
    super.initState();

    // ── Entrance ──
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutBack));
    _fadeAnim = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOut);

    // ── Breathing pulse ──
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _pulseScale = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut),
    );
    _pulseOpacity = Tween<double>(begin: 0.5, end: 0.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut),
    );

    // ── Tap bounce ──
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _bounceAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.85), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 0.85, end: 1.05), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 20),
    ]).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeInOut));

    // Start entrance after a small delay
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _entranceCtrl.forward();
    });
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _pulseCtrl.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    _bounceCtrl.forward(from: 0).then((_) {
      widget.onTap();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulse ring
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Transform.scale(
                  scale: _pulseScale.value,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.primary.withOpacity(_pulseOpacity.value),
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
              // Main button
              AnimatedBuilder(
                animation: _bounceAnim,
                builder: (_, child) => Transform.scale(
                  scale: _bounceAnim.value,
                  child: child,
                ),
                child: GestureDetector(
                  onTap: _handleTap,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withOpacity(0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.smart_toy_rounded,
                      color: Colors.white,
                      size: 26,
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
