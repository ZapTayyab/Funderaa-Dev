import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/domain/auth_notifier.dart';
import '../../shared/enums/user_role.dart';
import '../theme/app_theme.dart';

/// Shell widget that wraps investor & founder tabs with a persistent bottom nav.
/// Admin users never see bottom navigation.
class MainLayout extends ConsumerWidget {
  final Widget child;
  const MainLayout({super.key, required this.child});

  // ── Tab definitions ──────────────────────────────────────
  static const _investorTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Discover', Icons.explore_outlined, Icons.explore, '/startups'),
    _TabDef('Portfolio', Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet, '/my-investments'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  static const _founderTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('My Startups', Icons.business_outlined, Icons.business,
        '/my-startups'),
    _TabDef('Create', Icons.add_circle_outline, Icons.add_circle,
        '/startups/create'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authNotifierProvider).user?.role;

    // Admin — no bottom nav
    if (role == UserRole.admin) {
      return Scaffold(body: child);
    }

    final tabs =
        role == UserRole.entrepreneur ? _founderTabs : _investorTabs;

    final location = GoRouterState.of(context).uri.toString();
    int currentIndex = _resolveIndex(tabs, location);

    return Scaffold(
      body: child,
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
    return Container(
      height: 64,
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
    return Column(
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
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppTheme.primary : AppTheme.textMuted,
          ),
        ),
      ],
    );
  }
}
