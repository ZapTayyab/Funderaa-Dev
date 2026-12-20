import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/search_icon_button.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../admin/domain/admin_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../investments/domain/payment_notifier.dart';

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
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

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                boxShadow: AppTheme.softShadow,
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.of(context).padding.top + 20,
                20,
                24,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      gradient: AppTheme.blockchainGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Admin Panel',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          user.displayName,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SearchIconButton(),
                  GestureDetector(
                    onTap: () => context.push(RouteNames.profile),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // ── Metrics ──────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PLATFORM OVERVIEW',
                    style: AppTheme.sectionLabel,
                  ),
                  const SizedBox(height: 12),
                  adminState.metrics == null
                      ? const Center(child: LoadingIndicator())
                      : Column(
                          children: [
                            Row(
                              children: [
                                _MetricCard(
                                  label: 'Total Users',
                                  value: adminState.metrics?['totalUsers']
                                          ?.toString() ??
                                      '—',
                                  icon: Icons.people_outline,
                                  color: AppTheme.primary,
                                  bg: AppTheme.primaryLight,
                                ),
                                const SizedBox(width: 10),
                                _MetricCard(
                                  label: 'Startups',
                                  value: adminState.metrics?['totalStartups']
                                          ?.toString() ??
                                      '—',
                                  icon: Icons.business_outlined,
                                  color: const Color(0xFF7B2FBE),
                                  bg: const Color(0xFFF3E8FF),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _MetricCard(
                                  label: 'Total Raised',
                                  value: AppFormatters.currencyCompact(
                                    (adminState.metrics?['totalRaised'] as num?)
                                            ?.toDouble() ??
                                        0,
                                  ),
                                  icon: Icons.trending_up,
                                  color: AppTheme.success,
                                  bg: AppTheme.successLight,
                                ),
                                const SizedBox(width: 10),
                                _MetricCard(
                                  label: 'Pending Review',
                                  value: adminState.metrics?['pendingStartups']
                                          ?.toString() ??
                                      '—',
                                  icon: Icons.hourglass_empty,
                                  color: AppTheme.warning,
                                  bg: AppTheme.warningLight,
                                ),
                              ],
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),

          // ── Pending approvals shortcut ────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PENDING APPROVALS',
                    style: AppTheme.sectionLabel,
                  ),
                  const SizedBox(height: 12),
                  pendingAsync.when(
                    loading: () => const Center(child: LoadingIndicator()),
                    error: (e, _) => Text('Error: $e'),
                    data: (list) => list.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppTheme.successLight,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppTheme.success.withValues(alpha: 0.3),
                              ),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  color: AppTheme.success,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'All caught up! No pending reviews.',
                                  style: TextStyle(
                                    color: AppTheme.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : PremiumCard(
                            onTap: () => context.push(RouteNames.adminPanel),
                            accentColor: AppTheme.warning,
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.warning,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      list.length.toString(),
                                      style: AppTheme.numeric.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${list.length} startup${list.length == 1 ? '' : 's'} awaiting review',
                                        style: const TextStyle(
                                          color: Color(0xFF92400E),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const Text(
                                        'Tap to review and moderate',
                                        style: TextStyle(
                                          color: Color(0xFFB45309),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),

                  // ── Payment Verification Badge ──────────────
                  ref.watch(pendingSubmissionsProvider).when(
                        data: (count) => count > 0
                            ? PremiumCard(
                                onTap: () => context.push('/admin/payments'),
                                accentColor: AppTheme.error,
                                padding: const EdgeInsets.all(20),
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                          color: AppTheme.error,
                                          shape: BoxShape.circle),
                                      child: Center(
                                        child: Text(count.toString(),
                                            style: AppTheme.numeric.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Payment verifications pending',
                                              style: TextStyle(
                                                  color: Color(0xFF7F1D1D),
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14)),
                                          Text(
                                              'Review manual bank/wallet transfers',
                                              style: TextStyle(
                                                  color: Color(0xFF991B1B),
                                                  fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right,
                                        color: AppTheme.error),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),

                  // Go to admin panel button
                  GestureDetector(
                    onTap: () => context.push(RouteNames.adminPanel),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.softShadow,
                        border: Border.all(
                            color: AppTheme.primary.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.admin_panel_settings,
                            color: AppTheme.primary,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Open Admin Panel',
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.softShadow,
            border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: AppTheme.numeric.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
}
