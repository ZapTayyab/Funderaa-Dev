import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/utils/formatters.dart';
import '../models/funding_round_model.dart';
import '../models/startup_model.dart';
import '../enums/startup_status.dart';

class FintechOpenFundingRoundCard extends StatelessWidget {
  final FundingRoundModel round;
  final VoidCallback? onTap;

  const FintechOpenFundingRoundCard({
    super.key,
    required this.round,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final daysLeft =
        round.deadline.difference(DateTime.now()).inDays.clamp(0, 999);
    final progressPct = round.progressPercent.clamp(0, 100);
    final minInvestment = round.minInvestment;

    const cardRadius = 24.0;

    // Smooth purple to cyan gradient for progress bar
    const barGradient = LinearGradient(
      colors: [
        Color(0xFF6366F1), // Indigo
        Color(0xFF06B6D4), // Cyan
      ],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );

    // Sleek blue to purple gradient for the card background
    const cardGradient = LinearGradient(
      colors: [
        Color(0xFFE0F2FE), // Light sky blue
        Color(0xFFF3E8FF), // Light lavender/purple
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final pctText = progressPct.toStringAsFixed(0);

    return Container(
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(cardRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Logo/Icon and Time Left Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.5),
                            blurRadius: 15,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: round.startupLogoUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(23),
                                child: CachedNetworkImage(
                                  imageUrl: round.startupLogoUrl!,
                                  fit: BoxFit.cover,
                                  width: 46,
                                  height: 46,
                                  errorWidget: (_, __, ___) =>
                                      _buildDefaultLogo(),
                                ),
                              )
                            : _buildDefaultLogo(),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF92400E), // Brownish rust
                            Color(0xFFB45309), // Amber
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFB45309).withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        '$daysLeft days left',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Startup Info
                Text(
                  round.startupName,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  round.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: const Color(0xFF475569),
                  ),
                ),

                const SizedBox(height: 14),

                // Amount Raised / Target
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      AppFormatters.currencyCompact(round.raisedAmount),
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 28,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '/ ${AppFormatters.currencyCompact(round.targetAmount)}',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: const Color(0xFF475569).withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Progress Bar with Percentage Bubble
                Row(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final fraction = (progressPct / 100).clamp(0.0, 1.0);
                          return Container(
                            height: 12,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: fraction,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: barGradient,
                                    borderRadius: BorderRadius.circular(99),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF6366F1)
                                            .withValues(alpha: 0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🔥', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 4),
                          Text(
                            '$pctText%',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Bento Footer Pills
                Row(
                  children: [
                    Expanded(
                      child: _FooterPill(
                        label:
                            'Min. ${AppFormatters.currencyCompact(minInvestment)}',
                        icon: Icons.monetization_on_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FooterPill(
                        label: '${round.investorCount} Investors',
                        icon: Icons.group_rounded,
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

  Widget _buildDefaultLogo() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      ).createShader(bounds),
      child: const Icon(
        Icons.rocket_launch_rounded,
        color: Colors.white,
        size: 28,
      ),
    );
  }
}

class _FooterPill extends StatelessWidget {
  final String label;
  final IconData icon;

  const _FooterPill({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF64748B)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 11,
                color: const Color(0xFF1E293B),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class FintechApprovedStartupCard extends StatelessWidget {
  final StartupModel startup;
  final VoidCallback? onViewDetails;
  final VoidCallback? onVisitWebsite;

  const FintechApprovedStartupCard({
    super.key,
    required this.startup,
    this.onViewDetails,
    this.onVisitWebsite,
  });

  @override
  Widget build(BuildContext context) {
    const cardRadius = 24.0;

    // Sleek blue to purple gradient matching the funding rounds card
    const cardGradient = LinearGradient(
      colors: [
        Color(0xFFE0F2FE), // Blue
        Color(0xFFF3E8FF), // Purple
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final isApproved = startup.status == StartupStatus.approved;

    final location =
        (startup.location == null || startup.location!.trim().isEmpty)
            ? 'Karachi'
            : startup.location!.trim();

    final industry =
        (startup.industry.trim().isEmpty) ? 'Tech' : startup.industry.trim();

    return Container(
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(cardRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Row: Logo and Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.5),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: startup.logoUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: CachedNetworkImage(
                                imageUrl: startup.logoUrl!,
                                fit: BoxFit.cover,
                                width: 56,
                                height: 56,
                                errorWidget: (_, __, ___) =>
                                    _buildDefaultLogo(),
                              ),
                            )
                          : _buildDefaultLogo(),
                    ),
                  ),
                  _ApprovedBadge(isApproved: isApproved),
                ],
              ),

              const SizedBox(height: 24),

              // Title and Industry
              Text(
                startup.name,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                  color: const Color(0xFF0F172A),
                  letterSpacing: -0.8,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  industry.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    color: const Color(0xFF4F46E5),
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Description
              Text(
                startup.description,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  color: const Color(0xFF475569),
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 24),

              // Bento Tags Row
              Row(
                children: [
                  _StartupTag(
                    icon: Icons.location_on_rounded,
                    label: location,
                    color: const Color(0xFF3B82F6),
                  ),
                  const SizedBox(width: 8),
                  _StartupTag(
                    icon: Icons.group_rounded,
                    label:
                        '${startup.teamSize} Member${startup.teamSize == 1 ? '' : 's'}',
                    color: const Color(0xFF8B5CF6),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: onViewDetails,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        'View Details',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: IconButton(
                      onPressed: onVisitWebsite,
                      icon: const Icon(Icons.language_rounded, size: 20),
                      color: const Color(0xFF475569),
                      tooltip: 'Visit Website',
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

  Widget _buildDefaultLogo() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFF10B981), Color(0xFF3B82F6)],
      ).createShader(bounds),
      child: const Icon(
        Icons.rocket_launch_rounded,
        color: Colors.white,
        size: 28,
      ),
    );
  }
}

class _StartupTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StartupTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}

class FintechFundingProgressCard extends StatelessWidget {
  final double progressPercent;
  final double raisedAmount;
  final double targetAmount;
  final String? milestoneText;

  const FintechFundingProgressCard({
    super.key,
    required this.progressPercent,
    required this.raisedAmount,
    required this.targetAmount,
    this.milestoneText,
  });

  @override
  Widget build(BuildContext context) {
    const cardRadius = 24.0;
    final pct = (progressPercent).clamp(0.0, 100.0);

    // Premium soft gradient background
    final cardGradient = LinearGradient(
      colors: [
        const Color(0xFFFFFFFF),
        const Color(0xFFE0F2FE).withValues(alpha: 0.4),
        const Color(0xFFF3E8FF).withValues(alpha: 0.4),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(cardRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
        border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Funding Progress',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 170,
                  height: 170,
                  child: CustomPaint(
                    painter: _CircularGradientProgressPainter(
                      progress: pct / 100,
                      strokeWidth: 14,
                      gradientColors: [
                        const Color(0xFF0EA5E9), // Cyan
                        const Color(0xFF2DD4BF), // Teal
                      ],
                      backgroundColor: const Color(0xFFF1F5F9),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${pct.toStringAsFixed(0)}%',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.currencyCompact(raisedAmount),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Raised',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                Text(
                  'Target ${AppFormatters.currencyCompact(targetAmount)}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0EA5E9),
                  ),
                ),
                if (milestoneText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Last Campaign Milestone: $milestoneText',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF475569),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircularGradientProgressPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final List<Color> gradientColors;
  final Color backgroundColor;

  _CircularGradientProgressPainter({
    required this.progress,
    required this.strokeWidth,
    required this.gradientColors,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - (strokeWidth / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Draw background track
    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Draw gradient progress
    final paint = Paint()
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: gradientColors,
        startAngle: -1.5708, // Start from top
        endAngle: 4.7124,
        transform: const GradientRotation(-1.5708),
      ).createShader(rect);

    canvas.drawArc(rect, -1.5708, progress * 6.28319, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _ApprovedBadge extends StatelessWidget {
  final bool isApproved;

  const _ApprovedBadge({required this.isApproved});

  @override
  Widget build(BuildContext context) {
    // Request: "APPROVED" light-green pill.
    if (!isApproved) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'PENDING',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF64748B),
            fontSize: 12,
            letterSpacing: 0.2,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFCFF6DB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'APPROVED',
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w900,
          color: const Color(0xFF15803D),
          fontSize: 12,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
