import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/round_status.dart';
import '../../../../shared/models/funding_round_model.dart';
import '../../../../shared/widgets/shimmer_loading.dart';

const Color _kPageBackground = Color(0xFFF8FAFC);
const Color _kCardBorder = Color(0xFFE2E8F0);
const Color _kHeading = Color(0xFF0F172A);
const Color _kMuted = Color(0xFF64748B);
const Color _kDivider = Color(0xFFF1F5F9);
const Color _kAccent = Color(0xFF2563EB);
const Color _kAccentSoft = Color(0xFFEFF6FF);

const BoxDecoration _kKpiDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(14)),
  border: Border.fromBorderSide(BorderSide(color: _kCardBorder)),
);

const BoxDecoration _kCardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(16)),
  border: Border.fromBorderSide(BorderSide(color: _kCardBorder)),
  boxShadow: [
    BoxShadow(
      color: Color(0x080F172A),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ],
);

class RoundDetailDesktopView extends StatelessWidget {
  final FundingRoundModel round;
  final bool canInvest;
  final bool canRelease;
  final bool isAdmin;
  final VoidCallback onBack;
  final VoidCallback onInvest;
  final VoidCallback onRelease;

  const RoundDetailDesktopView({
    super.key,
    required this.round,
    required this.canInvest,
    required this.canRelease,
    required this.isAdmin,
    required this.onBack,
    required this.onInvest,
    required this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DesktopHeader(
                  round: round,
                  canInvest: canInvest,
                  canRelease: canRelease,
                  onBack: onBack,
                  onInvest: onInvest,
                  onRelease: onRelease,
                ),
                const SizedBox(height: 24),
                _DesktopKpiRow(round: round),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _FundingProgressCard(round: round),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 7,
                      child: _RoundDetailsCard(
                        round: round,
                        isAdmin: isAdmin,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopHeader extends StatelessWidget {
  final FundingRoundModel round;
  final bool canInvest;
  final bool canRelease;
  final VoidCallback onBack;
  final VoidCallback onInvest;
  final VoidCallback onRelease;

  const _DesktopHeader({
    required this.round,
    required this.canInvest,
    required this.canRelease,
    required this.onBack,
    required this.onInvest,
    required this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    final logoUrl = round.startupLogoUrl;
    final hasAction = canInvest || canRelease;

    return Row(
      key: const ValueKey('round_detail_header'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          key: const ValueKey('round_detail_back'),
          tooltip: 'Back',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          style: IconButton.styleFrom(
            foregroundColor: _kHeading,
            backgroundColor: Colors.white,
            side: const BorderSide(color: _kCardBorder),
            fixedSize: const Size(40, 40),
            minimumSize: const Size(40, 40),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        if (logoUrl != null) ...[
          const SizedBox(width: 12),
          Hero(
            tag: 'startup_logo_${round.startupId}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(
                imageUrl: logoUrl,
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                placeholder: (context, url) => const ShimmerContainer(
                  width: 36,
                  height: 36,
                  borderRadius: 10,
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.rocket_launch_rounded,
                  color: _kAccent,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  round.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: _kHeading,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _RoundStatusPill(round: round),
            ],
          ),
        ),
        if (hasAction) ...[
          const SizedBox(width: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canInvest)
                ElevatedButton.icon(
                  onPressed: onInvest,
                  icon: const Icon(Icons.trending_up_rounded, size: 17),
                  label: const Text('Invest Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              if (canRelease)
                OutlinedButton.icon(
                  onPressed: onRelease,
                  icon: const Icon(Icons.account_balance_wallet_outlined,
                      size: 17),
                  label: const Text('Release Funds'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kAccent,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFBFDBFE)),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RoundStatusPill extends StatelessWidget {
  final FundingRoundModel round;

  const _RoundStatusPill({required this.round});

  @override
  Widget build(BuildContext context) {
    final colors = _statusColors(round);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            round.status.displayName,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

({Color foreground, Color background}) _statusColors(
  FundingRoundModel round,
) {
  if (round.isOpen) {
    return (
      foreground: const Color(0xFF059669),
      background: const Color(0xFFECFDF5),
    );
  }
  return switch (round.status) {
    RoundStatus.closed => (
        foreground: _kAccent,
        background: _kAccentSoft,
      ),
    RoundStatus.rejected => (
        foreground: const Color(0xFFB91C1C),
        background: const Color(0xFFFEE2E2),
      ),
    RoundStatus.cancelled => (
        foreground: const Color(0xFFB45309),
        background: const Color(0xFFFEF3C7),
      ),
    RoundStatus.open || RoundStatus.draft => (
        foreground: _kMuted,
        background: const Color(0xFFF1F5F9),
      ),
  };
}

class _DesktopKpiRow extends StatelessWidget {
  final FundingRoundModel round;

  const _DesktopKpiRow({required this.round});

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const ValueKey('round_detail_kpi_row'),
      children: [
        Expanded(
          child: _DesktopKpiCard(
            key: const ValueKey('round_kpi_raised'),
            label: 'Raised',
            value: AppFormatters.currencyCompact(round.raisedAmount),
            icon: Icons.trending_up_rounded,
            badgeBackground: _kAccentSoft,
            badgeForeground: _kAccent,
            valueColor: _kAccent,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _DesktopKpiCard(
            key: const ValueKey('round_kpi_target'),
            label: 'Target',
            value: AppFormatters.currencyCompact(round.targetAmount),
            icon: Icons.flag_outlined,
            badgeBackground: const Color(0xFFF1F5F9),
            badgeForeground: const Color(0xFF475569),
            valueColor: _kHeading,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _DesktopKpiCard(
            key: const ValueKey('round_kpi_investors'),
            label: 'Investors',
            value: round.investorCount.toString(),
            icon: Icons.people_outline_rounded,
            badgeBackground: const Color(0xFFF1F5F9),
            badgeForeground: const Color(0xFF475569),
            valueColor: _kHeading,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _DesktopKpiCard(
            key: const ValueKey('round_kpi_progress'),
            label: 'Progress',
            value: AppFormatters.percentage(round.progressPercent),
            icon: Icons.pie_chart_outline_rounded,
            badgeBackground: const Color(0xFFECFDF5),
            badgeForeground: const Color(0xFF10B981),
            valueColor: const Color(0xFF10B981),
          ),
        ),
      ],
    );
  }
}

class _DesktopKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color badgeBackground;
  final Color badgeForeground;
  final Color valueColor;

  const _DesktopKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 108,
      padding: const EdgeInsets.all(20),
      decoration: _kKpiDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: badgeForeground),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: AppTheme.numeric.copyWith(
                  color: valueColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FundingProgressCard extends StatelessWidget {
  final FundingRoundModel round;

  const _FundingProgressCard({required this.round});

  @override
  Widget build(BuildContext context) {
    final progress = (round.progressPercent / 100).clamp(0.0, 1.0);
    final progressColor =
        round.progressPercent >= 100 ? const Color(0xFF10B981) : _kAccent;
    final raised = AppFormatters.currencyCompact(round.raisedAmount);
    final target = AppFormatters.currencyCompact(round.targetAmount);
    final remaining = AppFormatters.currencyCompact(round.remainingAmount);

    return Container(
      key: const ValueKey('round_progress_card'),
      padding: const EdgeInsets.all(24),
      decoration: _kCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Funding Progress',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _kHeading,
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: SizedBox(
              width: 164,
              height: 164,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppFormatters.percentage(round.progressPercent),
                        style: AppTheme.numeric.copyWith(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: _kHeading,
                          letterSpacing: -0.6,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'funded',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '$raised of $target target',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '$remaining remaining until target is reached',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _kMuted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundDetailsCard extends StatelessWidget {
  final FundingRoundModel round;
  final bool isAdmin;

  const _RoundDetailsCard({
    required this.round,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final showReleasedNotice = isAdmin && round.settlementStatus == 'released';

    return Container(
      key: const ValueKey('round_details_card'),
      padding: const EdgeInsets.all(24),
      decoration: _kCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Round Details',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _kHeading,
            ),
          ),
          const SizedBox(height: 10),
          _DetailRow(
            label: 'Minimum Investment',
            value: AppFormatters.currency(round.minInvestment),
          ),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _DetailRow(
            label: 'Remaining Allocation',
            value: AppFormatters.currencyCompact(round.remainingAmount),
          ),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _DetailRow(
            label: 'Deadline',
            value: AppFormatters.date(round.deadline),
          ),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _DetailRow(
            label: 'Status',
            trailing: _RoundStatusPill(round: round),
          ),
          if (showReleasedNotice) ...[
            const SizedBox(height: 16),
            const _ReleasedNotice(),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? trailing;

  const _DetailRow({
    required this.label,
    this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: _kMuted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          if (trailing != null)
            trailing!
          else
            Text(
              value ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kHeading,
              ),
            ),
        ],
      ),
    );
  }
}

class _ReleasedNotice extends StatelessWidget {
  const _ReleasedNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Funds have been released to startup',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF047857),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
