import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/search_icon_button.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../investments/domain/investment_notifier.dart';
import '../../funding_rounds/data/round_repository.dart';
import '../../funding_rounds/domain/round_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/routing/route_names.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/enums/round_status.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/fintech_cards.dart';
import '../../../core/utils/validators.dart';
import '../../../services/blockchain_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cached_network_image/cached_network_image.dart';

class FounderDashboard extends ConsumerWidget {
  const FounderDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user!;
    final startupsAsync = ref.watch(founderStartupsProvider(user.uid));
    final openRoundsAsync = ref.watch(openRoundsProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(founderStartupsProvider(user.uid));
          ref.invalidate(openRoundsProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        displacement: MediaQuery.of(context).padding.top + 20,
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Header ──────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                  boxShadow: AppTheme.softShadow,
                ),
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.of(context).padding.top + 20,
                  20,
                  24,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF7B2FBE), AppTheme.primary],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          user.displayName.isNotEmpty
                              ? user.displayName[0].toUpperCase()
                              : 'F',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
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
                          const Text(
                            'Founder Dashboard',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            user.displayName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SearchIconButton(),
                    GestureDetector(
                      onTap: () => context.push(RouteNames.profile),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceVariant,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          size: 18,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            // ── Stats ────────────────────────────────────────
            SliverToBoxAdapter(
              child: startupsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (startups) {
                  final list = startups.cast<StartupModel>();
                  final approved = list
                      .where((s) => s.status == StartupStatus.approved)
                      .length;
                  final pending = list
                      .where((s) => s.status == StartupStatus.submitted)
                      .length;
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        _StatCard(
                          value: list.length.toString(),
                          label: 'Total',
                          icon: Icons.business_outlined,
                          color: AppTheme.primary,
                          bg: AppTheme.primaryLight,
                        ),
                        const SizedBox(width: 10),
                        _StatCard(
                          value: approved.toString(),
                          label: 'Approved',
                          icon: Icons.check_circle_outline,
                          color: AppTheme.success,
                          bg: AppTheme.successLight,
                        ),
                        const SizedBox(width: 10),
                        _StatCard(
                          value: pending.toString(),
                          label: 'Pending',
                          icon: Icons.hourglass_empty,
                          color: AppTheme.warning,
                          bg: AppTheme.warningLight,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // ── Open funding rounds ───────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'OPEN FUNDING ROUNDS',
                      style: AppTheme.sectionLabel,
                    ),
                    GestureDetector(
                      onTap: () => context.push(RouteNames.startupList),
                      child: const Text(
                        'See all',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 310,
                child: openRoundsAsync.when(
                  loading: () => ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, __) => const ShimmerContainer(
                      width: 240,
                      height: 200,
                      borderRadius: 24,
                    ),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Failed to load rounds: $e',
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                  data: (rounds) {
                    final list = rounds
                        .where((r) => r.founderId == user.uid && r.isOpen)
                        .toList();
                    if (list.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: _EmptyCard(
                          'No open rounds right now',
                          Icons.hourglass_empty,
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                        width: 260,
                        child: FintechOpenFundingRoundCard(
                          round: list[i],
                          onTap: () => context.push(
                            '/startups/${list[i].startupId}/rounds/${list[i].id}',
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Startups header ──────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'MY STARTUPS',
                      style: AppTheme.sectionLabel,
                    ),
                    GestureDetector(
                      onTap: () => context.push(RouteNames.createStartup),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.add, color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Add New',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Startups list ────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: startupsAsync.when(
                loading: () => Column(
                  children: List.generate(3, (_) => const ShimmerCard()),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Text('Error: $e'),
                ),
                data: (startups) {
                  final list = startups.cast<StartupModel>();
                  if (list.isEmpty) {
                    return SliverToBoxAdapter(
                      child: _EmptyStartups(
                        onTap: () => context.push(RouteNames.createStartup),
                      ),
                    );
                  }
                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          children: [
                            _StartupCard(startup: list[i]),
                            if (list[i].status == StartupStatus.approved)
                              _ProfitDistributionSection(startup: list[i]),
                          ],
                        ),
                      ),
                      childCount: list.length,
                    ),
                  );
                },
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.softShadow,
            border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: AppTheme.numeric.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
}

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
  Widget build(BuildContext context) => PremiumCard(
        onTap: () => context.push('/startups/${startup.id}'),
        accentColor: _statusColor,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Hero(
              tag: 'startup_logo_${startup.id}',
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: startup.logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: CachedNetworkImage(
                          imageUrl: startup.logoUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              const ShimmerContainer(width: 44, height: 44),
                          errorWidget: (context, url, error) => const Icon(
                            Icons.rocket_launch_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.rocket_launch_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
              ),
            ),
            const SizedBox(width: 12),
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
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _statusColor.withValues(alpha: 0.3)),
              ),
              child: Text(
                startup.status.displayName.toUpperCase(),
                style: TextStyle(
                  color: _statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      );
}

class _ProfitDistributionSection extends ConsumerWidget {
  final StartupModel startup;

  const _ProfitDistributionSection({required this.startup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roundsAsync = ref.watch(startupRoundsProvider(startup.id));

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
      child: PremiumCard(
        padding: const EdgeInsets.all(16),
        child: roundsAsync.when(
          loading: () =>
              const ShimmerContainer(width: double.infinity, height: 140),
          error: (e, _) => Text('Failed to load rounds: $e'),
          data: (rounds) {
            final closedRounds =
                rounds.where((r) => r.status == RoundStatus.closed).toList();

            if (closedRounds.isEmpty) {
              return const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profit Distribution',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No closed funding rounds yet.',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Profit Distribution',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...closedRounds.map(
                  (round) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _ProfitRoundCard(round: round),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfitRoundCard extends ConsumerStatefulWidget {
  final FundingRoundModel round;

  const _ProfitRoundCard({required this.round});

  @override
  ConsumerState<_ProfitRoundCard> createState() => _ProfitRoundCardState();
}

class _ProfitRoundCardState extends ConsumerState<_ProfitRoundCard> {
  final _amountController = TextEditingController();
  final _secureStorage = const FlutterSecureStorage();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final investmentsAsync =
        ref.watch(roundInvestmentsProvider(widget.round.id));
    final amountEth = double.tryParse(_amountController.text.trim()) ?? 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.round.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          AppTextField(
            label: 'Enter profit amount to distribute (ETH)',
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: Validators.positiveNumber,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          investmentsAsync.when(
            loading: () =>
                const ShimmerContainer(width: double.infinity, height: 120),
            error: (e, _) => Text('Failed to load investors: $e'),
            data: (investments) {
              final grouped = <String, _InvestorShare>{};
              double total = 0;

              for (final inv in investments) {
                final current = grouped[inv.investorId];
                if (current == null) {
                  grouped[inv.investorId] = _InvestorShare(
                    investorId: inv.investorId,
                    investorName: inv.investorName,
                    amount: inv.amount,
                  );
                } else {
                  grouped[inv.investorId] = _InvestorShare(
                    investorId: current.investorId,
                    investorName: current.investorName,
                    amount: current.amount + inv.amount,
                  );
                }
                total += inv.amount;
              }

              if (grouped.isEmpty) {
                return const Text(
                  'No investors found for this round.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Preview distribution',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  ...grouped.values.map((investor) {
                    final share =
                        total > 0 ? amountEth * (investor.amount / total) : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              investor.investorName,
                              style: const TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${share.toStringAsFixed(4)} ETH',
                            style: AppTheme.numeric.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Deposit Profit',
            isLoading: _isSubmitting,
            onPressed:
                amountEth > 0 ? () => _confirmAndDeposit(amountEth) : null,
          ),
          const SizedBox(height: 8),
          const Text(
            'Once deposited, funds go directly to investors. This cannot be undone.',
            style: TextStyle(color: AppTheme.warning, fontSize: 11),
          ),
          const SizedBox(height: 12),
          if (widget.round.profitDeposits.isNotEmpty) ...[
            const Text(
              'Transaction history',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ...widget.round.profitDeposits.map(
              (deposit) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      deposit.txHash.isEmpty
                          ? 'Pending'
                          : '${deposit.txHash.substring(0, 10)}...${deposit.txHash.substring(deposit.txHash.length - 6)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    Text(
                      '${deposit.amountEth.toStringAsFixed(4)} ETH',
                      style: AppTheme.numeric.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndDeposit(double amountEth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm profit deposit'),
        content: const Text(
          'Once deposited, funds go directly to investors. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final privateKey = await _getPrivateKey(user.uid);
    if (privateKey == null || privateKey.isEmpty) return;

    setState(() => _isSubmitting = true);
    try {
      final receipt = await BlockchainService.depositProfit(
        widget.round.id,
        amountEth,
        privateKey,
      );

      final deposit = ProfitDeposit(
        txHash: receipt.txHash,
        amountEth: amountEth,
        founderId: user.uid,
        createdAt: DateTime.now(),
      );

      final newTotal = widget.round.totalProfitEth + amountEth;

      await ref.read(roundRepositoryProvider).addProfitDeposit(
            roundId: widget.round.id,
            deposit: deposit.toMap(),
            totalProfitEth: newTotal,
          );

      if (!mounted) return;
      _amountController.clear();
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profit deposited successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to deposit profit.')),
      );
    }
  }

  Future<String?> _getPrivateKey(String uid) async {
    final storageKey = 'wallet_pk_$uid';
    final existing = await _secureStorage.read(key: storageKey);
    if (existing != null && existing.trim().isNotEmpty) return existing;

    final controller = TextEditingController();
    bool saveKey = true;
    if (!mounted) return null;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Enter your wallet private key'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Private Key',
                  hintText: '0x...',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: saveKey,
                    onChanged: (v) => setState(() => saveKey = v ?? true),
                  ),
                  const Expanded(
                    child: Text(
                      'Save for future deposits',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty && saveKey) {
      await _secureStorage.write(key: storageKey, value: result);
    }

    return result;
  }
}

class _InvestorShare {
  final String investorId;
  final String investorName;
  final double amount;

  const _InvestorShare({
    required this.investorId,
    required this.investorName,
    required this.amount,
  });
}

class _EmptyCard extends StatelessWidget {
  final String message;
  final IconData icon;

  const _EmptyCard(this.message, this.icon);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppTheme.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppTheme.textMuted, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}

class _EmptyStartups extends StatelessWidget {
  final VoidCallback onTap;
  const _EmptyStartups({required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.softShadow,
          border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppTheme.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_business_outlined,
                color: AppTheme.primary,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No startups yet',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Create your first startup to start raising capital',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Create Startup',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
