import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/startup_notifier.dart';
import '../../auth/domain/auth_notifier.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/fdr_badge.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/widgets/venture_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import './widgets/diligence_report_widget.dart';

class StartupDetailScreen extends ConsumerWidget {
  final String startupId;

  const StartupDetailScreen({super.key, required this.startupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startupAsync = ref.watch(startupDetailProvider(startupId));
    final user = ref.watch(authNotifierProvider).user;

    return startupAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Loading...')),
        body: const Padding(
          padding: EdgeInsets.all(AppSizes.md),
          child: Column(
            children: [
              Row(
                children: [
                  ShimmerContainer(width: 72, height: 72, borderRadius: 12),
                  SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerContainer(width: 150, height: 24),
                      SizedBox(height: 8),
                      ShimmerContainer(width: 100, height: 16),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 32),
              ShimmerVitals(),
            ],
          ),
        ),
      ),
      error: (e, _) => Scaffold(body: ErrorView(message: e.toString())),
      data: (startup) {
        if (startup == null) {
          return const Scaffold(body: ErrorView(message: 'Startup not found'));
        }
        final s = startup;
        final isOwner = user?.uid == s.founderId;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.name),
            actions: [
              if (isOwner)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push('/startups/$startupId/edit'),
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(startupDetailProvider(startupId));
              ref.invalidate(startupRoundsProvider(startupId));
              await Future.delayed(const Duration(milliseconds: 500));
            },
            color: AppTheme.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StartupHeader(startup: s),
                  const SizedBox(height: AppSizes.lg),
                  _InfoSection(startup: s),
                  if (s.website != null) ...[
                    const SizedBox(height: AppSizes.md),
                    _VisitWebsiteButton(website: s.website!),
                  ],
                  const SizedBox(height: AppSizes.lg),
                  DiligenceReportWidget(startup: s),
                  const SizedBox(height: AppSizes.lg),
                  _RoundsSection(startupId: startupId, isOwner: isOwner),
                ],
              ),
            ),
          ),
          floatingActionButton: isOwner
              ? FloatingActionButton.extended(
                  onPressed: () =>
                      context.push('/startups/$startupId/rounds/create'),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Round'),
                  backgroundColor: AppTheme.primary,
                )
              : null,
        );
      },
    );
  }
}

class _StartupHeader extends StatelessWidget {
  final StartupModel startup;
  const _StartupHeader({required this.startup});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Hero(
          tag: 'startup_logo_${startup.id}',
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            ),
            child: startup.logoUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    child: CachedNetworkImage(
                      imageUrl: startup.logoUrl!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const ShimmerContainer(width: 72, height: 72),
                      errorWidget: (context, url, error) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppTheme.primary,
                        size: 30,
                      ),
                    ),
                  )
                : const Icon(Icons.rocket_launch_rounded,
                    size: 36, color: AppTheme.primary),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'startup_name_${startup.id}',
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FDRBadge(startupNumber: startup.startupNumber, showCopyButton: true),
                          if (startup.isSpecialCategory) const SpecialCategoryBadge(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(startup.name,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              )),
                    ],
                  ),
                ),
              ),
              Text(startup.industry,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppTheme.primary)),
              if (startup.location != null)
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppTheme.textMuted),
                    const SizedBox(width: 2),
                    Text(startup.location!,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoSection extends StatelessWidget {
  final StartupModel startup;
  const _InfoSection({required this.startup});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ABOUT', style: AppTheme.sectionLabel),
        const SizedBox(height: 12),
        Text(
          startup.description,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 24),
        Text('VITALS', style: AppTheme.sectionLabel),
        const SizedBox(height: 12),
        _VitalsGrid(startup: startup),
      ],
    );
  }
}

class _VitalsGrid extends StatelessWidget {
  final StartupModel startup;
  const _VitalsGrid({required this.startup});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 2.5,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        _VitalTile(
          label: 'Industry',
          value: startup.industry,
          icon: Icons.business_outlined,
        ),
        _VitalTile(
          label: 'Team Size',
          value: '${startup.teamSize} people',
          icon: Icons.people_outline,
        ),
        _VitalTile(
          label: 'Location',
          value: startup.location ?? 'Remote',
          icon: Icons.location_on_outlined,
        ),
        _VitalTile(
          label: 'Founded',
          value: AppFormatters.date(startup.createdAt),
          icon: Icons.calendar_today_outlined,
          isNumeric: true,
        ),
        if (startup.website != null)
          _VitalTile(
            label: 'Website',
            value: startup.website!.replaceFirst('https://', '').replaceFirst('http://', ''),
            icon: Icons.language,
          ),
        _VitalTile(
          label: 'Status',
          value: startup.status.displayName.toUpperCase(),
          icon: Icons.verified_user_outlined,
          color: startup.status == StartupStatus.approved ? AppTheme.success : AppTheme.warning,
        ),
      ],
    );
  }
}

class _VitalTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final bool isNumeric;

  const _VitalTile({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.isNumeric = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? AppTheme.textMuted),
          const SizedBox(width: 10),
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
                  style: (isNumeric ? AppTheme.numeric : const TextStyle()).copyWith(
                    color: color ?? AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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

class _RoundsSection extends ConsumerWidget {
  final String startupId;
  final bool isOwner;

  const _RoundsSection({required this.startupId, required this.isOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roundsAsync = ref.watch(startupRoundsProvider(startupId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('FUNDING ROUNDS', style: AppTheme.sectionLabel),
        const SizedBox(height: 12),
        roundsAsync.when(
          loading: () => Column(
            children: List.generate(2, (_) => const ShimmerCard()),
          ),
          error: (e, _) => const Text('Error loading rounds'),
          data: (rounds) {
            if (rounds.isEmpty) {
              return const Text('No funding rounds yet.',
                  style: TextStyle(color: AppTheme.textMuted));
            }
            return Column(
              children: rounds
                  .map((r) => _RoundTile(
                      round: r,
                      startupId: startupId))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _VisitWebsiteButton extends StatelessWidget {
  final String website;
  const _VisitWebsiteButton({required this.website});

  String _formatWebsite(String url) {
    return url
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'^www\\.'), '');
  }

  Future<void> _openWebsite(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(website);
    if (uri == null) {
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Invalid website URL.'),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }
    if (!await canLaunchUrl(uri)) {
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Could not open the website.'),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _openWebsite(context),
        icon: const Icon(Icons.language_rounded),
        label: Text('Visit Website (${_formatWebsite(website)})'),
      ),
    );
  }
}

class _RoundTile extends StatelessWidget {
  final FundingRoundModel round;
  final String startupId;
  const _RoundTile({required this.round, required this.startupId});

  Color get _statusColor {
    if (round.progressPercent >= 100) return AppTheme.success;
    if (round.progressPercent > 50) return AppTheme.secondary;
    return AppTheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: () => context.push('/startups/$startupId/rounds/${round.id}'),
      accentColor: _statusColor,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                round.title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (round.isOpen ? AppTheme.success : AppTheme.textMuted).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: (round.isOpen ? AppTheme.success : AppTheme.textMuted).withOpacity(0.2),
                  ),
                ),
                child: Text(
                  round.status.displayName.toUpperCase(),
                  style: TextStyle(
                    color: round.isOpen ? AppTheme.success : AppTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: round.progressPercent / 100,
              backgroundColor: AppTheme.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(_statusColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppFormatters.currencyCompact(round.raisedAmount),
                style: AppTheme.numeric.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _statusColor,
                  fontSize: 14,
                ),
              ),
              Text(
                'of ${AppFormatters.currencyCompact(round.targetAmount)}',
                style: AppTheme.numeric.copyWith(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}