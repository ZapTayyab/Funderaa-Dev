import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/admin_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AdminStartupListScreen extends ConsumerStatefulWidget {
  const AdminStartupListScreen({super.key});

  @override
  ConsumerState<AdminStartupListScreen> createState() =>
      _AdminStartupListScreenState();
}

class _AdminStartupListScreenState
    extends ConsumerState<AdminStartupListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminNotifierProvider.notifier).loadMetrics();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metricsState = ref.watch(adminNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.adminPanel),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'All Startups'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (metricsState.metrics != null)
            _MetricsBanner(metrics: metricsState.metrics!),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _PendingStartupsList(),
                _AllStartupsList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsBanner extends StatelessWidget {
  final Map<String, dynamic> metrics;
  const _MetricsBanner({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.blockchainGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: AppSizes.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _Metric('Startups', metrics['totalStartups']?.toString() ?? '-'),
          _Metric('Investors', metrics['totalInvestors']?.toString() ?? '-'),
          _Metric(
              'Raised',
              AppFormatters.currencyCompact(
                  (metrics['totalRaised'] as num?)?.toDouble() ?? 0)),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  const _Metric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: AppTheme.numeric.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
        Text(label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            )),
      ],
    );
  }
}

class _PendingStartupsList extends ConsumerWidget {
  const _PendingStartupsList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pendingStartupsAdminProvider);
    return async.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(AppSizes.md),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(height: AppSizes.sm),
        itemBuilder: (_, __) => const ShimmerCard(),
      ),
      error: (e, _) => ErrorView(message: e.toString()),
      data: (startups) {
        if (startups.isEmpty) {
          return const EmptyStateView(
            title: 'No pending startups',
            subtitle: 'All caught up! 🎉',
            icon: Icons.check_circle_outline,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSizes.md),
          itemCount: startups.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSizes.sm),
          itemBuilder: (_, i) => _AdminStartupCard(startup: startups[i]),
        );
      },
    );
  }
}

class _AllStartupsList extends ConsumerWidget {
  const _AllStartupsList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(allStartupsAdminProvider);
    return async.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(AppSizes.md),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(height: AppSizes.sm),
        itemBuilder: (_, __) => const ShimmerCard(),
      ),
      error: (e, _) => ErrorView(message: e.toString()),
      data: (startups) {
        if (startups.isEmpty) {
          return const EmptyStateView(
            title: 'No startups found',
            icon: Icons.business_outlined,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSizes.md),
          itemCount: startups.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSizes.sm),
          itemBuilder: (_, i) => _AdminStartupCard(startup: startups[i]),
        );
      },
    );
  }
}

class _AdminStartupCard extends StatelessWidget {
  final StartupModel startup;
  const _AdminStartupCard({required this.startup});

  Color get _statusColor => switch (startup.status) {
        StartupStatus.approved => AppTheme.success,
        StartupStatus.rejected => AppTheme.error,
        StartupStatus.pending => AppTheme.warning,
        _ => AppTheme.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: () => context.push('/admin/startups/${startup.id}'),
      accentColor: _statusColor,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Hero(
            tag: 'startup_logo_${startup.id}',
            child: Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: _statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: startup.logoUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: startup.logoUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            const ShimmerContainer(width: 40, height: 40),
                        errorWidget: (context, url, error) => Icon(
                          Icons.rocket_launch_rounded,
                          color: _statusColor,
                          size: 20,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.rocket_launch_rounded,
                      color: _statusColor,
                      size: 20,
                    ),
            ),
          ),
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
                const SizedBox(height: 4),
                Text(
                  'by ${startup.founderName}',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _statusColor.withOpacity(0.2)),
            ),
            child: Text(
              startup.status.displayName.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: _statusColor,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}