import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/round_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../core/constants/breakpoints.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../shared/widgets/shimmer_loading.dart';

import '../../investments/domain/payment_notifier.dart';
import 'widgets/round_detail_desktop.dart';

class RoundDetailScreen extends ConsumerWidget {
  final String startupId;
  final String roundId;

  const RoundDetailScreen({
    super.key,
    required this.startupId,
    required this.roundId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roundAsync = ref.watch(roundDetailProvider(roundId));
    final user = ref.watch(authNotifierProvider).user;

    return roundAsync.when(
      loading: () => const Scaffold(body: Center(child: LoadingIndicator())),
      error: (e, _) => Scaffold(body: ErrorView(message: e.toString())),
      data: (round) {
        if (round == null) {
          return const Scaffold(body: ErrorView(message: 'Round not found'));
        }
        final r = round;
        final isInvestor = user?.role == UserRole.investor;
        final isAdmin = user?.role == UserRole.admin;
        final canInvest = isInvestor && r.isOpen;
        final canRelease = isAdmin &&
            r.status.name == 'closed' &&
            r.settlementStatus != 'released';

        if (MediaQuery.sizeOf(context).width >= kDesktopBreakpoint) {
          return RoundDetailDesktopView(
            round: r,
            canInvest: canInvest,
            canRelease: canRelease,
            isAdmin: isAdmin,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/startups/${r.startupId}');
              }
            },
            onInvest: () => context.push(
              '/startups/$startupId/rounds/$roundId/invest',
            ),
            onRelease: () => _releaseFunds(context, ref, r),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                if (r.startupLogoUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Hero(
                      tag: 'startup_logo_${r.startupId}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: r.startupLogoUrl!,
                          width: 32,
                          height: 32,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              const ShimmerContainer(width: 32, height: 32),
                        ),
                      ),
                    ),
                  ),
                Expanded(child: Text(r.title)),
              ],
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RoundStats(round: r),
                const SizedBox(height: AppSizes.lg),
                _RoundInfo(round: r),
                const SizedBox(height: AppSizes.xl),
                if (canInvest)
                  AppButton(
                    label:
                        'Invest Now — Min ${AppFormatters.currencyCompact(r.minInvestment)}',
                    onPressed: () => context
                        .push('/startups/$startupId/rounds/$roundId/invest'),
                  ),
                if (canRelease)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSizes.md),
                    child: AppButton(
                      label: 'Release Funds to Startup',
                      variant: AppButtonVariant.primary,
                      onPressed: () => _releaseFunds(context, ref, r),
                    ),
                  ),
                if (isAdmin && r.settlementStatus == 'released')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(top: 16),
                    decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3))),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 12),
                        Text('Funds have been released to startup',
                            style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> _releaseFunds(
  BuildContext context,
  WidgetRef ref,
  FundingRoundModel round,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFFFFFFFF),
      title: const Text(
        'Release Funds?',
        style: TextStyle(color: Color(0xFF1A1A1A)),
      ),
      content: Text(
        'This will release total ${AppFormatters.currencyCompact(round.raisedAmount)} to the startup. This action is irreversible and will be logged on the blockchain.',
        style: const TextStyle(color: Color(0xFF525A66)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: Colors.green),
          child: const Text('Release Funds'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  try {
    await ref.read(paymentRepositoryProvider).releaseFundsToStartup(round.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Funds released successfully!')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

class _RoundStats extends StatelessWidget {
  final FundingRoundModel round;
  const _RoundStats({required this.round});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 2.2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            _MetricTile(
              label: 'Raised',
              value: AppFormatters.currencyCompact(round.raisedAmount),
              icon: Icons.trending_up,
              color: AppTheme.primary,
            ),
            _MetricTile(
              label: 'Target',
              value: AppFormatters.currencyCompact(round.targetAmount),
              icon: Icons.flag_outlined,
            ),
            _MetricTile(
              label: 'Investors',
              value: round.investorCount.toString(),
              icon: Icons.people_outline,
            ),
            _MetricTile(
              label: 'Progress',
              value: AppFormatters.percentage(round.progressPercent),
              icon: Icons.pie_chart_outline,
              color: round.progressPercent >= 100
                  ? AppTheme.success
                  : AppTheme.secondary,
            ),
          ],
        ),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: round.progressPercent / 100,
            minHeight: 12,
            backgroundColor: AppTheme.surfaceVariant,
            valueColor: AlwaysStoppedAnimation<Color>(
                round.progressPercent >= 100
                    ? AppTheme.success
                    : AppTheme.primary),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (color ?? AppTheme.textMuted).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color ?? AppTheme.textMuted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: AppTheme.numeric.copyWith(
                    color: color ?? AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundInfo extends StatelessWidget {
  final FundingRoundModel round;
  const _RoundInfo({required this.round});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DETAILS', style: AppTheme.sectionLabel),
        const SizedBox(height: 12),
        _InfoRow(
            'Minimum Investment', AppFormatters.currency(round.minInvestment)),
        _InfoRow(
            'Remaining', AppFormatters.currencyCompact(round.remainingAmount)),
        _InfoRow('Deadline', AppFormatters.date(round.deadline)),
        _InfoRow('Status', round.status.displayName),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textMuted)),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
