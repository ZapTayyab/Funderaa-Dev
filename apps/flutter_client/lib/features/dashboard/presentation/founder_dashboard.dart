import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/search_icon_button.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/routing/route_names.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';

class FounderDashboard extends ConsumerWidget {
  const FounderDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user!;
    final startupsAsync =
        ref.watch(founderStartupsProvider(user.uid));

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
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF7B2FBE),
                          AppTheme.primary
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        user.displayName.isNotEmpty
                            ? user.displayName[0].toUpperCase()
                            : 'F',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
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
                        const Text(
                          'Founder Dashboard',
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
                    onTap: () =>
                        context.push(RouteNames.profile),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppTheme.border),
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

          // ── Stats ────────────────────────────────────────
          SliverToBoxAdapter(
            child: startupsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (startups) {
                final list = startups.cast<StartupModel>();
                final approved = list
                    .where((s) =>
                        s.status == StartupStatus.approved)
                    .length;
                final pending = list
                    .where((s) =>
                        s.status == StartupStatus.pending)
                    .length;
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      _StatCard(
                        value: list.length.toString(),
                        label: 'Total',
                        icon: Icons.business_outlined,
                        color: AppTheme.primary,
                        bg: AppTheme.primaryLight,
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        value: approved.toString(),
                        label: 'Approved',
                        icon: Icons.check_circle_outline,
                        color: AppTheme.success,
                        bg: AppTheme.successLight,
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        value: pending.toString(),
                        label: 'Pending',
                        icon: Icons.hourglass_empty,
                        color: AppTheme.warning,
                        bg: AppTheme.warningLight,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // ── Startups header ──────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'MY STARTUPS',
                    style: AppTheme.sectionLabel,
                  ),
                  GestureDetector(
                    onTap: () =>
                        context.push(RouteNames.createStartup),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius:
                            BorderRadius.circular(999),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.add,
                              color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Add New',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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

          // ── Startups list ────────────────────────────────
          SliverPadding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20),
            sliver: startupsAsync.when(
              loading: () => Column(
                children: List.generate(3, (_) => const ShimmerCard()),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: Text('Error: $e'),
              ),
              data: (startups) {
                final list = startups.cast<StartupModel>();
                if (list.isEmpty) {
                  return SliverToBoxAdapter(
                    child: _EmptyStartups(
                      onTap: () => context
                          .push(RouteNames.createStartup),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(
                          bottom: 10),
                      child: _StartupCard(
                          startup: list[i]),
                    ),
                    childCount: list.length,
                  ),
                );
              },
            ),
          ),

          const SliverToBoxAdapter(
              child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatCard({
    required this.value,
    required this.label,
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
            border: Border.all(color: AppTheme.border.withOpacity(0.5)),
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

class _StartupCard extends StatelessWidget {
  final StartupModel startup;
  const _StartupCard({required this.startup});

  Color get _statusColor => switch (startup.status) {
        StartupStatus.approved => AppTheme.success,
        StartupStatus.rejected => AppTheme.error,
        _ => AppTheme.warning,
      };

  Color get _statusBg => switch (startup.status) {
        StartupStatus.approved => AppTheme.successLight,
        StartupStatus.rejected => AppTheme.errorLight,
        _ => AppTheme.warningLight,
      };

  @override
  Widget build(BuildContext context) => PremiumCard(
        onTap: () => context.push('/startups/${startup.id}'),
        accentColor: _statusColor,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Hero(
              tag: 'startup_logo_${startup.id}',
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: startup.logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: CachedNetworkImage(
                          imageUrl: startup.logoUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              const ShimmerContainer(width: 44, height: 44),
                          errorWidget: (context, url, error) => const Icon(
                            Icons.rocket_launch_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.rocket_launch_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: 'startup_name_${startup.id}',
                    child: Material(
                      color: Colors.transparent,
                      child: Text(
                        startup.name,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    startup.industry,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _statusColor.withOpacity(0.3)),
              ),
              child: Text(
                startup.status.displayName.toUpperCase(),
                style: TextStyle(
                  color: _statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      );
}

class _EmptyStartups extends StatelessWidget {
  final VoidCallback onTap;
  const _EmptyStartups({required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.softShadow,
          border: Border.all(color: AppTheme.border.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_business_outlined,
                color: AppTheme.primary,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No startups yet',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Create your first startup to start raising capital',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Create Startup',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}