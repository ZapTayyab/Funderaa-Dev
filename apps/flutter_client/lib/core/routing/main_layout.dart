import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/auth_notifier.dart';
import '../../features/chatbot/presentation/chat_screen.dart';
import '../../shared/enums/user_role.dart';
import '../../shared/widgets/app_install_banner.dart';
import '../../shared/widgets/notification_bell.dart';
import '../constants/breakpoints.dart';
import '../storage/device_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/funderaa_colors.dart';
import '../theme/funderaa_glass.dart';
import 'route_names.dart';

class MainLayout extends ConsumerStatefulWidget {
  final Widget child;
  const MainLayout({super.key, required this.child});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  static const _investorTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home_rounded, '/dashboard'),
    _TabDef('Funding', Icons.layers_outlined, Icons.layers_rounded,
        '/startups'),
    _TabDef('Analytics', Icons.insights_outlined, Icons.insights_rounded,
        '/my-investments'),
    _TabDef('Explorer', Icons.public_rounded, Icons.public_rounded,
        '/explorer'),
    _TabDef('Profile', Icons.person_outline_rounded, Icons.person_rounded,
        '/profile'),
  ];

  static const _founderTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home_rounded, '/dashboard'),
    _TabDef('Funding', Icons.layers_outlined, Icons.layers_rounded,
        '/my-startups'),
    _TabDef('Raise', Icons.add_circle_outline_rounded,
        Icons.add_circle_rounded, '/startups/create'),
    _TabDef('Profile', Icons.person_outline_rounded, Icons.person_rounded,
        '/profile'),
  ];

  static const _adminTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home_rounded, '/dashboard'),
    _TabDef('Queue', Icons.fact_check_outlined, Icons.fact_check_rounded,
        '/admin/pending'),
    _TabDef('Profile', Icons.person_outline_rounded, Icons.person_rounded,
        '/profile'),
  ];

  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _collapsed = prefs?.getBool(kSidebarCollapsedKey) ?? false;
  }

  void _toggleSidebar() {
    final next = !_collapsed;
    setState(() => _collapsed = next);
    ref.read(sharedPreferencesProvider)?.setBool(kSidebarCollapsedKey, next);
  }

  Future<void> _signOut() async {
    try {
      await ref.read(authNotifierProvider.notifier).logout();
    } catch (_) {}
    if (mounted) context.go(RouteNames.login);
  }

  void _openChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    final user = auth.user;
    final role = user?.role;

    final tabs = switch (role) {
      UserRole.admin => _adminTabs,
      UserRole.entrepreneur => _founderTabs,
      _ => _investorTabs,
    };

    final location = GoRouterState.of(context).uri.path;
    final currentIndex = _resolveIndex(tabs, location);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= kDesktopBreakpoint;

        if (isDesktop) {
          return Scaffold(
            backgroundColor: AppTheme.background,
            body: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: FunderaaColors.pearlRadial,
                    ),
                  ),
                ),
                Row(
                  children: [
                    _DesktopSidebar(
                      tabs: tabs,
                      currentIndex: currentIndex,
                      collapsed: _collapsed,
                      role: role,
                      displayName: user?.displayName ?? 'Member',
                      onToggle: _toggleSidebar,
                      onTap: (index) {
                        final target = tabs[index].route;
                        if (target != location) context.go(target);
                      },
                      onSignOut: _signOut,
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          widget.child,
                          Positioned(
                            right: 24,
                            bottom: 24,
                            child: _FundLiFab(onTap: _openChat),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        final showShellHeader = location == RouteNames.dashboard;

        return Scaffold(
          backgroundColor: AppTheme.background,
          extendBody: true,
          body: Stack(
            children: [
              Column(
                children: [
                  const AppInstallBanner(),
                  if (showShellHeader)
                    _MobileHeader(
                      role: role,
                      displayName: user?.displayName,
                      onNotifications: () =>
                          context.push(RouteNames.notifications),
                      onProfile: () => context.push(RouteNames.profile),
                    ),
                  Expanded(child: widget.child),
                ],
              ),
              Positioned(
                right: 16,
                bottom: 104 + MediaQuery.paddingOf(context).bottom,
                child: _FundLiFab(onTap: _openChat),
              ),
            ],
          ),
          bottomNavigationBar: _MobileDock(
            tabs: tabs,
            currentIndex: currentIndex,
            onTap: (index) {
              final target = tabs[index].route;
              if (target != location) context.go(target);
            },
          ),
        );
      },
    );
  }

  int _resolveIndex(List<_TabDef> tabs, String location) {
    for (int i = tabs.length - 1; i >= 0; i--) {
      final route = tabs[i].route;
      if (location == route) return i;
      if (route != '/dashboard' && location.startsWith('$route/')) return i;
    }
    if (location.startsWith('/startups/') && location != '/startups/create') {
      return tabs.indexWhere((t) => t.route == '/startups');
    }
    return 0;
  }
}

class _TabDef {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  const _TabDef(this.label, this.icon, this.activeIcon, this.route);
}

String _roleLabel(UserRole? role) => switch (role) {
      UserRole.entrepreneur => 'FOUNDER',
      UserRole.admin => 'ADMIN',
      UserRole.investor => 'INVESTOR',
      null => 'MEMBER',
    };

String _roleSubtitle(UserRole? role) => switch (role) {
      UserRole.entrepreneur => 'Founder workspace',
      UserRole.admin => 'Admin console',
      UserRole.investor => 'Investor workspace',
      null => 'Member',
    };

class _MobileHeader extends StatelessWidget {
  final UserRole? role;
  final String? displayName;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  const _MobileHeader({
    required this.role,
    required this.displayName,
    required this.onNotifications,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final initial = (displayName?.trim().isNotEmpty ?? false)
        ? displayName!.trim()[0].toUpperCase()
        : 'M';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 10,
        16,
        10,
      ),
      child: GlassDock(
        radius: 28,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const _Wordmark(fontSize: 21),
            const SizedBox(width: 10),
            _RolePill(label: _roleLabel(role)),
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onNotifications,
              child: const NotificationBell(onLight: true),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onProfile,
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: FunderaaColors.obsidianPill,
                ),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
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

class _Wordmark extends StatelessWidget {
  final double fontSize;
  const _Wordmark({required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Funderaa',
            style: TextStyle(
              color: FunderaaColors.obsidianCharcoal,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          TextSpan(
            text: '.',
            style: TextStyle(
              color: FunderaaColors.cobaltAccent,
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final String label;
  const _RolePill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: FunderaaColors.cobaltAccent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: FunderaaColors.cobaltAccent.withValues(alpha: 0.22),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: FunderaaColors.cobaltDeep,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _MobileDock extends StatelessWidget {
  final List<_TabDef> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _MobileDock({
    required this.tabs,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: GlassDock(
        radius: 30,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Row(
          children: List.generate(tabs.length, (i) {
            final tab = tabs[i];
            final selected = i == currentIndex;
            final item = Semantics(
              button: true,
              selected: selected,
              label: tab.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 48,
                  padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? FunderaaColors.obsidianCharcoal
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? tab.activeIcon : tab.icon,
                        size: 20,
                        color: selected
                            ? Colors.white
                            : FunderaaColors.mutedLabel,
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Text(
                          tab.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
            return Expanded(
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: item),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final List<_TabDef> tabs;
  final int currentIndex;
  final bool collapsed;
  final UserRole? role;
  final String displayName;
  final VoidCallback onToggle;
  final ValueChanged<int> onTap;
  final VoidCallback onSignOut;

  const _DesktopSidebar({
    required this.tabs,
    required this.currentIndex,
    required this.collapsed,
    required this.role,
    required this.displayName,
    required this.onToggle,
    required this.onTap,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final width = collapsed ? 92.0 : 252.0;
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'M';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      width: width,
      margin: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.92)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                  spreadRadius: -10,
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 12, 18),
                  child: collapsed
                      ? const Center(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'F',
                                  style: TextStyle(
                                    color: FunderaaColors.obsidianCharcoal,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                TextSpan(
                                  text: '.',
                                  style: TextStyle(
                                    color: FunderaaColors.cobaltAccent,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            const _Wordmark(fontSize: 22),
                            const Spacer(),
                            _RolePill(label: _roleLabel(role)),
                          ],
                        ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    children: [
                      if (!collapsed)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(12, 4, 12, 10),
                          child: Text(
                            'WORKSPACE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: FunderaaColors.placeholderGray,
                            ),
                          ),
                        ),
                      for (int i = 0; i < tabs.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _SidebarNavItem(
                            tab: tabs[i],
                            selected: i == currentIndex,
                            collapsed: collapsed,
                            onTap: () => onTap(i),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: collapsed ? 0 : 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: collapsed
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _Avatar(initial: initial),
                              const SizedBox(height: 8),
                              _SignOutButton(onTap: onSignOut),
                            ],
                          )
                        : Row(
                            children: [
                              _Avatar(initial: initial),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: FunderaaColors.obsidianCharcoal,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _roleSubtitle(role),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: FunderaaColors.mutedLabel,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _SignOutButton(onTap: onSignOut),
                            ],
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                  child: _SidebarToggle(
                    collapsed: collapsed,
                    onTap: onToggle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final _TabDef tab;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.tab,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final item = Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 46,
            padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 14),
            decoration: BoxDecoration(
              color: selected
                  ? FunderaaColors.obsidianCharcoal
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Icon(
                  selected ? tab.activeIcon : tab.icon,
                  size: 20,
                  color: selected
                      ? Colors.white
                      : FunderaaColors.slateBody,
                ),
                if (!collapsed) ...[
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : FunderaaColors.obsidianCharcoal,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (collapsed) {
      return Tooltip(message: tab.label, child: item);
    }
    return item;
  }
}

class _SidebarToggle extends StatelessWidget {
  final bool collapsed;
  final VoidCallback onTap;
  const _SidebarToggle({required this.collapsed, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tooltip = collapsed ? 'Expand sidebar' : 'Collapse sidebar';
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: FunderaaColors.subtleBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  collapsed
                      ? Icons.keyboard_double_arrow_right_rounded
                      : Icons.keyboard_double_arrow_left_rounded,
                  size: 20,
                  color: FunderaaColors.slateBody,
                ),
                if (!collapsed) ...[
                  const SizedBox(width: 8),
                  const Text(
                    'Collapse',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: FunderaaColors.slateBody,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String initial;
  const _Avatar({required this.initial});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: FunderaaColors.obsidianPill,
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SignOutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Sign out',
      child: IconButton(
        onPressed: onTap,
        iconSize: 17,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: FunderaaColors.subtleBorder),
          shape: const CircleBorder(),
        ),
        icon: const Icon(
          Icons.logout_rounded,
          color: FunderaaColors.slateBody,
        ),
      ),
    );
  }
}

class _FundLiFab extends StatefulWidget {
  final VoidCallback onTap;
  const _FundLiFab({required this.onTap});

  @override
  State<_FundLiFab> createState() => _FundLiFabState();
}

class _FundLiFabState extends State<_FundLiFab>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open FundLi assistant',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: FunderaaColors.obsidianPill,
              border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
              boxShadow: [
                BoxShadow(
                  color: FunderaaColors.obsidianCharcoal
                      .withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
