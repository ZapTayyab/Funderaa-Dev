import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/investment_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/investment_model.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';

class MyInvestmentsScreen extends ConsumerWidget {
  const MyInvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) return const SizedBox.shrink();

    final investmentsAsync = ref.watch(myInvestmentsProvider(user.uid));

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.myInvestments)),
      body: investmentsAsync.when(
        loading: () => const Center(child: LoadingIndicator()),
        error: (e, _) => ErrorView(message: e.toString()),
        data: (investments) {
          final list = investments.cast<InvestmentModel>();
          if (list.isEmpty) {
            return const EmptyStateView(
              title: 'No investments yet',
              subtitle: 'Browse startups and invest in promising rounds.',
              icon: Icons.trending_up_outlined,
            );
          }

          final total = list.fold(0.0, (sum, i) => sum + i.amount);

          return Column(
            children: [
              _TotalBanner(total: total, count: list.length),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSizes.md),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSizes.sm),
                  itemBuilder: (context, index) =>
                      _InvestmentTile(investment: list[index]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TotalBanner extends StatelessWidget {
  final double total;
  final int count;
  const _TotalBanner({required this.total, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.lg),
      color: AppTheme.primary,
      child: Column(
        children: [
          Text(
            AppFormatters.currency(total),
            style: AppTheme.numeric.copyWith(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Total across $count investment${count == 1 ? '' : 's'}',
            style: TextStyle(color: Colors.white.withOpacity(0.8)),
          ),
        ],
      ),
    );
  }
}

class _InvestmentTile extends StatelessWidget {
  final InvestmentModel investment;
  const _InvestmentTile({required this.investment});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (investment.status) {
      InvestmentStatus.confirmed => AppTheme.success,
      InvestmentStatus.failed => AppTheme.error,
      InvestmentStatus.refunded => AppTheme.warning,
      _ => AppTheme.textMuted,
    };

    return PremiumCard(
      accentColor: statusColor,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        children: [
          Hero(
            tag: 'startup_logo_${investment.startupId}',
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                border: Border.all(color: AppTheme.primary.withOpacity(0.1)),
              ),
              child: investment.startupLogoUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      child: CachedNetworkImage(
                        imageUrl: investment.startupLogoUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const ShimmerContainer(width: 48, height: 48),
                        errorWidget: (context, url, error) => const Icon(Icons.rocket_launch_rounded,
                            color: AppTheme.primary),
                      ),
                    )
                  : const Icon(Icons.rocket_launch_rounded,
                      color: AppTheme.primary),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  investment.startupName,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${investment.roundTitle} · ${AppFormatters.relativeTime(investment.createdAt)}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                AppFormatters.currency(investment.amount),
                style: AppTheme.numeric.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius:
                      BorderRadius.circular(AppSizes.radiusFull),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Text(
                  investment.status.name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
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