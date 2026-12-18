// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/domain/auth_notifier.dart';
import '../../shared/enums/user_role.dart';
import '../constants/breakpoints.dart';
import '../storage/device_preferences.dart';
import '../theme/app_theme.dart';
import '../../features/chatbot/presentation/chat_screen.dart';
import '../../shared/widgets/app_install_banner.dart';
import 'route_names.dart';

/// Shell widget that wraps investor, founder & admin routes.
/// Desktop (>= 900px) uses a collapsible left sidebar; mobile keeps the
/// persistent bottom navigation bar.
class MainLayout extends ConsumerStatefulWidget {
  final Widget child;
  const MainLayout({super.key, required this.child});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  // ── Tab definitions ──────────────────────────────────────
  static const _investorTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Funding', Icons.monetization_on_outlined,
        Icons.monetization_on_rounded, '/startups'),
    _TabDef('Analytics', Icons.pie_chart_outline, Icons.pie_chart_rounded,
        '/my-investments'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  static const _founderTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Funding', Icons.business_outlined, Icons.business, '/my-startups'),
    _TabDef('Raise', Icons.add_circle_outline, Icons.add_circle,
        '/startups/create'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  static const _adminTabs = [
    _TabDef('Home', Icons.home_outlined, Icons.home, '/dashboard'),
    _TabDef('Queue', Icons.pending_actions_rounded, Icons.pending_actions,
        '/admin/pending'),
    _TabDef('Profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  bool _isSidebarCollapsed = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _isSidebarCollapsed = prefs?.getBool(kSidebarCollapsedKey) ?? false;
  }

  void _toggleSidebar() {
    final next = !_isSidebarCollapsed;
    setState(() => _isSidebarCollapsed = next);
    ref.read(sharedPreferencesProvider)?.setBool(kSidebarCollapsedKey, next);
  }

  Future<void> _signOut() async {
    try {
      await ref.read(authNotifierProvider.notifier).logout();
    } catch (_) {}
    if (mounted) {
      context.go(RouteNames.login);
    }
  }

  void _openChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authNotifierProvider).user?.role;

    final tabs = switch (role) {
      UserRole.admin => _adminTabs,
      UserRole.entrepreneur => _founderTabs,
      _ => _investorTabs,
    };

    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _resolveIndex(tabs, location);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= kDesktopBreakpoint;

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                _DesktopSidebar(
                  tabs: tabs,
                  currentIndex: currentIndex,
                  isCollapsed: _isSidebarCollapsed,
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
                      // FundLi animated floating button
                      Positioned(
                        right: 20,
                        bottom: 20 + MediaQuery.of(context).padding.bottom,
                        child: _FundLiBotFab(onTap: _openChat),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: Stack(
            children: [
              Column(children: [
                const AppInstallBanner(),
                Expanded(child: widget.child),
              ]),
              // FundLi animated floating button
              Positioned(
                right: 16,
                bottom: 76 + MediaQuery.of(context).padding.bottom,
                child: _FundLiBotFab(onTap: _openChat),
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
      },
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

// ── Desktop sidebar palette ────────────────────────────────
const double _kSidebarExpandedPx = 252;
const double _kSidebarCollapsedPx = 112;
const Color _kSidebarSurface = Color(0xFF0B1120);
const Color _kSidebarBorder = Color(0xFF1E293B);
const Color _kSidebarHover = Color(0xFF131C31);
const Color _kSidebarActiveBg = Color(0x293B82F6);
const Color _kSidebarAccent = Color(0xFF3B82F6);
const Color _kSidebarActiveIcon = Color(0xFF60A5FA);
const Color _kSidebarInactiveIcon = Color(0xFF64748B);
const Color _kSidebarInactiveLabel = Color(0xFF94A3B8);
const Color _kSidebarMutedLabel = Color(0xFF64748B);

// ── Desktop collapsible sidebar ────────────────────────────
class _DesktopSidebar extends ConsumerWidget {
  final List<_TabDef> tabs;
  final int currentIndex;
  final bool isCollapsed;
  final VoidCallback onToggle;
  final ValueChanged<int> onTap;
  final VoidCallback onSignOut;

  const _DesktopSidebar({
    required this.tabs,
    required this.currentIndex,
    required this.isCollapsed,
    required this.onToggle,
    required this.onTap,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      child: Container(
        width: 84,
        decoration: BoxDecoration(
          color: _kSidebarSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _kSidebarBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2607090C),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 28, bottom: 20),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'F',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                      TextSpan(
                        text: '.',
                        style: TextStyle(
                          color: _kSidebarAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < tabs.length; i++) ...[
                        _FloatingRailNavItem(
                          tab: tabs[i],
                          selected: i == currentIndex,
                          onTap: () => onTap(i),
                        ),
                        if (i != tabs.length - 1) const SizedBox(height: 28),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: _FloatingRailLogout(onTap: onSignOut),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingRailNavItem extends StatefulWidget {
  final _TabDef tab;
  final bool selected;
  final VoidCallback onTap;

  const _FloatingRailNavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_FloatingRailNavItem> createState() => _FloatingRailNavItemState();
}

class _FloatingRailNavItemState extends State<_FloatingRailNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.selected
        ? _kSidebarActiveIcon
        : (_hovered ? const Color(0xFFE0F2FE) : _kSidebarInactiveLabel);
    return Tooltip(
      message: widget.tab.label,
      preferBelow: false,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Icon(
            widget.selected ? widget.tab.activeIcon : widget.tab.icon,
            size: widget.selected ? 24 : 23,
            color: color,
            shadows: widget.selected
                ? const [Shadow(color: Color(0x663B82F6), blurRadius: 12)]
                : null,
          ),
        ),
      ),
    );
  }
}

class _FloatingRailLogout extends StatefulWidget {
  final VoidCallback onTap;

  const _FloatingRailLogout({required this.onTap});

  @override
  State<_FloatingRailLogout> createState() => _FloatingRailLogoutState();
}

class _FloatingRailLogoutState extends State<_FloatingRailLogout> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Sign Out',
      preferBelow: false,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Icon(
            Icons.logout_rounded,
            size: 22,
            color: _hovered ? _kSidebarActiveIcon : _kSidebarInactiveLabel,
          ),
        ),
      ),
    );
  }
}

class _SidebarSectionLabel extends StatelessWidget {
  final String label;
  final bool expanded;

  const _SidebarSectionLabel({
    required this.label,
    required this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: ClipRect(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: expanded ? 1 : 0,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: const TextStyle(
                  color: _kSidebarMutedLabel,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  final bool expanded;
  final bool isCollapsed;
  final UserRole? role;
  final VoidCallback onToggle;

  const _SidebarHeader({
    required this.expanded,
    required this.isCollapsed,
    required this.role,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final pillLabel = switch (role) {
      UserRole.entrepreneur => 'FOUNDER',
      UserRole.admin => 'ADMIN',
      UserRole.investor => 'INVESTOR',
      null => 'MEMBER',
    };

    return SizedBox(
      height: 76,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(horizontal: expanded ? 20 : 0),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: expanded
              ? Row(
                  key: const ValueKey('sidebar-header-expanded'),
                  children: [
                    Expanded(
                      child: ClipRect(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Funderaa',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '.',
                                      style: TextStyle(
                                        color: _kSidebarAccent,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF111C33),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF263B5E),
                                  ),
                                ),
                                child: Text(
                                  pillLabel,
                                  style: const TextStyle(
                                    color: Color(0xFF93C5FD),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SidebarToggle(
                      isCollapsed: isCollapsed,
                      onTap: onToggle,
                    ),
                  ],
                )
              : Column(
                  key: const ValueKey('sidebar-header-collapsed'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Funderaa',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                          TextSpan(
                            text: '.',
                            style: TextStyle(
                              color: _kSidebarAccent,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    _SidebarToggle(
                      isCollapsed: isCollapsed,
                      onTap: onToggle,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SidebarToggle extends StatefulWidget {
  final bool isCollapsed;
  final VoidCallback onTap;

  const _SidebarToggle({
    required this.isCollapsed,
    required this.onTap,
  });

  @override
  State<_SidebarToggle> createState() => _SidebarToggleState();
}

class _SidebarToggleState extends State<_SidebarToggle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tooltip = widget.isCollapsed ? 'Expand sidebar' : 'Collapse sidebar';
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Semantics(
          button: true,
          label: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _hovered
                    ? const Color(0xFF0F1A2E)
                    : const Color(0xFF111827),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: _hovered ? _kSidebarAccent : _kSidebarBorder,
                ),
              ),
              child: Icon(
                widget.isCollapsed
                    ? Icons.keyboard_double_arrow_right_rounded
                    : Icons.keyboard_double_arrow_left_rounded,
                size: 18,
                color: _hovered ? Colors.white : const Color(0xFF93C5FD),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final _TabDef tab;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.tab,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final selected = widget.selected;
    final expanded = widget.expanded;
    final iconColor = selected
        ? _kSidebarActiveIcon
        : (_hovered ? const Color(0xFFE2E8F0) : _kSidebarInactiveIcon);
    final labelColor = selected
        ? Colors.white
        : (_hovered ? Colors.white : _kSidebarInactiveLabel);

    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Align(
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            width: expanded ? double.infinity : 44,
            height: 44,
            margin: expanded
                ? const EdgeInsets.symmetric(horizontal: 12, vertical: 3)
                : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: selected
                  ? _kSidebarActiveBg
                  : (_hovered ? _kSidebarHover : Colors.transparent),
              border:
                  selected ? Border.all(color: const Color(0x593B82F6)) : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (selected)
                  Positioned(
                    left: 0,
                    top: 12,
                    child: Container(
                      width: 3,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _kSidebarAccent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: expanded
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: expanded ? 16 : 15,
                    ),
                    Icon(
                      selected ? tab.activeIcon : tab.icon,
                      size: 22,
                      color: iconColor,
                    ),
                    Expanded(
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: expanded
                              ? Padding(
                                  key: const ValueKey('sidebar-label-expanded'),
                                  padding: const EdgeInsets.only(left: 12),
                                  child: Text(
                                    tab.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w600,
                                      color: labelColor,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('sidebar-label-collapsed'),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (expanded) return item;
    return Tooltip(
      message: tab.label,
      preferBelow: false,
      waitDuration: const Duration(milliseconds: 250),
      child: item,
    );
  }
}

class _SidebarFooter extends StatelessWidget {
  final bool expanded;
  final String displayName;
  final String roleSubtitle;
  final String initial;
  final VoidCallback onSignOut;

  const _SidebarFooter({
    required this.expanded,
    required this.displayName,
    required this.roleSubtitle,
    required this.initial,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _kSidebarBorder)),
      ),
      padding: EdgeInsets.fromLTRB(
        expanded ? 12 : 8,
        12,
        expanded ? 12 : 8,
        12,
      ),
      child: expanded ? _buildExpanded() : _buildCollapsed(),
    );
  }

  Widget _buildExpanded() {
    return Row(
      children: [
        _SidebarAvatar(initial: initial),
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
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                roleSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _kSidebarInactiveLabel,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        _SignOutButton(onTap: onSignOut),
      ],
    );
  }

  Widget _buildCollapsed() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: '$displayName • $roleSubtitle',
          preferBelow: false,
          child: _SidebarAvatar(initial: initial),
        ),
        const SizedBox(height: 6),
        _SignOutButton(onTap: onSignOut),
      ],
    );
  }
}

class _SidebarAvatar extends StatelessWidget {
  final String initial;

  const _SidebarAvatar({required this.initial});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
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
    return IconButton(
      tooltip: 'Sign out',
      onPressed: onTap,
      hoverColor: _kSidebarHover,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 38, height: 38),
      style: IconButton.styleFrom(
        minimumSize: const Size(38, 38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.zero,
        backgroundColor: const Color(0xFF111C33),
        side: const BorderSide(color: _kSidebarBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
        ),
      ),
      icon: const Icon(
        Icons.logout_rounded,
        size: 18,
        color: Color(0xFFCBD5E1),
      ),
    );
  }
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
              color: selected ? AppTheme.primaryLight : Colors.transparent,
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
    ).animate(
        CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutBack));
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
                        color: AppTheme.primary
                            .withValues(alpha: _pulseOpacity.value),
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
                          color: AppTheme.primary.withValues(alpha: 0.4),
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
