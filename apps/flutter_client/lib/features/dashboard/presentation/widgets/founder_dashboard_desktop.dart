import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/startup_status.dart';
import '../../../../shared/models/funding_round_model.dart';
import '../../../../shared/models/startup_model.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/fdr_badge.dart';
import '../../../../shared/widgets/notification_bell.dart';
import '../../../../shared/widgets/shimmer_loading.dart';
import '../../../startups/domain/startup_notifier.dart';
import 'startup_picker_sheet.dart';

const Color _kDesktopBg = Color(0xFFF8FAFC);
const Color _kCardBorder = Color(0xFFE2E8F0);
const Color _kHeading = Color(0xFF0F172A);
const Color _kSubtext = Color(0xFF64748B);
const Color _kPrimaryBlue = Color(0xFF2563EB);

class FounderDashboardDesktop extends ConsumerWidget {
  final String userName;
  final AsyncValue<List<StartupModel>> startupsAsync;
  final VoidCallback onRefresh;
  final Widget Function(List<StartupModel> startups) profitDistributionBuilder;

  const FounderDashboardDesktop({
    super.key,
    required this.userName,
    required this.startupsAsync,
    required this.onRefresh,
    required this.profitDistributionBuilder,
  });

  List<FundingRoundModel> _watchFounderRounds(
    WidgetRef ref,
    List<StartupModel> startups,
  ) {
    final rounds = <FundingRoundModel>[];
    for (final startup in startups) {
      final asyncRounds = ref.watch(startupRoundsProvider(startup.id));
      final loaded = asyncRounds.valueOrNull;
      if (loaded != null) rounds.addAll(loaded);
    }
    return rounds;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startups = startupsAsync.valueOrNull ?? const <StartupModel>[];
    final rounds = _watchFounderRounds(ref, startups);
    final metrics = _FounderMetrics.from(startups, rounds);

    return ColoredBox(
      color: _kDesktopBg,
      child: RefreshIndicator(
        onRefresh: () async {
          onRefresh();
          await Future<void>.delayed(const Duration(milliseconds: 500));
        },
        color: _kPrimaryBlue,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DesktopHeader(
                      userName: userName,
                      approvedStartups: metrics.approved,
                    ),
                    const SizedBox(height: 24),
                    startupsAsync.when(
                      loading: () => const _DesktopDashboardSkeleton(),
                      error: (error, _) => _DesktopErrorCard(
                        message: error.toString(),
                        onRetry: onRefresh,
                      ),
                      data: (_) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _KpiStrip(
                            metrics: metrics,
                            onViewAnalytics: () =>
                                context.push(RouteNames.myStartups),
                            onManageUpdates: () =>
                                context.push(RouteNames.profile),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: _CurrentFundingProgressCard(
                                  metrics: metrics,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 7,
                                child: _RecentStartupActivityCard(
                                  startups: startups,
                                  onViewAll: () =>
                                      context.push(RouteNames.myStartups),
                                  onTapStartup: (startup) =>
                                      context.push('/startups/${startup.id}'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          profitDistributionBuilder(startups),
                        ],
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

class _FounderMetrics {
  final List<StartupModel> approved;
  final FundingRoundModel? currentRound;
  final double totalRaised;
  final double currentTarget;
  final double currentProgress;
  final int approvedCount;
  final double approvalPercent;

  const _FounderMetrics({
    required this.approved,
    required this.currentRound,
    required this.totalRaised,
    required this.currentTarget,
    required this.currentProgress,
    required this.approvedCount,
    required this.approvalPercent,
  });

  factory _FounderMetrics.from(
    List<StartupModel> startups,
    List<FundingRoundModel> rounds,
  ) {
    final approved =
        startups.where((s) => s.status == StartupStatus.approved).toList();
    final sortedRounds = [...rounds]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final openRounds = sortedRounds.where((r) => r.isOpen).toList();
    final FundingRoundModel? currentRound;
    if (openRounds.isNotEmpty) {
      currentRound = openRounds.first;
    } else if (sortedRounds.isNotEmpty) {
      currentRound = sortedRounds.first;
    } else {
      currentRound = null;
    }
    final totalRaised = rounds.fold<double>(
      0,
      (sum, round) => sum + round.raisedAmount,
    );
    final totalCount = startups.length;
    final approvalPercent =
        totalCount > 0 ? approved.length / totalCount * 100 : 0.0;
    return _FounderMetrics(
      approved: approved,
      currentRound: currentRound,
      totalRaised: totalRaised,
      currentTarget: currentRound?.targetAmount ?? 0,
      currentProgress: currentRound?.progressPercent.toDouble() ?? 0,
      approvedCount: approved.length,
      approvalPercent: approvalPercent,
    );
  }
}

class _DesktopHeader extends StatelessWidget {
  final String userName;
  final List<StartupModel> approvedStartups;

  const _DesktopHeader({
    required this.userName,
    required this.approvedStartups,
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

  void _handleRaiseCapital(BuildContext context) {
    if (approvedStartups.isEmpty) {
      context.showSnackBar(
        'Create round requires an approved startup',
        isError: true,
      );
      return;
    }
    showStartupPickerSheet(
      context: context,
      startups: approvedStartups,
      onSelected: (startupId) =>
          context.push('/startups/$startupId/rounds/create'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitle =
        'Good ${_greeting()}, ${_firstName(userName)} — track funding progress, manage rounds, and review startup activity.';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Founder Dashboard',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: _kHeading,
                  letterSpacing: -0.4,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: _kSubtext,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Tooltip(
          message: 'Notifications',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push(RouteNames.notifications),
            child: const NotificationBell(onLight: true),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: () => _handleRaiseCapital(context),
          icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
          label: const Text('Raise Capital'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _kHeading,
            backgroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            side: const BorderSide(color: Color(0xFFCBD5E1)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton.icon(
          onPressed: () => context.push(RouteNames.createStartup),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Create Startup'),
          style: FilledButton.styleFrom(
            backgroundColor: _kPrimaryBlue,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
            elevation: 0,
          ),
        ),
      ],
    );
  }
}

class _DesktopCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _DesktopCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _KpiLabel extends StatelessWidget {
  final IconData icon;
  final String text;

  const _KpiLabel({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: _kSubtext),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _kSubtext,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiStrip extends StatelessWidget {
  final _FounderMetrics metrics;
  final VoidCallback onViewAnalytics;
  final VoidCallback onManageUpdates;

  const _KpiStrip({
    required this.metrics,
    required this.onViewAnalytics,
    required this.onManageUpdates,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _TotalRaisedCard(metrics: metrics)),
          const SizedBox(width: 16),
          Expanded(child: _ActiveStartupsCard(metrics: metrics)),
          const SizedBox(width: 16),
          Expanded(child: _CampaignApprovalCard(metrics: metrics)),
          const SizedBox(width: 16),
          Expanded(
            child: _QuickActionsCard(
              onViewAnalytics: onViewAnalytics,
              onManageUpdates: onManageUpdates,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRaisedCard extends StatelessWidget {
  final _FounderMetrics metrics;

  const _TotalRaisedCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final hasRound = metrics.currentRound != null;
    final pillText = hasRound
        ? '${metrics.currentProgress.toStringAsFixed(0)}% of current target'
        : 'No active round yet';
    return _DesktopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KpiLabel(
            icon: Icons.account_balance_wallet_outlined,
            text: 'Total Raised',
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.currencyCompact(metrics.totalRaised),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _kHeading,
                height: 1.1,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              pillText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF15803D),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveStartupsCard extends StatelessWidget {
  final _FounderMetrics metrics;

  const _ActiveStartupsCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final top = metrics.approved.isNotEmpty ? metrics.approved.first : null;
    final subtitle =
        top != null ? '${top.name} • Approved' : 'No approved startups yet';
    return _DesktopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KpiLabel(
            icon: Icons.business_center_outlined,
            text: 'Active Startups',
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${metrics.approvedCount}',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _kHeading,
                height: 1.1,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: top != null
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF94A3B8),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _kSubtext,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CampaignApprovalCard extends StatelessWidget {
  final _FounderMetrics metrics;

  const _CampaignApprovalCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return _DesktopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KpiLabel(
            icon: Icons.fact_check_outlined,
            text: 'Campaign Approval',
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${metrics.approvalPercent.toStringAsFixed(0)}%',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _kHeading,
                height: 1.1,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Last Campaign Milestone',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: _kSubtext,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  final VoidCallback onViewAnalytics;
  final VoidCallback onManageUpdates;

  const _QuickActionsCard({
    required this.onViewAnalytics,
    required this.onManageUpdates,
  });

  @override
  Widget build(BuildContext context) {
    return _DesktopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KpiLabel(
            icon: Icons.bolt_rounded,
            text: 'Quick Actions',
          ),
          const SizedBox(height: 12),
          _QuickActionTile(
            icon: Icons.analytics_outlined,
            label: 'View Analytics',
            onTap: onViewAnalytics,
          ),
          const SizedBox(height: 8),
          _QuickActionTile(
            icon: Icons.campaign_outlined,
            label: 'Manage Updates',
            onTap: onManageUpdates,
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: _kDesktopBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _kCardBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15, color: _kPrimaryBlue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kHeading,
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

class _CurrentFundingProgressCard extends StatelessWidget {
  final _FounderMetrics metrics;

  const _CurrentFundingProgressCard({
    required this.metrics,
  });

  @override
  Widget build(BuildContext context) {
    final round = metrics.currentRound;
    final pct = metrics.currentProgress.clamp(0.0, 100.0).toDouble();
    final milestone = round != null
        ? '${round.title} • ${round.status.displayName}'
        : 'No funding rounds yet';

    return _DesktopCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Current Funding Progress',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _kHeading,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (round != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    round.status.displayName,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: _kPrimaryBlue,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 168,
              height: 168,
              child: CustomPaint(
                painter: _ProgressRingPainter(
                  progress: pct / 100,
                  strokeWidth: 14,
                  color: _kPrimaryBlue,
                  trackColor: const Color(0xFFE2E8F0),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${pct.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: _kHeading,
                              height: 1.1,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${AppFormatters.currencyCompact(round?.raisedAmount ?? 0)} Raised',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _kSubtext,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                Text(
                  'Target ${AppFormatters.currencyCompact(metrics.currentTarget)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _kPrimaryBlue,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  milestone,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: _kSubtext,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentStartupActivityCard extends StatelessWidget {
  final List<StartupModel> startups;
  final VoidCallback onViewAll;
  final ValueChanged<StartupModel> onTapStartup;

  const _RecentStartupActivityCard({
    required this.startups,
    required this.onViewAll,
    required this.onTapStartup,
  });

  Color _statusColor(StartupStatus status) => switch (status) {
        StartupStatus.approved => const Color(0xFF16A34A),
        StartupStatus.rejected => const Color(0xFFDC2626),
        StartupStatus.suspended => const Color(0xFFD97706),
        StartupStatus.conditionallyApproved => const Color(0xFFD97706),
        _ => _kPrimaryBlue,
      };

  @override
  Widget build(BuildContext context) {
    final items = [...startups]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recent = items.take(5).toList();

    return _DesktopCard(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent Startup Activity',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _kHeading,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  foregroundColor: _kPrimaryBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (recent.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: _kDesktopBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kCardBorder),
              ),
              child: const Text(
                'No startup activity yet.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _kSubtext,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFFF1F5F9),
              ),
              itemBuilder: (context, index) {
                final s = recent[index];
                final color = _statusColor(s.status);
                final initial = s.name.trim().isNotEmpty
                    ? s.name.trim()[0].toUpperCase()
                    : '?';
                return InkWell(
                  onTap: () => onTapStartup(s),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            initial,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      s.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: _kHeading,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FDRBadge(startupNumber: s.startupNumber),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: color.withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        s.status.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: color,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppFormatters.relativeTime(s.createdAt),
                                    maxLines: 1,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: _kSubtext,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  const _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0).toDouble();
    if (clamped <= 0) return;
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * clamped,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _DesktopDashboardSkeleton extends StatelessWidget {
  const _DesktopDashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    const kpiCard = _DesktopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerContainer(width: 90, height: 12),
          SizedBox(height: 14),
          ShimmerContainer(width: 70, height: 26),
          SizedBox(height: 12),
          ShimmerContainer(width: 110, height: 12),
        ],
      ),
    );
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: kpiCard),
            SizedBox(width: 16),
            Expanded(child: kpiCard),
            SizedBox(width: 16),
            Expanded(child: kpiCard),
            SizedBox(width: 16),
            Expanded(child: kpiCard),
          ],
        ),
        SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: _DesktopCard(
                padding: EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerContainer(width: 200, height: 16),
                    SizedBox(height: 24),
                    Center(
                      child: ShimmerContainer(
                        width: 168,
                        height: 168,
                        borderRadius: 999,
                      ),
                    ),
                    SizedBox(height: 20),
                    ShimmerContainer(width: 120, height: 14),
                  ],
                ),
              ),
            ),
            SizedBox(width: 20),
            Expanded(
              flex: 7,
              child: _DesktopCard(
                padding: EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerContainer(width: 200, height: 16),
                    SizedBox(height: 20),
                    ShimmerContainer(width: double.infinity, height: 56),
                    SizedBox(height: 12),
                    ShimmerContainer(width: double.infinity, height: 56),
                    SizedBox(height: 12),
                    ShimmerContainer(width: double.infinity, height: 56),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DesktopErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DesktopErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _DesktopCard(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ErrorView(message: message, isInline: true, onRetry: onRetry),
      ),
    );
  }
}
