import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/search_icon_button.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../funding_rounds/domain/round_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';

class InvestorDashboard extends ConsumerWidget {
  const InvestorDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user!;
    final openRoundsAsync = ref.watch(openRoundsProvider);
    final startupsAsync = ref.watch(approvedStartupsProvider);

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            user.displayName.isNotEmpty
                                ? user.displayName[0]
                                    .toUpperCase()
                                : 'U',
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
                            Text(
                              'Good ${_greeting()},',
                              style: const TextStyle(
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
                      // My investments
                      GestureDetector(
                        onTap: () => context
                            .push(RouteNames.myInvestments),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius:
                                BorderRadius.circular(999),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 14,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'Portfolio',
                                style: TextStyle(
                                  color: AppTheme.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const SearchIconButton(),
                      GestureDetector(
                        onTap: () =>
                            context.push(RouteNames.profile),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceVariant,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppTheme.border),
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
                  const SizedBox(height: 20),
                  // Quick actions
                  Row(
                    children: [
                      _QuickAction(
                        label: 'Browse\nStartups',
                        icon: Icons.explore_outlined,
                        color: AppTheme.primary,
                        bg: AppTheme.primaryLight,
                        onTap: () => context
                            .push(RouteNames.startupList),
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        label: 'My\nInvestments',
                        icon: Icons
                            .account_balance_wallet_outlined,
                        color: AppTheme.secondary,
                        bg: AppTheme.secondaryLight,
                        onTap: () => context
                            .push(RouteNames.myInvestments),
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        label: 'Open\nRounds',
                        icon: Icons.bar_chart_rounded,
                        color: const Color(0xFFFF8C00),
                        bg: const Color(0xFFFFF8E1),
                        onTap: () => context
                            .push(RouteNames.startupList),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // ── Open rounds section ──────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'OPEN FUNDING ROUNDS',
                    style: AppTheme.sectionLabel,
                  ),
                  GestureDetector(
                    onTap: () =>
                        context.push(RouteNames.startupList),
                    child: const Text(
                      'See all',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20),
            sliver: openRoundsAsync.when(
              loading: () => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: ShimmerCard(),
                  ),
                  childCount: 3,
                ),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: _ErrorCard(e.toString()),
              ),
              data: (rounds) {
                final list =
                    rounds.cast<FundingRoundModel>();
                if (list.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: _EmptyCard(
                      'No open rounds right now',
                      Icons.hourglass_empty,
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(
                          bottom: 10),
                      child: _RoundCard(round: list[i]),
                    ),
                    childCount:
                        list.take(5).length,
                  ),
                );
              },
            ),
          ),

          // ── Featured startups ────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'FEATURED STARTUPS',
                    style: AppTheme.sectionLabel,
                  ),
                  GestureDetector(
                    onTap: () =>
                        context.push(RouteNames.startupList),
                    child: const Text(
                      'Browse',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 150,
              child: startupsAsync.when(
                loading: () => ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, __) => const ShimmerContainer(width: 145, height: 150, borderRadius: 20),
                ),
                error: (e, _) =>
                    _ErrorCard(e.toString()),
                data: (startups) {
                  final list =
                      startups.cast<StartupModel>();
                  if (list.isEmpty) return const SizedBox();
                  return ListView.separated(
                    padding:
                        const EdgeInsets.symmetric(
                            horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: list.take(8).length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: 10),
                    itemBuilder: (_, i) =>
                        _StartupChip(startup: list[i]),
                  );
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(
              child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

// ── Sub-widgets ──────────────────────────────────────────────

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
                vertical: 18, horizontal: 16),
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
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 14),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _RoundCard extends StatelessWidget {
  final FundingRoundModel round;
  const _RoundCard({required this.round});

  @override
  Widget build(BuildContext context) => PremiumCard(
        onTap: () => context.push(
            '/startups/${round.startupId}/rounds/${round.id}'),
        accentColor: round.progressPercent >= 100
            ? AppTheme.success
            : (round.progressPercent > 75
                ? AppTheme.secondary
                : AppTheme.primary),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Hero(
                  tag: 'startup_logo_${round.startupId}',
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: round.startupLogoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                              imageUrl: round.startupLogoUrl!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  const ShimmerContainer(width: 40, height: 40),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.rocket_launch_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.rocket_launch_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'startup_name_${round.startupId}',
                        child: Material(
                          color: Colors.transparent,
                          child: Text(
                            round.startupName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        round.title,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.currencyCompact(round.targetAmount),
                      style: AppTheme.numeric.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryLight,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.secondary.withOpacity(0.3)),
                      ),
                      child: const Text(
                        'OPEN',
                        style: TextStyle(
                          color: AppTheme.secondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: round.progressPercent / 100,
                backgroundColor: AppTheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation<Color>(
                  round.progressPercent >= 100
                      ? AppTheme.success
                      : (round.progressPercent > 75
                          ? AppTheme.secondary
                          : AppTheme.primary),
                ),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            // Footer metadata row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${round.progressPercent.toStringAsFixed(0)}% funded',
                  style: AppTheme.numeric.copyWith(
                    color: AppTheme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Target ${AppFormatters.currencyCompact(round.targetAmount)} · Closes ${AppFormatters.date(round.deadline)}',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _StartupChip extends StatelessWidget {
  final StartupModel startup;
  const _StartupChip({required this.startup});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () =>
            context.push('/startups/${startup.id}'),
        child: Container(
          width: 145,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.softShadow,
            border: Border.all(color: AppTheme.border.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'startup_logo_${startup.id}',
                child: Container(
                  width: 38,
                  height: 38,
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
                                const ShimmerContainer(width: 38, height: 38),
                            errorWidget: (context, url, error) => const Icon(
                              Icons.rocket_launch_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.rocket_launch_rounded,
                          color: Colors.white,
                          size: 18),
                ),
              ),
              const SizedBox(height: 10),
              Hero(
                tag: 'startup_name_${startup.id}',
                child: Material(
                  color: Colors.transparent,
                  child: Text(
                    startup.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                startup.industry,
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard(this.message);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.errorLight,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: AppTheme.error.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline,
                color: AppTheme.error, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message.contains('building')
                    ? 'Setting up database... please wait.'
                    : message,
                style: const TextStyle(
                    color: AppTheme.error, fontSize: 12),
              ),
            ),
          ],
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  final String message;
  final IconData icon;
  const _EmptyCard(this.message, this.icon);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: AppTheme.textMuted, size: 32),
            const SizedBox(height: 8),
            Text(message,
                style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13)),
          ],
        ),
      );
}