import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../features/auth/domain/auth_notifier.dart';
import '../../../features/startups/domain/startup_notifier.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/enums/round_status.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/fdr_badge.dart';
import '../../../shared/widgets/animated_create_round_fab.dart';
import '../../../shared/widgets/fintech_cards.dart';
import '../../../shared/widgets/notification_bell.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/app_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../services/blockchain_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../features/investments/domain/investment_notifier.dart';
import '../../../shared/models/investment_model.dart';

class FounderDashboardRedesign extends ConsumerWidget {
  const FounderDashboardRedesign({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user!;
    final startupsAsync = ref.watch(founderStartupsProvider(user.uid));

    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: startupsAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
        data: (startups) {
          final list = startups
              .cast<StartupModel>()
              .where((s) => s.status == StartupStatus.approved)
              .toList();

          return AnimatedCreateRoundFab(
            enabled: list.isNotEmpty,
            tooltip: list.isNotEmpty ? 'Create round' : 'No approved startup',
            onPressed: () {
              if (list.isEmpty) {
                context.showSnackBar(
                    'Create round requires an approved startup',
                    isError: true);
                return;
              }

              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) {
                  return Padding(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 16,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                    ),
                    child: _StartupPickerSheet(
                      startups: list,
                      onSelected: (startupId) {
                        Navigator.of(ctx).pop();
                        context.push('/startups/$startupId/rounds/create');
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(founderStartupsProvider(user.uid));
          await Future.delayed(const Duration(milliseconds: 500));
        },
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                userName: user.displayName,
                title: 'Founder Dashboard',
                onProfileTap: () => context.push(RouteNames.profile),
                onNotificationsTap: () =>
                    context.push(RouteNames.notifications),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _QuickActions(
                  onRaiseCapital: () => context.push(RouteNames.createStartup),
                  onViewAnalytics: () => context.push(RouteNames.myStartups),
                  onManageUpdates: () => context.push(RouteNames.profile),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 14)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: startupsAsync.when(
                  loading: () => const _ApprovalProgressCardSkeleton(),
                  error: (e, st) => ErrorView(
                    message: e.toString(),
                    isInline: true,
                    onRetry: () =>
                        ref.invalidate(founderStartupsProvider(user.uid)),
                  ),
                  data: (startups) => _ApprovalProgressCard(
                    startups: startups,
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: startupsAsync.when(
                  loading: () => const _ActivitySkeleton(),
                  error: (e, st) => ErrorView(
                    message: e.toString(),
                    isInline: true,
                    onRetry: () =>
                        ref.invalidate(founderStartupsProvider(user.uid)),
                  ),
                  data: (startups) => _StartupActivityList(
                    startups: startups,
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: startupsAsync.when(
                  loading: () => const _ActivitySkeleton(),
                  error: (e, st) => ErrorView(
                    message: e.toString(),
                    isInline: true,
                    onRetry: () =>
                        ref.invalidate(founderStartupsProvider(user.uid)),
                  ),
                  data: (startups) =>
                      _ProfitDistributionPanel(startups: startups),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 26)),
          ],
        ),
      ),
    );
  }
}

class _StartupPickerSheet extends StatelessWidget {
  final List<StartupModel> startups;
  final ValueChanged<String> onSelected;

  const _StartupPickerSheet({
    required this.startups,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.rocket_launch_rounded,
                      color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create a Funding Round',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pick a startup to continue',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.separated(
              padding: const EdgeInsets.all(8),
              itemCount: startups.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final s = startups[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onSelected(s.id),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: AppTheme.border.withOpacity(0.7)),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: s.logoUrl != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.network(s.logoUrl!,
                                      fit: BoxFit.cover))
                              : const Icon(Icons.rocket_launch_rounded,
                                  color: AppTheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.industry,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textMuted,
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  final String title;
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationsTap;

  const _Header({
    required this.userName,
    required this.title,
    required this.onProfileTap,
    required this.onNotificationsTap,
  });

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }

  String _firstName(String name) {
    final n = name.trim();
    if (n.isEmpty) return 'there';
    return n.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final initials =
        userName.isNotEmpty ? userName.trim()[0].toUpperCase() : 'U';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good ${_greeting()}, ${_firstName(userName)}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onNotificationsTap,
            child: const NotificationBell(),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onRaiseCapital;
  final VoidCallback onViewAnalytics;
  final VoidCallback onManageUpdates;

  const _QuickActions({
    required this.onRaiseCapital,
    required this.onViewAnalytics,
    required this.onManageUpdates,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            title: 'Raise Capital',
            icon: Icons.add_circle_rounded,
            iconBg: AppTheme.primaryLight,
            iconColor: AppTheme.primary,
            onTap: onRaiseCapital,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            title: 'View Analytics',
            icon: Icons.show_chart_rounded,
            iconBg: AppTheme.secondaryLight,
            iconColor: AppTheme.secondary,
            onTap: onViewAnalytics,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            title: 'Manage Updates',
            icon: Icons.notifications_active_outlined,
            iconBg: AppTheme.surfaceVariant,
            iconColor: AppTheme.textSecondary,
            onTap: onManageUpdates,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  const _ActionTile({
    required this.title,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.softShadow,
          border: Border.all(color: AppTheme.border.withOpacity(0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApprovalProgressCard extends StatelessWidget {
  final List<StartupModel> startups;

  const _ApprovalProgressCard({required this.startups});

  @override
  Widget build(BuildContext context) {
    if (startups.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = startups.length;
    final approved =
        startups.where((s) => s.status == StartupStatus.approved).length;
    final pct = total > 0 ? (approved / total * 100).toDouble() : 0.0;

    return FintechFundingProgressCard(
      progressPercent: pct,
      raisedAmount: approved.toDouble(),
      targetAmount: total.toDouble(),
      milestoneText: total > 0
          ? '${(approved / total * 100).toStringAsFixed(0)}% Approval Rate'
          : 'No startups submitted',
    );
  }
}

class _ApprovalProgressCardSkeleton extends StatelessWidget {
  const _ApprovalProgressCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerContainer(width: 230, height: 16, borderRadius: 8),
          SizedBox(height: 14),
          Center(
            child: ShimmerContainer(width: 150, height: 150, borderRadius: 999),
          ),
          SizedBox(height: 10),
          ShimmerContainer(width: 180, height: 16, borderRadius: 8),
        ],
      ),
    );
  }
}

class _StartupActivityList extends StatelessWidget {
  final List<StartupModel> startups;

  const _StartupActivityList({required this.startups});

  Color _chipColor(StartupStatus status) => switch (status) {
        StartupStatus.approved => AppTheme.success,
        StartupStatus.rejected => AppTheme.error,
        StartupStatus.suspended => AppTheme.warning,
        StartupStatus.submitted => AppTheme.primary,
        _ => AppTheme.primary,
      };

  @override
  Widget build(BuildContext context) {
    final items = [...startups]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final top = items.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Startup Activity',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        if (top.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border.withOpacity(0.7)),
            ),
            child: const Text(
              'No startup activity yet.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: top.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final s = top[index];
              final chipColor = _chipColor(s.status);
              final initials = s.name.trim().isNotEmpty
                  ? s.name.trim()[0].toUpperCase()
                  : '?';
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border.withOpacity(0.7)),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: chipColor.withOpacity(0.15),
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: chipColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FDRBadge(startupNumber: s.startupNumber),
                          const SizedBox(height: 4),
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: chipColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: chipColor.withOpacity(0.35)),
                            ),
                            child: Text(
                              s.status.displayName.toUpperCase(),
                              style: TextStyle(
                                color: chipColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      AppFormatters.relativeTime(s.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ProfitDistributionPanel extends ConsumerWidget {
  final List<StartupModel> startups;

  const _ProfitDistributionPanel({required this.startups});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approved =
        startups.where((s) => s.status == StartupStatus.approved).toList();
    if (approved.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: const Text(
          'Profit Distribution appears once a startup is approved and rounds are closed.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Color(0xFF6B7280),
            height: 1.5,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Profit Distribution',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111827),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 16),
        ...approved.map((startup) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _ProfitStartupCard(startup: startup),
            )),
      ],
    );
  }
}

class _ProfitStartupCard extends ConsumerWidget {
  final StartupModel startup;

  const _ProfitStartupCard({required this.startup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roundsAsync = ref.watch(startupRoundsProvider(startup.id));
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: roundsAsync.when(
        loading: () => const ShimmerContainer(
            width: double.infinity, height: 120, borderRadius: 12),
        error: (e, _) => Text('Failed to load rounds: \$e',
            style: const TextStyle(color: Color(0xFFDC2626))),
        data: (rounds) {
          final closedRounds =
              rounds.where((r) => r.status == RoundStatus.closed).toList();
          if (closedRounds.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  startup.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'No closed funding rounds yet.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                startup.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 16),
              ...closedRounds.map((round) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ProfitRoundCard(round: round),
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _ProfitRoundCard extends ConsumerStatefulWidget {
  final FundingRoundModel round;

  const _ProfitRoundCard({required this.round});

  @override
  ConsumerState<_ProfitRoundCard> createState() => _ProfitRoundCardState();
}

class _ProfitRoundCardState extends ConsumerState<_ProfitRoundCard> {
  final _valuationController = TextEditingController();

  @override
  void dispose() {
    _valuationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final investmentsAsync =
        ref.watch(roundInvestmentsProvider(widget.round.id));
    final currentValuationUsd =
        double.tryParse(_valuationController.text.trim()) ?? 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.round.title,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Color(0xFF111827)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Current Company Valuation (USD)',
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Color(0xFF374151)),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _valuationController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: 'Enter current valuation',
              helperText:
                  'Enter the current valuation to calculate each investor\'s profit share',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          investmentsAsync.when(
            loading: () => const ShimmerContainer(
                width: double.infinity, height: 180, borderRadius: 8),
            error: (e, _) => Text('Failed to load investors: $e',
                style: const TextStyle(color: Color(0xFFDC2626), fontSize: 14)),
            data: (investments) {
              final investors =
                  _DistributionInvestor.groupFromInvestments(investments);
              final totalRaised = investors.fold<double>(
                  0, (sum, item) => sum + item.investedUsd);

              if (investors.isEmpty) {
                return const Text(
                  'No investors found for this round.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
                );
              }

              final rows = investors
                  .map(
                    (investor) => DataRow(
                      cells: [
                        DataCell(Text(investor.investorName)),
                        DataCell(Text(
                            '\$${investor.investedUsd.toStringAsFixed(2)}')),
                        DataCell(Text(
                            '${investor.ownershipPercent(totalRaised).toStringAsFixed(2)}%')),
                        DataCell(Text(
                            '\$${investor.profitOwed(currentValuationUsd, totalRaised).toStringAsFixed(2)}')),
                      ],
                    ),
                  )
                  .toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Preview Distribution',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF374151)),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Investor')),
                        DataColumn(label: Text('Invested')),
                        DataColumn(label: Text('Share')),
                        DataColumn(label: Text('Profit Owed')),
                      ],
                      rows: rows,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Payout Confirmation',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF374151)),
                  ),
                  const SizedBox(height: 12),
                  ...investors.map(
                    (investor) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _DistributionControls(
                        round: widget.round,
                        investor: investor,
                        totalRaisedUsd: totalRaised,
                        currentValuationController: _valuationController,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DistributionInvestor {
  final String investorId;
  final String investorName;
  final double investedUsd;

  const _DistributionInvestor({
    required this.investorId,
    required this.investorName,
    required this.investedUsd,
  });

  double ownershipPercent(double totalRaisedUsd) =>
      totalRaisedUsd <= 0 ? 0 : (investedUsd / totalRaisedUsd) * 100;

  double profitOwed(double currentValuationUsd, double totalRaisedUsd) {
    if (currentValuationUsd <= 0 || totalRaisedUsd <= 0) return 0;
    final shareValue =
        (ownershipPercent(totalRaisedUsd) / 100) * currentValuationUsd;
    final profit = shareValue - investedUsd;
    return profit < 0 ? 0 : profit;
  }

  static List<_DistributionInvestor> groupFromInvestments(
      List<InvestmentModel> investments) {
    final grouped = <String, _DistributionInvestor>{};
    for (final item in investments) {
      final current = grouped[item.investorId];
      if (current == null) {
        grouped[item.investorId] = _DistributionInvestor(
          investorId: item.investorId,
          investorName:
              item.investorName.isEmpty ? 'Investor' : item.investorName,
          investedUsd: item.amount,
        );
      } else {
        grouped[item.investorId] = _DistributionInvestor(
          investorId: item.investorId,
          investorName: item.investorName.isEmpty
              ? current.investorName
              : item.investorName,
          investedUsd: current.investedUsd + item.amount,
        );
      }
    }
    return grouped.values.toList();
  }
}

class _DistributionControls extends StatefulWidget {
  final FundingRoundModel round;
  final _DistributionInvestor investor;
  final double totalRaisedUsd;
  final TextEditingController currentValuationController;

  const _DistributionControls({
    required this.round,
    required this.investor,
    required this.totalRaisedUsd,
    required this.currentValuationController,
  });

  @override
  State<_DistributionControls> createState() => _DistributionControlsState();
}

class _DistributionControlsState extends State<_DistributionControls> {
  bool _markedPaid = false;
  bool _isRecording = false;
  String _method = 'bank_transfer';
  final _referenceController = TextEditingController();

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentValuationUsd =
        double.tryParse(widget.currentValuationController.text.trim()) ?? 0.0;
    final ownershipPercent =
        widget.investor.ownershipPercent(widget.totalRaisedUsd);
    final profitOwed =
        widget.investor.profitOwed(currentValuationUsd, widget.totalRaisedUsd);
    final canRecord = _markedPaid &&
        _referenceController.text.trim().isNotEmpty &&
        currentValuationUsd > 0 &&
        profitOwed > 0 &&
        !_isRecording;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.investor.investorName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Switch.adaptive(
                value: _markedPaid,
                onChanged: (value) => setState(() => _markedPaid = value),
              ),
              const SizedBox(width: 6),
              const Text('Mark as Paid',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
            ],
          ),
          const SizedBox(height: 8),
          Text('Ownership: ${ownershipPercent.toStringAsFixed(2)}%',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
          Text('Profit owed: \$${profitOwed.toStringAsFixed(2)}',
              style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF111827),
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _method,
            items: const [
              DropdownMenuItem(
                  value: 'bank_transfer', child: Text('Bank Transfer')),
              DropdownMenuItem(value: 'easypaisa', child: Text('EasyPaisa')),
              DropdownMenuItem(value: 'jazzcash', child: Text('JazzCash')),
            ],
            onChanged: (value) => setState(() => _method = value ?? _method),
            decoration: const InputDecoration(labelText: 'Payout Method'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _referenceController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Transaction Reference',
              hintText: 'Bank receipt / EasyPaisa ID',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: _isRecording
                      ? 'Recording distribution on Ethereum...'
                      : 'Record on Blockchain',
                  isLoading: _isRecording,
                  onPressed: canRecord ? _recordDistribution : null,
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: widget.currentValuationController.text.trim().isEmpty
                    ? null
                    : () async {
                        final url = Uri.parse('https://sepolia.etherscan.io');
                        await launchUrl(url,
                            mode: LaunchMode.externalApplication);
                      },
                child: const Text('View proof'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _recordDistribution() async {
    final currentValuationUsd =
        double.tryParse(widget.currentValuationController.text.trim()) ?? 0.0;
    final ownershipBasisPoints =
        (widget.investor.ownershipPercent(widget.totalRaisedUsd) * 100).round();
    final profitAmountUsd =
        widget.investor.profitOwed(currentValuationUsd, widget.totalRaisedUsd);
    final profitAmountCents = (profitAmountUsd * 100).round();
    final investmentAmountCents = (widget.investor.investedUsd * 100).round();
    final totalRoundValueCents = (currentValuationUsd * 100).round();
    final distributionId =
        'dist_${widget.round.id}_${widget.investor.investorId}_${DateTime.now().millisecondsSinceEpoch}';

    setState(() => _isRecording = true);
    try {
      final receipt = await BlockchainService.recordProfitDistribution(
        distributionId: distributionId,
        roundId: widget.round.id,
        startupId: widget.round.startupId,
        investorId: widget.investor.investorId,
        investmentAmountCents: investmentAmountCents,
        totalRoundValueCents: totalRoundValueCents,
        ownershipBasisPoints: ownershipBasisPoints,
        profitAmountCents: profitAmountCents,
        payoutMethod: _method,
        payoutReference: _referenceController.text.trim(),
      );

      final docs = await FirebaseFirestore.instance
          .collection('investments')
          .where('roundId', isEqualTo: widget.round.id)
          .where('investorId', isEqualTo: widget.investor.investorId)
          .get();

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in docs.docs) {
        batch.update(doc.reference, {
          'ownershipPercent':
              widget.investor.ownershipPercent(widget.totalRaisedUsd),
          'ownershipBasisPoints': ownershipBasisPoints,
          'distributionStatus': 'recorded_on_chain',
          'distributionTxHash': receipt.txHash,
          'distributionRecordedAt': FieldValue.serverTimestamp(),
          'profitAmountUsd': profitAmountUsd,
          'distributionPayoutMethod': _method,
          'distributionPayoutReference': _referenceController.text.trim(),
          'companyValuationAtDistribution': currentValuationUsd,
        });
      }
      batch.update(
          FirebaseFirestore.instance
              .collection('fundingRounds')
              .doc(widget.round.id),
          {
            'totalDistributedUsd': FieldValue.increment(profitAmountUsd),
            'lastDistributionAt': FieldValue.serverTimestamp(),
            'distributionCount': FieldValue.increment(1),
          });
      await batch.commit();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recorded on blockchain: ${receipt.shortHash}')),
      );
      if (receipt.explorerUrl.isNotEmpty) {
        await launchUrl(Uri.parse(receipt.explorerUrl),
            mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to record distribution: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isRecording = false);
      }
    }
  }
}

class _ActivitySkeleton extends StatelessWidget {
  const _ActivitySkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ShimmerContainer(width: 240, height: 16, borderRadius: 8),
        const SizedBox(height: 14),
        ...List.generate(
          3,
          (index) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                ShimmerContainer(width: 44, height: 44, borderRadius: 999),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerContainer(width: 180, height: 14, borderRadius: 8),
                      SizedBox(height: 8),
                      ShimmerContainer(width: 120, height: 12, borderRadius: 8),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                ShimmerContainer(width: 52, height: 12, borderRadius: 8),
              ],
            ),
          ),
        ),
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
