import 'package:cached_network_image/cached_network_image.dart';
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
import '../../../core/utils/formatters.dart';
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

    if (MediaQuery.sizeOf(context).width >= 1100) {
      return _InvestorWebDashboard(
        userName: user.displayName,
        walletAddress: user.walletAddress,
        onProfileTap: () => context.push(RouteNames.profile),
        onNotificationsTap: () => context.push(RouteNames.notifications),
        onConnectWallet: handleConnectWallet,
        quickActions: _QuickActions(
          onRaiseCapital: () => context.push(RouteNames.startupList),
          onViewAnalytics: () => context.push(RouteNames.myInvestments),
          onManageUpdates: () => context.push(RouteNames.profile),
        ),
        progress: openRoundsAsync.when(
          loading: () => const _ProgressCardSkeleton(),
          error: (e, st) => ErrorView(message: e.toString(), isInline: true),
          data: (rounds) {
            final list = rounds.where((r) => r.isOpen).toList();
            final selected = list.isEmpty
                ? null
                : list.reduce(
                    (a, b) => a.progressPercent >= b.progressPercent ? a : b);
            return _FundingProgressCard(round: selected);
          },
        ),
        openRounds: openRoundsAsync,
        startups: approvedStartupsAsync.when(
          loading: () => const _StartupListSkeleton(itemCount: 4),
          error: (e, st) => ErrorView(message: e.toString(), isInline: true),
          data: (startups) => _WebApprovedStartups(startups: startups),
        ),
        onRefresh: () async {
          ref.invalidate(openRoundsProvider);
          ref.invalidate(latestInvestmentsProvider);
          ref.invalidate(approvedStartupsProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
      );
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
                child: _OpenRoundsSection(
                  roundsAsync: openRoundsAsync,
                  onRetry: () => ref.invalidate(openRoundsProvider),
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

class _InvestorWebDashboard extends StatelessWidget {
  final String userName;
  final String? walletAddress;
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onConnectWallet;
  final Widget quickActions;
  final Widget progress;
  final AsyncValue<List<FundingRoundModel>> openRounds;
  final Widget startups;
  final Future<void> Function() onRefresh;

  const _InvestorWebDashboard({
    required this.userName,
    required this.walletAddress,
    required this.onProfileTap,
    required this.onNotificationsTap,
    required this.onConnectWallet,
    required this.quickActions,
    required this.progress,
    required this.openRounds,
    required this.startups,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(42, 34, 42, 12),
                    child: Row(
                      children: [
                        const Icon(Icons.insights_rounded,
                            color: AppTheme.primary, size: 28),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('INVESTOR WORKSPACE',
                                style: TextStyle(
                                    color: AppTheme.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2)),
                            SizedBox(height: 3),
                            Text('Portfolio overview',
                                style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: onNotificationsTap,
                          icon: const NotificationBell(),
                          tooltip: 'Notifications',
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: onProfileTap,
                          borderRadius: BorderRadius.circular(24),
                          child: CircleAvatar(
                            radius: 19,
                            backgroundColor: const Color(0xFFE0ECFF),
                            child: Text(
                              userName.isEmpty
                                  ? 'I'
                                  : userName[0].toUpperCase(),
                              style: const TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(42, 24, 42, 48),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: progress),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 2,
                              child: _WalletWebCard(
                                walletAddress: walletAddress,
                                onConnect: onConnectWallet,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        quickActions,
                        const SizedBox(height: 30),
                        _OpenRoundsSection(
                          roundsAsync: openRounds,
                          onRetry: onRefresh,
                        ),
                        const SizedBox(height: 30),
                        const _InvestorWebHeading(
                            title: 'Verified startups',
                            subtitle:
                                'Discover the founders and companies shaping what comes next.'),
                        const SizedBox(height: 14),
                        _WebSurface(child: startups),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletWebCard extends StatelessWidget {
  final String? walletAddress;
  final VoidCallback onConnect;

  const _WalletWebCard({required this.walletAddress, required this.onConnect});

  @override
  Widget build(BuildContext context) {
    final connected = walletAddress != null && walletAddress!.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1120),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x2207090C), blurRadius: 22, offset: Offset(0, 9)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet_outlined,
              color: Color(0xFF60A5FA), size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Wallet connection',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  connected
                      ? '${walletAddress!.substring(0, 6)}...${walletAddress!.substring(walletAddress!.length - 4)}'
                      : 'Connect your Ethereum wallet',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onConnect,
            child: Text(connected ? 'Manage' : 'Connect'),
          ),
        ],
      ),
    );
  }
}

class _InvestorWebHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _InvestorWebHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
        ],
      );
}

class _WebSurface extends StatelessWidget {
  final Widget child;

  const _WebSurface({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: child,
      );
}

class _WebApprovedStartups extends StatelessWidget {
  final List<StartupModel> startups;

  const _WebApprovedStartups({required this.startups});

  @override
  Widget build(BuildContext context) {
    final unique = <String, StartupModel>{
      for (final startup in startups) startup.id: startup,
    }.values.take(6).toList();
    if (unique.isEmpty) return const _EmptyStartupsCard();
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: unique
          .map((startup) => SizedBox(
                width: 300,
                child: _ApprovedStartupCard(startup: startup),
              ))
          .toList(),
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

class _OpenRoundsSection extends StatelessWidget {
  final AsyncValue<List<FundingRoundModel>> roundsAsync;
  final VoidCallback onRetry;

  const _OpenRoundsSection({
    required this.roundsAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return roundsAsync.when(
      loading: () => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _OpenRoundsHeader(count: null),
          SizedBox(height: 14),
          _OpenRoundsSkeleton(),
        ],
      ),
      error: (e, st) => ErrorView(
        message: e.toString(),
        isInline: true,
        onRetry: onRetry,
      ),
      data: (allRounds) {
        final rounds = allRounds.where((r) => r.isOpen).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _OpenRoundsHeader(count: rounds.length),
            const SizedBox(height: 14),
            _OpenRoundsList(rounds: rounds),
          ],
        );
      },
    );
  }
}

class _OpenRoundsHeader extends StatelessWidget {
  final int? count;

  const _OpenRoundsHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Open funding rounds',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Explore verified opportunities currently accepting investment.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count Active',
              style: const TextStyle(
                color: Color(0xFF059669),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _OpenRoundsList extends StatelessWidget {
  final List<FundingRoundModel> rounds;

  const _OpenRoundsList({required this.rounds});

  @override
  Widget build(BuildContext context) {
    if (rounds.isEmpty) {
      return Container(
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
      );
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = screenWidth >= 1100
        ? 340.0
        : screenWidth <= 600
            ? 290.0
            : 330.0;

    return SizedBox(
      height: 264,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: rounds.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          return SizedBox(
            width: cardWidth,
            child: _OpenRoundCard(round: rounds[index]),
          );
        },
      ),
    );
  }
}

class _OpenRoundCard extends StatefulWidget {
  final FundingRoundModel round;

  const _OpenRoundCard({required this.round});

  @override
  State<_OpenRoundCard> createState() => _OpenRoundCardState();
}

class _OpenRoundCardState extends State<_OpenRoundCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final round = widget.round;
    final progressPct = round.progressPercent.clamp(0, 100);
    final pctText = progressPct.toStringAsFixed(0);
    final initials = round.startupName.trim().isNotEmpty
        ? round.startupName.trim()[0].toUpperCase()
        : 'S';

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.push('/startups/${round.startupId}'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  _hovering ? const Color(0xFF3B82F6) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: avatar + names + Open pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: (round.startupLogoUrl ?? '').isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: round.startupLogoUrl!,
                            fit: BoxFit.cover,
                            width: 40,
                            height: 40,
                            errorWidget: (_, __, ___) => Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: Color(0xFF2563EB),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: Color(0xFF2563EB),
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          round.startupName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          round.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Open',
                      style: TextStyle(
                        color: Color(0xFF059669),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Metrics row
              Row(
                children: [
                  Expanded(
                    child: _RoundMetric(
                      label: 'Raised',
                      value: AppFormatters.currency(round.raisedAmount),
                    ),
                  ),
                  Expanded(
                    child: _RoundMetric(
                      label: 'Target',
                      value: AppFormatters.currency(round.targetAmount),
                    ),
                  ),
                  Expanded(
                    child: _RoundMetric(
                      label: 'Min',
                      value: AppFormatters.currency(round.minInvestment),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Progress bar
              Container(
                height: 6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (progressPct / 100).clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '$pctText% funded',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Ends ${AppFormatters.date(round.deadline)}',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Action footer
              SizedBox(
                width: double.infinity,
                height: 38,
                child: ElevatedButton(
                  onPressed: () => context.push('/startups/${round.startupId}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('View & Invest'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundMetric extends StatelessWidget {
  final String label;
  final String value;

  const _RoundMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _OpenRoundsSkeleton extends StatelessWidget {
  const _OpenRoundsSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 264,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 2,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          return Container(
            width: 330,
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.all(20),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ShimmerContainer(width: 40, height: 40, borderRadius: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerContainer(
                              width: 120, height: 14, borderRadius: 8),
                          SizedBox(height: 8),
                          ShimmerContainer(
                              width: 80, height: 12, borderRadius: 8),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerContainer(width: 70, height: 12, borderRadius: 8),
                    ShimmerContainer(width: 70, height: 12, borderRadius: 8),
                    ShimmerContainer(width: 70, height: 12, borderRadius: 8),
                  ],
                ),
                SizedBox(height: 18),
                ShimmerContainer(
                    width: double.infinity, height: 6, borderRadius: 999),
                SizedBox(height: 18),
                ShimmerContainer(
                    width: double.infinity, height: 38, borderRadius: 10),
              ],
            ),
          );
        },
      ),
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
