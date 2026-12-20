import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/domain/auth_notifier.dart';
import '../domain/startup_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/routing/route_names.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/venture_card.dart';

/// Dedicated "My Startups" tab screen for the Founder bottom nav.
class MyStartupsScreen extends ConsumerWidget {
  const MyStartupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user!;
    final startupsAsync = ref.watch(founderStartupsProvider(user.uid));

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Startups'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: () => context.push(RouteNames.createStartup),
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add, size: 20),
            ),
          ),
        ],
      ),
      body: startupsAsync.when(
        loading: () => const Center(child: LoadingIndicator()),
        error: (e, st) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(founderStartupsProvider(user.uid)),
            ),
          ),
        ),
        data: (startups) {
          final list = startups.cast<StartupModel>();
          if (list.isEmpty) return _buildEmpty(context);
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(founderStartupsProvider(user.uid));
              await Future.delayed(const Duration(milliseconds: 500));
            },
            color: AppTheme.primary,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _StartupCard(startup: list[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppTheme.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.rocket_launch_outlined,
                  color: AppTheme.primary, size: 36),
            ),
            const SizedBox(height: 20),
            const Text(
              'Ready for liftoff?',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create your startup profile and start attracting investors',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.push(RouteNames.createStartup),
                child: const Text('Create Startup'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Card ──────────────────────────────────────────────────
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
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push('/startups/${startup.id}'),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.rocket_launch_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      startup.name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      startup.industry,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    if (startup.isSpecialCategory) ...[
                      const SizedBox(height: 6),
                      const SpecialCategoryBadge(),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusBg,
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: _statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  startup.status.displayName,
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
