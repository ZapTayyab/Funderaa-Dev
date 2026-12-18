import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/admin/domain/admin_notifier.dart';
import '../../../features/auth/domain/auth_notifier.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/enums/round_status.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/fdr_badge.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../../shared/widgets/notification_bell.dart';
import '../../../shared/widgets/error_view.dart';
import '../../support/domain/support_notifier.dart';
import '../../../shared/models/support_ticket_model.dart';
import '../../../shared/models/user_model.dart';

class AdminDashboardRedesign extends ConsumerStatefulWidget {
  const AdminDashboardRedesign({super.key});

  @override
  ConsumerState<AdminDashboardRedesign> createState() =>
      _AdminDashboardRedesignState();
}

class _AdminDashboardRedesignState
    extends ConsumerState<AdminDashboardRedesign> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminNotifierProvider.notifier).loadMetrics();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user!;
    final adminState = ref.watch(adminNotifierProvider);
    final pendingAsync = ref.watch(pendingStartupsAdminProvider);
    final supportAsync = ref.watch(supportTicketsAdminProvider);

    if (MediaQuery.sizeOf(context).width >= 1100) {
      return _AdminWebDashboard(
        userName: user.displayName,
        metrics: adminState.metrics,
        onProfileTap: () => context.push(RouteNames.profile),
        onRefresh: () async {
          ref.read(adminNotifierProvider.notifier).loadMetrics();
          ref.invalidate(pendingStartupsAdminProvider);
          ref.invalidate(allStartupsAdminProvider);
          ref.invalidate(supportTicketsAdminProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        pending: pendingAsync.when(
          loading: () => const _PendingSkeleton(),
          error: (e, st) => ErrorView(
            message: e.toString(),
            isInline: true,
            onRetry: () => ref.invalidate(pendingStartupsAdminProvider),
          ),
          data: (list) => _PendingSection(startups: list),
        ),
        verifications: ref.watch(pendingVerificationsProvider).when(
              loading: () => const _PendingSkeleton(),
              error: (e, st) => ErrorView(
                message: e.toString(),
                isInline: true,
                onRetry: () => ref.invalidate(pendingVerificationsProvider),
              ),
              data: (list) => _VerificationQueueSection(users: list),
            ),
        operations: ref.watch(allStartupsAdminProvider).when(
              loading: () => const _PendingSkeleton(),
              error: (e, st) => ErrorView(
                message: e.toString(),
                isInline: true,
                onRetry: () => ref.invalidate(allStartupsAdminProvider),
              ),
              data: (startups) => _FundingOperationsSection(startups: startups),
            ),
        support: supportAsync.when(
          loading: () => const _PendingSkeleton(),
          error: (e, st) => _CardError(
            message: e.toString(),
            onRetry: () => ref.invalidate(supportTicketsAdminProvider),
          ),
          data: (tickets) => _SupportSection(
            tickets: tickets,
            onRespond: _openSupportResponseSheet,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(adminNotifierProvider.notifier).loadMetrics();
          ref.invalidate(pendingStartupsAdminProvider);
          ref.invalidate(allStartupsAdminProvider);
          ref.invalidate(supportTicketsAdminProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                userName: user.displayName,
                onProfileTap: () => context.push(RouteNames.profile),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 14)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _MetricsGrid(metrics: adminState.metrics),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _QuickActions(),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: pendingAsync.when(
                  loading: () => const _PendingSkeleton(),
                  error: (e, st) => ErrorView(
                    message: e.toString(),
                    isInline: true,
                    onRetry: () => ref.invalidate(pendingStartupsAdminProvider),
                  ),
                  data: (list) => _PendingSection(startups: list),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: ref.watch(pendingVerificationsProvider).when(
                      loading: () => const _PendingSkeleton(),
                      error: (e, st) => ErrorView(
                        message: e.toString(),
                        isInline: true,
                        onRetry: () =>
                            ref.invalidate(pendingVerificationsProvider),
                      ),
                      data: (list) => _VerificationQueueSection(users: list),
                    ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: ref.watch(allStartupsAdminProvider).when(
                      loading: () => const _PendingSkeleton(),
                      error: (e, st) => ErrorView(
                        message: e.toString(),
                        isInline: true,
                        onRetry: () => ref.invalidate(allStartupsAdminProvider),
                      ),
                      data: (startups) =>
                          _FundingOperationsSection(startups: startups),
                    ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: supportAsync.when(
                  loading: () => const _PendingSkeleton(),
                  error: (e, st) => _CardError(
                    message: e.toString(),
                    onRetry: () => ref.invalidate(supportTicketsAdminProvider),
                  ),
                  data: (tickets) => _SupportSection(
                    tickets: tickets,
                    onRespond: _openSupportResponseSheet,
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  void _openSupportResponseSheet(SupportTicketModel ticket) {
    final responseController =
        TextEditingController(text: ticket.adminResponse ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSending = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> handleSend() async {
              final message = responseController.text.trim();
              if (message.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Response cannot be empty.')),
                );
                return;
              }

              final admin = ref.read(authNotifierProvider).user;
              if (admin == null) return;

              setSheetState(() => isSending = true);
              try {
                await ref.read(supportRepositoryProvider).respondToTicket(
                      ticket: ticket,
                      response: message,
                      adminId: admin.uid,
                      adminName: admin.displayName,
                    );
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Response sent.')),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to send response: $e')),
                );
              } finally {
                if (context.mounted) {
                  setSheetState(() => isSending = false);
                }
              }
            }

            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Support Response',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w900),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _SupportTicketMeta(ticket: ticket),
                      const SizedBox(height: 18),
                      AppTextField(
                        label: 'Response',
                        hint: 'Write a clear, professional reply...',
                        controller: responseController,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSending
                                  ? null
                                  : () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSending ? null : handleSend,
                              child: Text(
                                  isSending ? 'Sending...' : 'Send response'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AdminWebDashboard extends StatelessWidget {
  final String userName;
  final Map<String, dynamic>? metrics;
  final VoidCallback onProfileTap;
  final Future<void> Function() onRefresh;
  final Widget pending;
  final Widget verifications;
  final Widget operations;
  final Widget support;

  const _AdminWebDashboard({
    required this.userName,
    required this.metrics,
    required this.onProfileTap,
    required this.onRefresh,
    required this.pending,
    required this.verifications,
    required this.operations,
    required this.support,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(42, 34, 42, 10),
                    child: _AdminWebHeader(
                      userName: userName,
                      onProfileTap: onProfileTap,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(42, 22, 42, 48),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Platform overview',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Monitor Funderaa activity, review submissions, and keep operations moving.',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 28),
                        _WebMetricsRow(metrics: metrics),
                        const SizedBox(height: 30),
                        const _WebQuickManagement(),
                        const SizedBox(height: 30),
                        const _WebSectionHeading(
                          title: 'Review workspace',
                          subtitle:
                              'Items that need an administrator’s attention.',
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _WebPanel(child: pending)),
                            const SizedBox(width: 20),
                            Expanded(child: _WebPanel(child: verifications)),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                flex: 3, child: _WebPanel(child: operations)),
                            const SizedBox(width: 20),
                            Expanded(flex: 2, child: _WebPanel(child: support)),
                          ],
                        ),
                      ],
                    ),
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

class _AdminWebHeader extends StatelessWidget {
  final String userName;
  final VoidCallback onProfileTap;

  const _AdminWebHeader({
    required this.userName,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2563EB), Color(0xFF60A5FA)],
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: const [
              BoxShadow(
                color: Color(0x333B82F6),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.admin_panel_settings_rounded,
              color: Colors.white, size: 25),
        ),
        const SizedBox(width: 14),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FUNDERAA  /  ADMIN',
              style: TextStyle(
                color: AppTheme.primary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Operations center',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const Spacer(),
        Tooltip(
          message: 'Notifications',
          child: InkWell(
            onTap: () => context.push(RouteNames.notifications),
            borderRadius: BorderRadius.circular(999),
            child: const NotificationBell(onLight: true),
          ),
        ),
        const SizedBox(width: 18),
        InkWell(
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFFE0ECFF),
                  child: Text(
                    userName.isEmpty ? 'A' : userName[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  userName,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    color: AppTheme.textMuted, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WebMetricsRow extends StatelessWidget {
  final Map<String, dynamic>? metrics;

  const _WebMetricsRow({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _MetricCard(
        label: 'Total users',
        value: metrics?['totalUsers']?.toString() ?? '—',
        icon: Icons.group_outlined,
        color: AppTheme.primary,
        bg: const Color(0xFFE0ECFF),
      ),
      _MetricCard(
        label: 'Active startups',
        value: metrics?['totalStartups']?.toString() ?? '—',
        icon: Icons.rocket_launch_outlined,
        color: const Color(0xFF7C3AED),
        bg: const Color(0xFFF0E9FF),
      ),
      _MetricCard(
        label: 'Capital raised',
        value: AppFormatters.currencyCompact(
          (metrics?['totalRaised'] as num?)?.toDouble() ?? 0,
        ),
        icon: Icons.account_balance_wallet_outlined,
        color: const Color(0xFF059669),
        bg: const Color(0xFFDDF8EE),
      ),
      _MetricCard(
        label: 'Pending review',
        value: metrics?['pendingStartups']?.toString() ?? '—',
        icon: Icons.pending_actions_rounded,
        color: const Color(0xFFD97706),
        bg: const Color(0xFFFFF1D6),
      ),
    ];
    return Row(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          Expanded(child: cards[i]),
          if (i != cards.length - 1) const SizedBox(width: 16),
        ],
      ],
    );
  }
}

class _WebQuickManagement extends StatelessWidget {
  const _WebQuickManagement();

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        'Payments',
        'Review payment submissions',
        Icons.payments_outlined,
        RouteNames.adminPaymentReview,
        const Color(0xFF2563EB),
      ),
      (
        'Distributions',
        'Profit pool, claims & payouts',
        Icons.account_balance_outlined,
        RouteNames.adminProfitDistribution,
        const Color(0xFF0EA5E9),
      ),
      (
        'Settings',
        'Payment configuration',
        Icons.tune_rounded,
        RouteNames.adminPaymentSettings,
        const Color(0xFF0891B2),
      ),
      (
        'Queue',
        'Pending startup reviews',
        Icons.fact_check_outlined,
        RouteNames.adminPanel,
        const Color(0xFFD97706),
      ),
      (
        'Verify',
        'Identity verification queue',
        Icons.verified_user_outlined,
        RouteNames.adminVerifications,
        const Color(0xFF059669),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick management',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Jump directly into the areas that keep the platform moving.',
          style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: actions
              .map(
                (action) => SizedBox(
                  width: 220,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => context.push(action.$4),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: action.$5.withValues(alpha: 0.11),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child:
                                  Icon(action.$3, color: action.$5, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(action.$1,
                                      style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 3),
                                  Text(action.$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 10)),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded,
                                size: 12, color: AppTheme.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _WebPanel extends StatelessWidget {
  final Widget child;

  const _WebPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _WebSectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _WebSectionHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  final VoidCallback onProfileTap;

  const _Header({
    required this.userName,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 20,
        20,
        20,
      ),
      decoration: BoxDecoration(
        gradient: AppTheme.entryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              gradient: AppTheme.blockchainGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.admin_panel_settings_rounded,
                color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Platform Admin',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Operations Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push(RouteNames.notifications),
            child: const NotificationBell(),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: const Icon(Icons.person_outline,
                  color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  final Map<String, dynamic>? metrics;
  const _MetricsGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    if (metrics == null) {
      return const _MetricsSkeleton();
    }

    final totalUsers = metrics?['totalUsers']?.toString() ?? '0';
    final totalStartups = metrics?['totalStartups']?.toString() ?? '0';
    final pending = metrics?['pendingStartups']?.toString() ?? '0';
    final totalRaised = AppFormatters.currencyCompact(
      (metrics?['totalRaised'] as num?)?.toDouble() ?? 0,
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Total Users',
                value: totalUsers,
                icon: Icons.group_outlined,
                color: AppTheme.primary,
                bg: AppTheme.primaryLight,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Startups',
                value: totalStartups,
                icon: Icons.rocket_launch_outlined,
                color: const Color(0xFF7B2FBE),
                bg: const Color(0xFFF3E8FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Total Raised',
                value: totalRaised,
                icon: Icons.trending_up_rounded,
                color: AppTheme.success,
                bg: AppTheme.successLight,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Pending',
                value: pending,
                icon: Icons.hourglass_top_rounded,
                color: AppTheme.warning,
                bg: AppTheme.warningLight,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTheme.numeric.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingSection extends StatelessWidget {
  final List<StartupModel> startups;
  const _PendingSection({required this.startups});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pending Approvals',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        if (startups.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.successLight,
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: AppTheme.success.withValues(alpha: 0.35)),
            ),
            child: const Text(
              'All clear. No pending startups right now.',
              style: TextStyle(
                color: AppTheme.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else ...[
          ...startups.take(5).map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push('/admin/startups/${s.id}'),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: AppTheme.border.withValues(alpha: 0.7)),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.warningLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.rocket_launch_rounded,
                              color: AppTheme.warning, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'by ${s.founderName}',
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'REVIEW',
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push(RouteNames.adminPanel),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Open Full Review Queue'),
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Management',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                label: 'Payments',
                icon: Icons.payments_outlined,
                color: const Color(0xFF0EA5E9),
                onTap: () => context.push(RouteNames.adminPaymentReview),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionCard(
                label: 'Distributions',
                icon: Icons.account_balance_outlined,
                color: const Color(0xFF0EA5E9),
                onTap: () => WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) {
                    context.push(RouteNames.adminProfitDistribution);
                  }
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionCard(
                label: 'Settings',
                icon: Icons.settings_suggest_outlined,
                color: const Color(0xFF6366F1),
                onTap: () => context.push(RouteNames.adminPaymentSettings),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionCard(
                label: 'Queue',
                icon: Icons.list_alt_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () => context.push(RouteNames.adminPanel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionCard(
                label: 'Verify',
                icon: Icons.verified_user_outlined,
                color: AppTheme.success,
                onTap: () => context.push(RouteNames.adminVerifications),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
          boxShadow: AppTheme.softShadow,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricsSkeleton extends StatelessWidget {
  const _MetricsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(
                child: ShimmerContainer(
                    width: double.infinity, height: 118, borderRadius: 18)),
            SizedBox(width: 12),
            Expanded(
                child: ShimmerContainer(
                    width: double.infinity, height: 118, borderRadius: 18)),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: ShimmerContainer(
                    width: double.infinity, height: 118, borderRadius: 18)),
            SizedBox(width: 12),
            Expanded(
                child: ShimmerContainer(
                    width: double.infinity, height: 118, borderRadius: 18)),
          ],
        ),
      ],
    );
  }
}

class _PendingSkeleton extends StatelessWidget {
  const _PendingSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShimmerContainer(width: 180, height: 16, borderRadius: 8),
        SizedBox(height: 12),
        ShimmerContainer(width: double.infinity, height: 76, borderRadius: 16),
        SizedBox(height: 10),
        ShimmerContainer(width: double.infinity, height: 76, borderRadius: 16),
      ],
    );
  }
}

class _CardError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const _CardError({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ErrorView(
      message: message,
      isInline: true,
      onRetry: onRetry,
    );
  }
}

class _FundingOperationsSection extends StatelessWidget {
  final List<StartupModel> startups;
  const _FundingOperationsSection({required this.startups});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Funding Operations',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${startups.length} Startups',
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (startups.isEmpty)
          const Text('No startups found.',
              style: TextStyle(color: AppTheme.textMuted))
        else ...[
          ...startups.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AdminStartupOperationCard(startup: s),
              )),
        ],
      ],
    );
  }
}

class _SupportSection extends StatelessWidget {
  final List<SupportTicketModel> tickets;
  final ValueChanged<SupportTicketModel> onRespond;

  const _SupportSection({
    required this.tickets,
    required this.onRespond,
  });

  @override
  Widget build(BuildContext context) {
    final openCount = tickets
        .where((t) => !['responded', 'closed'].contains(t.status.toLowerCase()))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Support Requests',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '$openCount Open',
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (tickets.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.successLight,
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: AppTheme.success.withValues(alpha: 0.35)),
            ),
            child: const Text(
              'No support requests at the moment.',
              style: TextStyle(
                  color: AppTheme.success, fontWeight: FontWeight.w700),
            ),
          )
        else ...[
          ...tickets.take(6).map((ticket) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SupportTicketCard(
                  ticket: ticket,
                  onRespond: () => onRespond(ticket),
                ),
              )),
        ],
      ],
    );
  }
}

class _SupportTicketCard extends StatelessWidget {
  final SupportTicketModel ticket;
  final VoidCallback onRespond;

  const _SupportTicketCard({
    required this.ticket,
    required this.onRespond,
  });

  @override
  Widget build(BuildContext context) {
    final priorityColor = _SupportStyles.priorityColor(ticket.priority);
    final statusColor = _SupportStyles.statusColor(ticket.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              _SupportStatusChip(label: ticket.status, color: statusColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${ticket.userName} • ${ticket.role.displayName}',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            ticket.message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _SupportStatusChip(label: ticket.priority, color: priorityColor),
              const SizedBox(width: 8),
              _SupportStatusChip(
                  label: ticket.category, color: AppTheme.primary),
              const Spacer(),
              Text(
                AppFormatters.relativeTime(ticket.createdAt),
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onRespond,
              icon: const Icon(Icons.reply_rounded, size: 18),
              label: Text(
                  ticket.status == 'responded' ? 'Update Response' : 'Respond'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportTicketMeta extends StatelessWidget {
  final SupportTicketModel ticket;
  const _SupportTicketMeta({required this.ticket});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ticket.subject,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            '${ticket.userName} • ${ticket.userEmail}',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            ticket.message,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          if (ticket.attachmentBase64 != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.image_outlined,
                  size: 16,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Attachment: ${ticket.attachmentName ?? 'image'}',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SupportStatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _SupportStatusChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _SupportStyles {
  static Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'responded':
        return AppTheme.success;
      case 'in_progress':
        return AppTheme.warning;
      case 'closed':
        return AppTheme.textMuted;
      default:
        return AppTheme.primary;
    }
  }

  static Color priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'urgent':
      case 'high':
        return AppTheme.error;
      case 'low':
        return AppTheme.textMuted;
      default:
        return AppTheme.warning;
    }
  }
}

class _AdminStartupOperationCard extends ConsumerWidget {
  final StartupModel startup;
  const _AdminStartupOperationCard({required this.startup});

  void _showStartupOperations(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _StartupOperationsBottomSheet(startup: startup),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showStartupOperations(context),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: startup.logoUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(startup.logoUrl!,
                              fit: BoxFit.cover),
                        )
                      : const Icon(Icons.rocket_launch_rounded,
                          color: AppTheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FDRBadge(startupNumber: startup.startupNumber),
                      const SizedBox(height: 4),
                      Text(
                        startup.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'by ${startup.founderName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupOperationsBottomSheet extends ConsumerWidget {
  final StartupModel startup;
  const _StartupOperationsBottomSheet({required this.startup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roundsAsync = ref.watch(startupRoundsAdminProvider(startup.id));

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(startup.name,
                          style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                      const Text('Funding Rounds',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.border.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: roundsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (rounds) {
                if (rounds.isEmpty) {
                  return const _EmptyRoundsState();
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: rounds.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 20),
                  itemBuilder: (context, index) {
                    final round = rounds[index];
                    return _AdminRoundOperationCard(round: round);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRoundsState extends StatelessWidget {
  const _EmptyRoundsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              size: 64, color: AppTheme.textMuted.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          const Text(
            'No funding rounds yet',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textMuted),
          ),
          const SizedBox(height: 4),
          const Text(
            'This startup hasn\'t launched any rounds.',
            style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _AdminRoundOperationCard extends ConsumerWidget {
  final FundingRoundModel round;
  const _AdminRoundOperationCard({required this.round});

  void _showInvestmentDetails(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _InvestmentDetailsBottomSheet(round: round),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = round.status == RoundStatus.open
        ? AppTheme.success
        : AppTheme.textMuted;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showInvestmentDetails(context, ref),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.account_balance_wallet_outlined,
                          color: statusColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(round.startupName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: AppTheme.textMuted)),
                          Text(round.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        round.status.name.toUpperCase(),
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _roundStat(
                        'Raised', AppFormatters.currency(round.raisedAmount)),
                    _roundStat(
                        'Target', AppFormatters.currency(round.targetAmount)),
                    _roundStat('Investors', round.investorCount.toString()),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: round.progressPercent / 100,
                    backgroundColor: AppTheme.border.withValues(alpha: 0.5),
                    color: AppTheme.success,
                    minHeight: 6,
                  ),
                ),
                if (round.status == RoundStatus.draft) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ref
                              .read(adminNotifierProvider.notifier)
                              .updateFundingRound(round.id, {'status': 'open'}),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.success,
                            side: const BorderSide(color: AppTheme.success),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Approve Round',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ref
                              .read(adminNotifierProvider.notifier)
                              .updateFundingRound(
                                  round.id, {'status': 'rejected'}),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.error,
                            side: const BorderSide(color: AppTheme.error),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Reject',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roundStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
      ],
    );
  }
}

class _InvestmentDetailsBottomSheet extends ConsumerWidget {
  final FundingRoundModel round;
  const _InvestmentDetailsBottomSheet({required this.round});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final investmentsAsync = ref.watch(roundInvestmentsProvider(round.id));

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Investment Details',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Consumer(
              builder: (context, ref, child) {
                final startupAsync =
                    ref.watch(startupDetailProvider(round.startupId));
                return startupAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (startup) {
                    if (startup == null) return const SizedBox.shrink();
                    final s = startup;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _detailMetric('Round Valuation',
                            AppFormatters.currency(round.valuation ?? 0)),
                        _detailMetric(
                            'Current Valuation',
                            AppFormatters.currency(
                                (s.valuation ?? 0).toDouble())),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: investmentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (investments) {
                if (investments.isEmpty) {
                  return const Center(
                      child: Text('No investments found for this round.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: investments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final inv = investments[index];

                    // Share calculation based on round valuation
                    final sharePercentage =
                        round.valuation != null && round.valuation! > 0
                            ? (inv.amount / round.valuation!) * 100
                            : 0.0;

                    return Consumer(
                      builder: (context, ref, child) {
                        final startupAsync =
                            ref.watch(startupDetailProvider(round.startupId));
                        final currentValuation = startupAsync.maybeWhen(
                          data: (s) => (s)?.valuation?.toDouble() ?? 0.0,
                          orElse: () => 0.0,
                        );
                        final currentShareValue =
                            (sharePercentage / 100) * currentValuation;

                        return InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                            context.push(RouteNames.adminProfitDistribution);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: AppTheme.border.withValues(alpha: 0.5)),
                            ),
                            child: Column(
                              children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                        color: AppTheme.primaryLight,
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.person,
                                        color: AppTheme.primary, size: 20),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(inv.investorName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 16)),
                                        Text(AppFormatters.date(inv.createdAt),
                                            style: const TextStyle(
                                                color: AppTheme.textMuted,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(AppFormatters.currency(inv.amount),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 16)),
                                      if (sharePercentage > 0)
                                        Text(
                                            '${sharePercentage.toStringAsFixed(2)}% Share',
                                            style: const TextStyle(
                                                color: AppTheme.primary,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11)),
                                    ],
                                  ),
                                ],
                              ),
                              if (currentValuation > 0 &&
                                  sharePercentage > 0) ...[
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Current Asset Value',
                                        style: TextStyle(
                                            color: AppTheme.textMuted,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600)),
                                    Text(
                                        AppFormatters.currency(
                                            currentShareValue),
                                        style: const TextStyle(
                                            color: AppTheme.success,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: AppTheme.textPrimary)),
      ],
    );
  }
}

class _VerificationQueueSection extends StatelessWidget {
  final List<UserModel> users;
  const _VerificationQueueSection({required this.users});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Identity Verifications',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (users.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${users.length} PENDING',
                  style: const TextStyle(
                    color: AppTheme.error,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (users.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified_rounded, color: AppTheme.success, size: 20),
                SizedBox(width: 12),
                Text(
                  'No pending profile reviews',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else ...[
          ...users.take(3).map((user) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => context.push(RouteNames.adminVerifications),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppTheme.border.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundImage: user.photoUrl != null
                              ? NetworkImage(user.photoUrl!)
                              : null,
                          child: user.photoUrl == null
                              ? Text(user.displayName[0],
                                  style: const TextStyle(fontSize: 12))
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                              Text(
                                user.email,
                                style: const TextStyle(
                                    color: AppTheme.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            size: 18, color: AppTheme.textMuted),
                      ],
                    ),
                  ),
                ),
              )),
          if (users.length > 3)
            TextButton(
              onPressed: () => context.push(RouteNames.adminVerifications),
              child: Text('View ${users.length - 3} more...'),
            ),
        ],
      ],
    );
  }
}
