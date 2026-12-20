import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/enums/round_status.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/fdr_badge.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/venture_card.dart';
import '../../auth/domain/auth_notifier.dart';
import '../domain/startup_notifier.dart';
import './widgets/diligence_report_widget.dart';

const Color _kPageBackground = Color(0xFFF8FAFC);
const Color _kCardBorder = Color(0xFFE2E8F0);
const Color _kHeading = Color(0xFF0F172A);
const Color _kBody = Color(0xFF475569);
const Color _kMuted = Color(0xFF64748B);
const Color _kAccent = Color(0xFF2563EB);
const Color _kAccentSoft = Color(0xFFEFF6FF);

const BoxDecoration _kCardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(16)),
  border: Border.fromBorderSide(BorderSide(color: _kCardBorder)),
  boxShadow: [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ],
);

AppBar _profileAppBar(BuildContext context) {
  return AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
    leading: IconButton(
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back_rounded, color: _kHeading),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/dashboard');
        }
      },
    ),
    title: const Text(
      'Startup Profile',
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: _kHeading,
      ),
    ),
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(1),
      child: Divider(height: 1, thickness: 1, color: _kCardBorder),
    ),
  );
}

String _displayWebsite(String url) {
  return url
      .trim()
      .replaceFirst(RegExp(r'^https?://'), '')
      .replaceFirst(RegExp(r'^www\.'), '')
      .replaceFirst(RegExp(r'/$'), '');
}

String _formatNumber(num value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(1);
}

({Color foreground, Color background}) _startupStatusColors(
  StartupStatus status,
) {
  return switch (status) {
    StartupStatus.approved => (
        foreground: const Color(0xFF15803D),
        background: const Color(0xFFDCFCE7),
      ),
    StartupStatus.rejected => (
        foreground: const Color(0xFFB91C1C),
        background: const Color(0xFFFEE2E2),
      ),
    StartupStatus.underReview => (
        foreground: const Color(0xFF1D4ED8),
        background: const Color(0xFFDBEAFE),
      ),
    StartupStatus.conditionallyApproved => (
        foreground: const Color(0xFFB45309),
        background: const Color(0xFFFEF3C7),
      ),
    StartupStatus.suspended => (
        foreground: const Color(0xFFC2410C),
        background: const Color(0xFFFFEDD5),
      ),
    StartupStatus.submitted => (
        foreground: const Color(0xFF475569),
        background: const Color(0xFFF1F5F9),
      ),
  };
}

({Color foreground, Color background}) _roundStatusColors(
  FundingRoundModel round,
) {
  if (round.isOpen) {
    return (
      foreground: const Color(0xFF15803D),
      background: const Color(0xFFDCFCE7),
    );
  }
  return switch (round.status) {
    RoundStatus.closed => (
        foreground: const Color(0xFF1D4ED8),
        background: const Color(0xFFDBEAFE),
      ),
    RoundStatus.rejected => (
        foreground: const Color(0xFFB91C1C),
        background: const Color(0xFFFEE2E2),
      ),
    RoundStatus.open || RoundStatus.cancelled || RoundStatus.draft => (
        foreground: const Color(0xFF475569),
        background: const Color(0xFFF1F5F9),
      ),
  };
}

Color _roundProgressColor(FundingRoundModel round) {
  if (round.progressPercent >= 100) return AppTheme.success;
  if (round.isOpen) return _kAccent;
  return _kMuted;
}

class StartupDetailScreen extends ConsumerWidget {
  final String startupId;

  const StartupDetailScreen({super.key, required this.startupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startupAsync = ref.watch(startupDetailProvider(startupId));
    final user = ref.watch(authNotifierProvider).user;

    return startupAsync.when(
      loading: () => Scaffold(
        backgroundColor: _kPageBackground,
        appBar: _profileAppBar(context),
        body: const _LoadingBody(),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: _kPageBackground,
        appBar: _profileAppBar(context),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(startupDetailProvider(startupId)),
            ),
          ),
        ),
      ),
      data: (startup) {
        if (startup == null) {
          return Scaffold(
            backgroundColor: _kPageBackground,
            appBar: _profileAppBar(context),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ErrorView(
                  message: 'Startup not found',
                  onRetry: () =>
                      ref.invalidate(startupDetailProvider(startupId)),
                ),
              ),
            ),
          );
        }

        final isOwner = user?.uid == startup.founderId;
        return Scaffold(
          backgroundColor: _kPageBackground,
          appBar: _profileAppBar(context),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(startupDetailProvider(startupId));
              ref.invalidate(startupRoundsProvider(startupId));
              await Future.delayed(const Duration(milliseconds: 500));
            },
            color: _kAccent,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: _ProfileBody(startup: startup, isOwner: isOwner),
            ),
          ),
        );
      },
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width < 600 ? 16.0 : (width < 1100 ? 24.0 : 32.0);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontal, horizontal, horizontal, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: _kCardDecoration,
                padding: const EdgeInsets.all(24),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerContainer(width: 72, height: 72, borderRadius: 18),
                    SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerContainer(
                              width: 160, height: 18, borderRadius: 999),
                          SizedBox(height: 12),
                          ShimmerContainer(width: 240, height: 26),
                          SizedBox(height: 10),
                          ShimmerContainer(width: 180, height: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const ShimmerContainer(
                width: double.infinity,
                height: 150,
                borderRadius: 16,
              ),
              const SizedBox(height: 20),
              const ShimmerContainer(
                width: double.infinity,
                height: 200,
                borderRadius: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  final StartupModel startup;
  final bool isOwner;

  const _ProfileBody({required this.startup, required this.isOwner});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width < 600 ? 16.0 : (width < 1100 ? 24.0 : 32.0);

    final header = _ProfileHeaderCard(
      startup: startup,
      isOwner: isOwner,
      onEdit: () => context.push('/startups/${startup.id}/edit'),
      onCreateRound: () =>
          context.push('/startups/${startup.id}/rounds/create'),
    );
    final about = _SectionCard(
      title: 'About',
      child: Text(
        startup.description.trim().isEmpty
            ? 'No description provided yet.'
            : startup.description.trim(),
        style: TextStyle(
          fontSize: 14,
          height: 1.65,
          color: startup.description.trim().isEmpty ? _kMuted : _kBody,
        ),
      ),
    );
    final vitals = _SectionCard(
      title: 'Company Vitals',
      child: _VitalsGrid(startup: startup),
    );
    final rounds = _RoundsSection(startupId: startup.id, isOwner: isOwner);
    final diligence = DiligenceReportWidget(startup: startup);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(
          padding: EdgeInsets.fromLTRB(horizontal, horizontal, horizontal, 32),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final useTwoColumn = constraints.maxWidth >= 980;
              if (useTwoColumn) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header,
                    const SizedBox(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              about,
                              const SizedBox(height: 20),
                              vitals,
                              const SizedBox(height: 20),
                              diligence,
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 360,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [rounds],
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  header,
                  const SizedBox(height: 20),
                  about,
                  const SizedBox(height: 20),
                  vitals,
                  const SizedBox(height: 20),
                  rounds,
                  const SizedBox(height: 20),
                  diligence,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final StartupModel startup;
  final bool isOwner;
  final VoidCallback onEdit;
  final VoidCallback onCreateRound;

  const _ProfileHeaderCard({
    required this.startup,
    required this.isOwner,
    required this.onEdit,
    required this.onCreateRound,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    final website = startup.website?.trim();
    final hasWebsite = website != null && website.isNotEmpty;
    final location = startup.location?.trim();
    final hasLocation = location != null && location.isNotEmpty;
    final founded = startup.yearFounded != null
        ? 'Founded ${startup.yearFounded}'
        : 'Added ${AppFormatters.date(startup.createdAt)}';

    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      foregroundColor: _kHeading,
      side: const BorderSide(color: _kCardBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
    final primaryButtonStyle = FilledButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      backgroundColor: _kAccent,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );

    return Container(
      decoration: _kCardDecoration,
      padding: EdgeInsets.all(compact ? 20 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StartupLogo(startup: startup, size: compact ? 64 : 72),
              SizedBox(width: compact ? 16 : 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _StatusPill(status: startup.status),
                        FDRBadge(
                          startupNumber: startup.startupNumber,
                          showCopyButton: true,
                        ),
                        if (startup.isSpecialCategory)
                          const SpecialCategoryBadge(),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Hero(
                      tag: 'startup_name_${startup.id}',
                      child: Material(
                        color: Colors.transparent,
                        child: Text(
                          startup.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 21 : 26,
                            fontWeight: FontWeight.w700,
                            color: _kHeading,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        _MetaItem(
                          icon: Icons.business_outlined,
                          label: startup.industry,
                        ),
                        if (hasLocation)
                          _MetaItem(
                            icon: Icons.location_on_outlined,
                            label: location,
                          ),
                        _MetaItem(
                          icon: Icons.calendar_today_outlined,
                          label: founded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isOwner || hasWebsite) ...[
            const SizedBox(height: 22),
            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                if (isOwner)
                  FilledButton.icon(
                    onPressed: onCreateRound,
                    style: primaryButtonStyle,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Funding Round'),
                  ),
                if (isOwner)
                  OutlinedButton.icon(
                    onPressed: onEdit,
                    style: buttonStyle,
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit Startup'),
                  ),
                if (hasWebsite)
                  _WebsiteButton(website: website, style: buttonStyle),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StartupLogo extends StatelessWidget {
  final StartupModel startup;
  final double size;

  const _StartupLogo({required this.startup, required this.size});

  @override
  Widget build(BuildContext context) {
    final logoUrl = startup.logoUrl;
    return Hero(
      tag: 'startup_logo_${startup.id}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: _kAccentSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDBEAFE)),
        ),
        clipBehavior: Clip.antiAlias,
        child: logoUrl != null && logoUrl.trim().isNotEmpty
            ? CachedNetworkImage(
                imageUrl: logoUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => ShimmerContainer(
                  width: size,
                  height: size,
                  borderRadius: 18,
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.broken_image_outlined,
                  color: _kAccent,
                  size: 28,
                ),
              )
            : const Icon(
                Icons.rocket_launch_rounded,
                color: _kAccent,
                size: 32,
              ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final StartupStatus status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = _startupStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: colors.foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: _kMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: _kMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Container(
      decoration: _kCardDecoration,
      padding: EdgeInsets.all(compact ? 18 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _kHeading,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _VitalsGrid extends StatelessWidget {
  final StartupModel startup;

  const _VitalsGrid({required this.startup});

  @override
  Widget build(BuildContext context) {
    final location = startup.location?.trim();
    final website = startup.website?.trim();
    final stage = startup.currentStage?.trim();
    final monthlyRevenue = startup.monthlyRevenue?.trim();
    final founded = startup.yearFounded != null
        ? '${startup.yearFounded}'
        : AppFormatters.date(startup.createdAt);

    final vitals = <_Vital>[
      _Vital(
        label: 'Industry',
        value: startup.industry,
        icon: Icons.business_outlined,
      ),
      _Vital(
        label: 'Team Size',
        value:
            '${startup.teamSize} ${startup.teamSize == 1 ? 'person' : 'people'}',
        icon: Icons.people_outline_rounded,
      ),
      _Vital(
        label: 'Location',
        value: (location == null || location.isEmpty) ? 'Remote' : location,
        icon: Icons.location_on_outlined,
      ),
      _Vital(
        label: 'Founded',
        value: founded,
        icon: Icons.calendar_today_outlined,
      ),
      if (stage != null && stage.isNotEmpty)
        _Vital(
          label: 'Stage',
          value: stage,
          icon: Icons.trending_up_rounded,
        ),
      if (monthlyRevenue != null && monthlyRevenue.isNotEmpty)
        _Vital(
          label: 'Monthly Revenue',
          value: monthlyRevenue,
          icon: Icons.payments_outlined,
        ),
      if (startup.customerCount != null)
        _Vital(
          label: 'Customers',
          value: '${startup.customerCount}',
          icon: Icons.groups_outlined,
        ),
      if (startup.targetAmount != null && startup.targetAmount! > 0)
        _Vital(
          label: 'Target Raise',
          value:
              AppFormatters.currencyCompact(startup.targetAmount!.toDouble()),
          icon: Icons.savings_outlined,
        ),
      if (startup.equityOffered != null && startup.equityOffered! > 0)
        _Vital(
          label: 'Equity Offered',
          value: '${_formatNumber(startup.equityOffered!)}%',
          icon: Icons.pie_chart_outline_rounded,
        ),
      if (startup.valuation != null && startup.valuation! > 0)
        _Vital(
          label: 'Valuation',
          value: AppFormatters.currencyCompact(startup.valuation!.toDouble()),
          icon: Icons.account_balance_outlined,
        ),
      if (website != null && website.isNotEmpty)
        _Vital(
          label: 'Website',
          value: _displayWebsite(website),
          icon: Icons.language_rounded,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final width = constraints.maxWidth;
        final columns = width >= 680 ? 3 : (width >= 300 ? 2 : 1);
        final tileWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final vital in vitals)
              SizedBox(width: tileWidth, child: _VitalTile(vital: vital)),
          ],
        );
      },
    );
  }
}

class _Vital {
  final String label;
  final String value;
  final IconData icon;

  const _Vital({required this.label, required this.value, required this.icon});
}

class _VitalTile extends StatelessWidget {
  final _Vital vital;

  const _VitalTile({required this.vital});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: _kPageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _kCardBorder),
            ),
            child: Icon(vital.icon, size: 15, color: _kMuted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  vital.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: _kMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  vital.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _kHeading,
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

class _RoundsSection extends ConsumerWidget {
  final String startupId;
  final bool isOwner;

  const _RoundsSection({required this.startupId, required this.isOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roundsAsync = ref.watch(startupRoundsProvider(startupId));
    final compact = MediaQuery.sizeOf(context).width < 600;

    return Container(
      decoration: _kCardDecoration,
      padding: EdgeInsets.all(compact ? 18 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _kAccentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.savings_outlined,
                  size: 18,
                  color: _kAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Funding Rounds',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _kHeading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      roundsAsync.maybeWhen(
                        data: (rounds) => rounds.isEmpty
                            ? 'No rounds created yet'
                            : '${rounds.length} ${rounds.length == 1 ? 'round' : 'rounds'} • Tap a round for details',
                        orElse: () => 'Track capital raised across rounds',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: _kMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          roundsAsync.when(
            loading: () => const Column(
              children: [
                ShimmerContainer(
                  width: double.infinity,
                  height: 112,
                  borderRadius: 14,
                ),
                SizedBox(height: 12),
                ShimmerContainer(
                  width: double.infinity,
                  height: 112,
                  borderRadius: 14,
                ),
              ],
            ),
            error: (e, _) => _RoundsError(
              onRetry: () => ref.invalidate(startupRoundsProvider(startupId)),
            ),
            data: (rounds) {
              if (rounds.isEmpty) {
                return _EmptyRounds(
                  isOwner: isOwner,
                  onCreateRound: isOwner
                      ? () => context.push('/startups/$startupId/rounds/create')
                      : null,
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < rounds.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == rounds.length - 1 ? 0 : 12,
                      ),
                      child: _RoundCard(
                        round: rounds[i],
                        startupId: startupId,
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

class _RoundsError extends StatelessWidget {
  final VoidCallback onRetry;

  const _RoundsError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kPageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kCardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: _kMuted),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Could not load funding rounds.',
              style: TextStyle(fontSize: 13, color: _kBody),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: _kAccent,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _EmptyRounds extends StatelessWidget {
  final bool isOwner;
  final VoidCallback? onCreateRound;

  const _EmptyRounds({required this.isOwner, this.onCreateRound});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: _kPageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.savings_outlined,
              size: 20,
              color: _kMuted,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'No funding rounds yet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _kHeading,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isOwner
                ? 'Create your first round to start raising capital.'
                : 'This startup has not opened a funding round yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: _kMuted,
            ),
          ),
          if (isOwner && onCreateRound != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateRound,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                backgroundColor: _kAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create Funding Round'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoundCard extends StatelessWidget {
  final FundingRoundModel round;
  final String startupId;

  const _RoundCard({required this.round, required this.startupId});

  @override
  Widget build(BuildContext context) {
    final statusColors = _roundStatusColors(round);
    final progressColor = _roundProgressColor(round);
    final deadlineLabel = switch (round.status) {
      RoundStatus.open => round.isOpen
          ? 'Closes ${AppFormatters.date(round.deadline)}'
          : 'Deadline passed ${AppFormatters.date(round.deadline)}',
      RoundStatus.closed => 'Closed ${AppFormatters.date(round.deadline)}',
      _ => 'Deadline ${AppFormatters.date(round.deadline)}',
    };

    return Material(
      color: _kPageBackground,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/startups/$startupId/rounds/${round.id}'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kCardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      round.title,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColors.background,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      round.status.displayName,
                      style: TextStyle(
                        color: statusColors.foreground,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: round.progressPercent / 100,
                  minHeight: 7,
                  backgroundColor: _kCardBorder,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: AppFormatters.currencyCompact(
                              round.raisedAmount,
                            ),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _kHeading,
                            ),
                          ),
                          TextSpan(
                            text:
                                '  of ${AppFormatters.currencyCompact(round.targetAmount)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: _kMuted,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${round.progressPercent.round()}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: progressColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.group_outlined,
                    size: 14,
                    color: _kMuted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${round.investorCount} ${round.investorCount == 1 ? 'investor' : 'investors'}',
                    style: const TextStyle(fontSize: 11.5, color: _kMuted),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 3,
                    height: 3,
                    decoration: const BoxDecoration(
                      color: Color(0xFFCBD5E1),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.event_outlined,
                    size: 14,
                    color: _kMuted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      deadlineLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: _kMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebsiteButton extends StatelessWidget {
  final String website;
  final ButtonStyle style;

  const _WebsiteButton({required this.website, required this.style});

  Future<void> _openWebsite(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final normalized =
        website.contains('://') ? website : 'https://${website.trim()}';
    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.host.isEmpty) {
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
    return Tooltip(
      message: _displayWebsite(website),
      child: OutlinedButton.icon(
        onPressed: () => _openWebsite(context),
        style: style,
        icon: const Icon(Icons.language_rounded, size: 17),
        label: const Text('Visit Website'),
      ),
    );
  }
}
