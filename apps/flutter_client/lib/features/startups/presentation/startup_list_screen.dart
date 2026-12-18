import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/startup_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_view.dart';

import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/fdr_badge.dart';
import '../../../shared/widgets/venture_card.dart';
import 'package:cached_network_image/cached_network_image.dart';

class StartupListScreen extends ConsumerStatefulWidget {
  const StartupListScreen({super.key});

  @override
  ConsumerState<StartupListScreen> createState() => _StartupListScreenState();
}

class _StartupListScreenState extends ConsumerState<StartupListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final String _selectedIndustry = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startupsAsync = ref.watch(approvedStartupsProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(approvedStartupsProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        displacement: MediaQuery.of(context).padding.top + 20,
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── App bar ──────────────────────────────────────
            SliverAppBar(
              expandedHeight: 130,
              pinned: true,
              backgroundColor: AppTheme.background,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF0A0F1E),
                        Color(0xFF111827),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: const SafeArea(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          Spacing.s4, Spacing.s4, Spacing.s4, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Startups',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Discover investment opportunities',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Search + filter bar ─────────────────────────
            SliverToBoxAdapter(
              child: Container(
                color: AppTheme.background,
                padding: const EdgeInsets.fromLTRB(
                    Spacing.s4, Spacing.s3, Spacing.s4, 0),
                child: Column(
                  children: [
                    // Search field
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(VLRadius.sm),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) =>
                            setState(() => _searchQuery = v.toLowerCase()),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Search startups...',
                          hintStyle: TextStyle(
                            color: SemanticColors.textMuted,
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: AppTheme.textMuted,
                            size: 20,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: Spacing.s4,
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Content ─────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.all(Spacing.s4),
              sliver: startupsAsync.when(
                loading: () => SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, __) => const Padding(
                      padding: EdgeInsets.only(bottom: Spacing.s3),
                      child: ShimmerCard(),
                    ),
                    childCount: 5,
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: ErrorView(
                    message: e.toString(),
                    onRetry: () => ref.refresh(approvedStartupsProvider),
                  ),
                ),
                data: (startups) {
                  final list = startups.cast<StartupModel>();

                  // Apply search filter
                  final filtered = _searchQuery.isEmpty
                      ? list
                      : list
                          .where((s) =>
                              s.name.toLowerCase().contains(_searchQuery) ||
                              s.industry.toLowerCase().contains(_searchQuery) ||
                              s.description
                                  .toLowerCase()
                                  .contains(_searchQuery))
                          .toList();

                  if (filtered.isEmpty) {
                    return SliverToBoxAdapter(
                      child: EmptyStateView(
                        title: _searchQuery.isEmpty
                            ? 'No startups yet'
                            : 'No results for "$_searchQuery"',
                        subtitle: _searchQuery.isEmpty
                            ? 'Be the first to list your startup.'
                            : 'Try a different search term.',
                        icon: _searchQuery.isEmpty
                            ? Icons.rocket_launch_outlined
                            : Icons.search_off_rounded,
                        hint: _searchQuery.isEmpty
                            ? 'Register as a Founder to add your startup'
                            : null,
                      ),
                    );
                  }

                  // Results count
                  final desktop = MediaQuery.sizeOf(context).width >= 1100;
                  if (desktop) {
                    return SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1280),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${filtered.length} verified startup${filtered.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Admin-approved companies ready for investor discovery.',
                                style: TextStyle(
                                    color: AppTheme.textMuted, fontSize: 14),
                              ),
                              const SizedBox(height: 22),
                              Wrap(
                                spacing: 18,
                                runSpacing: 18,
                                children: filtered
                                    .map((startup) => SizedBox(
                                          width: 406,
                                          child: _StartupCard(startup: startup),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: Spacing.s3),
                            child: Row(
                              children: [
                                Text(
                                  '${filtered.length} startup${filtered.length == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: SemanticColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                const Spacer(),
                                if (_searchQuery.isNotEmpty)
                                  GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                    child: const Text(
                                      'Clear',
                                      style: TextStyle(
                                        color: AppTheme.primary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }
                        final startup = filtered[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: Spacing.s3),
                          child: _StartupCard(startup: startup),
                        );
                      },
                      childCount: filtered.length + 1,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Startup Card ─────────────────────────────────────────────
class _StartupCard extends StatelessWidget {
  final StartupModel startup;
  const _StartupCard({required this.startup});

  // Deterministic color from startup name
  Color get _accentColor {
    final colors = [
      AppTheme.primary,
      AppTheme.secondary,
      const Color(0xFF7B2FBE),
      const Color(0xFFFFD700),
      const Color(0xFF00C896),
    ];
    return colors[startup.name.length % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      accentColor: _accentColor,
      onTap: () => context.push('/startups/${startup.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo
              Hero(
                tag: 'startup_logo_${startup.id}',
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _accentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(VLRadius.sm),
                    border: Border.all(
                      color: _accentColor.withOpacity(0.3),
                    ),
                  ),
                  child: startup.logoUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(VLRadius.sm),
                          child: CachedNetworkImage(
                            imageUrl: startup.logoUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) =>
                                const ShimmerContainer(width: 52, height: 52),
                            errorWidget: (context, url, error) => Icon(
                              Icons.broken_image_outlined,
                              color: _accentColor,
                              size: 20,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.rocket_launch_rounded,
                          color: _accentColor,
                          size: 24,
                        ),
                ),
              ),
              const SizedBox(width: Spacing.s3),
              // Name text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FDRBadge(startupNumber: startup.startupNumber),
                        if (startup.isSpecialCategory)
                          const SpecialCategoryBadge(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Hero(
                      tag: 'startup_name_${startup.id}',
                      child: Material(
                        color: Colors.transparent,
                        child: Text(
                          startup.name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Right-aligned status/industry chip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: _accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(VLRadius.pill),
                  border: Border.all(color: _accentColor.withOpacity(0.3)),
                ),
                child: Text(
                  startup.industry,
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.s3),
          // Description
          Text(
            startup.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: Spacing.s3),
          // Footer row
          Text(
            '${startup.teamSize} people · ${startup.location ?? 'Remote'} · ${AppFormatters.relativeTime(startup.createdAt)}',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
