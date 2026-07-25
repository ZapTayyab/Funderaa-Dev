import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/auth/domain/auth_notifier.dart';
import '../../../features/startups/domain/startup_notifier.dart';
import '../../../features/funding_rounds/domain/round_notifier.dart';
import '../../../features/investments/domain/investment_notifier.dart';
import '../../../features/profile/domain/profile_notifier.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/fintech_cards.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/widgets/notification_bell.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../core/utils/validators.dart';

class InvestorDashboardRedesign extends ConsumerWidget {
  const InvestorDashboardRedesign({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user!;
    final openRoundsAsync = ref.watch(openRoundsProvider);
    ref.watch(latestInvestmentsProvider);
    final approvedStartupsAsync = ref.watch(approvedStartupsProvider);

    Future<void> handleConnectWallet() async {
      if (ref.read(profileNotifierProvider).isUpdating) return;
      final controller = TextEditingController(text: user.walletAddress ?? '');
      final formKey = GlobalKey<FormState>();
      final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Connect wallet'),
            content: Form(
              key: formKey,
              child: AppTextField(
                label: 'Wallet Address',
                hint: '0x...',
                controller: controller,
                validator: Validators.ethAddress,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(null),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState?.validate() != true) return;
                  Navigator.of(dialogContext).pop(controller.text.trim());
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );

      controller.dispose();
      if (!context.mounted) return;
      if (result == null || result.isEmpty) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
            child: ShimmerContainer(width: 80, height: 80, borderRadius: 16)),
      );

      try {
        await ref.read(profileNotifierProvider.notifier).updateProfile(
              displayName: user.displayName,
              walletAddress: result,
              updateWallet: true,
            );
        if (!context.mounted) return;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wallet connected successfully.')),
        );
      } catch (_) {
        if (!context.mounted) return;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to connect wallet. Try again.')),
        );
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(openRoundsProvider);
          ref.invalidate(latestInvestmentsProvider);
          ref.invalidate(approvedStartupsProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: _Header(
                userName: user.displayName,
                walletAddress: user.walletAddress,
                onProfileTap: () => context.push(RouteNames.profile),
                onConnectWallet: handleConnectWallet,
                onNotificationsTap: () =>
                    context.push(RouteNames.notifications),
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: 12),
            ),

            // Quick actions (template tiles)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _QuickActions(
                  onRaiseCapital: () => context.push(RouteNames.startupList),
                  onViewAnalytics: () => context.push(RouteNames.myInvestments),
                  onManageUpdates: () => context.push(RouteNames.profile),
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 14),
            ),

            // Current Funding Progress (derived from highest-progress open round)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: openRoundsAsync.when(
                  loading: () => const _ProgressCardSkeleton(),
                  error: (e, st) => ErrorView(
                    message: e.toString(),
                    isInline: true,
                    onRetry: () => ref.invalidate(openRoundsProvider),
                  ),
                  data: (rounds) {
                    final list = rounds.where((r) => r.isOpen).toList();
                    final selected = list.isEmpty
                        ? null
                        : list.reduce(
                            (a, b) =>
                                a.progressPercent >= b.progressPercent ? a : b,
                          );
                    return _FundingProgressCard(round: selected);
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 16),
            ),

            // Open Funding Rounds (all open rounds)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: openRoundsAsync.when(
                  loading: () => const _OpenRoundsSkeleton(),
                  error: (e, st) => ErrorView(
                    message: e.toString(),
                    isInline: true,
                    onRetry: () => ref.invalidate(openRoundsProvider),
                  ),
                  data: (rounds) => _OpenRoundsList(
                    rounds: rounds.where((r) => r.isOpen).toList(),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 16),
            ),

            // Admin approved startups section
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Startups List',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => context.push(RouteNames.startupList),
                          child: const Text(
                            'See all',
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    approvedStartupsAsync.when(
                      loading: () => const _StartupListSkeleton(itemCount: 4),
                      error: (e, st) => ErrorView(
                        message: e.toString(),
                        isInline: true,
                        onRetry: () => ref.invalidate(approvedStartupsProvider),
                      ),
                      data: (startups) {
                        // Avoid duplicate Hero tags when the same startup
                        // appears multiple times in the provider stream.
                        final seen = <String>{};
                        final list = <StartupModel>[];
                        for (final s in startups) {
                          if (seen.add(s.id)) {
                            list.add(s);
                          }
                        }
                        if (list.isEmpty) {
                          return const _EmptyStartupsCard();
                        }
                        return Column(
                          children: list
                              .take(6)
                              .map((s) => _ApprovedStartupCard(startup: s))
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 26),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  final String? walletAddress;
  final VoidCallback onProfileTap;
  final VoidCallback onConnectWallet;
  final VoidCallback onNotificationsTap;

  const _Header({
    required this.userName,
    required this.walletAddress,
    required this.onProfileTap,
    required this.onConnectWallet,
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

  String _shortAddress(String address) {
    final a = address.trim();
    if (a.length <= 10) return a;
    return '${a.substring(0, 6)}...${a.substring(a.length - 4)}';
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
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Good ${_greeting()}, ${_firstName(userName)}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
                const SizedBox(height: 2),
                const Text(
                  'Fundraising Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
              ],
            ),
          ),
          if ((walletAddress ?? '').isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.success.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_rounded,
                      size: 12, color: AppTheme.success),
                  const SizedBox(width: 4),
                  const Text(
                    'ETH',
                    style: TextStyle(
                      color: AppTheme.success,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _shortAddress(walletAddress!),
                    style: const TextStyle(
                      color: AppTheme.success,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: onConnectWallet,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.warning.withOpacity(0.5)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.link_rounded, size: 12, color: AppTheme.warning),
                    SizedBox(width: 4),
                    Text(
                      'Connect Wallet',
                      style: TextStyle(
                        color: AppTheme.warning,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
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
              child: const Icon(Icons.person_outline_rounded,
                  size: 18, color: Colors.white),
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
            icon: Icons.trending_up_rounded,
            iconBg: AppTheme.primaryLight,
            iconColor: AppTheme.primary,
            onTap: onRaiseCapital,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            title: 'View Analytics',
            icon: Icons.bar_chart_rounded,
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

class _FundingProgressCard extends StatelessWidget {
  final FundingRoundModel? round;

  const _FundingProgressCard({required this.round});

  @override
  Widget build(BuildContext context) {
    if (round == null) {
      return const SizedBox.shrink();
    }
    return FintechFundingProgressCard(
      progressPercent: round!.progressPercent,
      raisedAmount: round!.raisedAmount,
      targetAmount: round!.targetAmount,
      milestoneText: round!.title,
    );
  }
}

class _ProgressCardSkeleton extends StatelessWidget {
  const _ProgressCardSkeleton();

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

class _OpenRoundsList extends StatefulWidget {
  final List<FundingRoundModel> rounds;

  const _OpenRoundsList({required this.rounds});

  @override
  State<_OpenRoundsList> createState() => _OpenRoundsListState();
}

class _OpenRoundsListState extends State<_OpenRoundsList> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.84);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rounds = widget.rounds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Open Funding Rounds',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const Spacer(),
            if (rounds.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${rounds.length} Active',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (rounds.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.border.withOpacity(0.7)),
            ),
            child: Column(
              children: [
                Icon(Icons.rocket_launch_outlined,
                    size: 32, color: AppTheme.textMuted.withOpacity(0.5)),
                const SizedBox(height: 12),
                const Text(
                  'No open rounds at the moment.\nCheck back later for new opportunities.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 310,
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: rounds.length,
              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final page = _controller.hasClients &&
                            _controller.position.haveDimensions
                        ? (_controller.page ??
                            _controller.initialPage.toDouble())
                        : _controller.initialPage.toDouble();
                    final distance = (page - index).abs();
                    final scale = (1 - (distance * 0.08)).clamp(0.92, 1.0);
                    final opacity = (1 - (distance * 0.25)).clamp(0.7, 1.0);

                    return Opacity(
                      opacity: opacity,
                      child: Transform.scale(
                        scale: scale,
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: _OpenRoundCard(round: rounds[index]),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

class _OpenRoundCard extends StatelessWidget {
  final FundingRoundModel round;

  const _OpenRoundCard({required this.round});

  @override
  Widget build(BuildContext context) {
    return FintechOpenFundingRoundCard(
      round: round,
      onTap: () => context.push('/startups/${round.startupId}'),
    );
  }
}

class _OpenRoundsSkeleton extends StatelessWidget {
  const _OpenRoundsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ShimmerContainer(width: 200, height: 16, borderRadius: 8),
        const SizedBox(height: 14),
        SizedBox(
          height: 310,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 2,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return Container(
                width: 260,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.border.withOpacity(0.7)),
                ),
                padding: const EdgeInsets.all(16),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ShimmerContainer(
                            width: 48, height: 48, borderRadius: 12),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerContainer(
                                  width: 140, height: 14, borderRadius: 8),
                              SizedBox(height: 8),
                              ShimmerContainer(
                                  width: 100, height: 12, borderRadius: 8),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerContainer(
                            width: 80, height: 12, borderRadius: 8),
                        ShimmerContainer(
                            width: 120, height: 12, borderRadius: 8),
                      ],
                    ),
                    SizedBox(height: 12),
                    ShimmerContainer(
                        width: double.infinity, height: 8, borderRadius: 999),
                    SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerContainer(
                            width: 100, height: 12, borderRadius: 8),
                        ShimmerContainer(
                            width: 100, height: 12, borderRadius: 8),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EmptyStartupsCard extends StatelessWidget {
  const _EmptyStartupsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: const Text(
        'No approved startups yet.',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.textMuted,
        ),
      ),
    );
  }
}

class _StartupListSkeleton extends StatelessWidget {
  final int itemCount;
  const _StartupListSkeleton({required this.itemCount});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        itemCount,
        (i) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: ShimmerContainer(
              width: double.infinity, height: 132, borderRadius: 18),
        ),
      ),
    );
  }
}

class _ApprovedStartupCard extends StatelessWidget {
  final StartupModel startup;
  const _ApprovedStartupCard({required this.startup});

  Future<void> _openWebsite(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);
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

    final ok = await canLaunchUrl(uri);
    if (!ok) {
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
    final website = startup.website;

    return FintechApprovedStartupCard(
      startup: startup,
      onViewDetails: () => context.push('/startups/${startup.id}'),
      onVisitWebsite: website == null
          ? null
          : () {
              _openWebsite(context, website);
            },
    );
  }
}
