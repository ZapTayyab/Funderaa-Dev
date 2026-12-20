import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../domain/admin_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../shared/models/investment_model.dart';
import '../../../shared/enums/round_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/fdr_badge.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminStartupDetailScreen extends ConsumerStatefulWidget {
  final String startupId;
  const AdminStartupDetailScreen({super.key, required this.startupId});

  @override
  ConsumerState<AdminStartupDetailScreen> createState() =>
      _AdminStartupDetailScreenState();
}

class _AdminStartupDetailScreenState
    extends ConsumerState<AdminStartupDetailScreen> {
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _moderate(String action, StartupModel startup) async {
    final note = _noteController.text.trim();
    final String title = switch (action) {
      'approve' => 'Approve',
      'conditionally_approve' => 'Conditionally Approve',
      _ => 'Reject',
    };

    final confirmed = await context.showConfirmDialog(
      title: '$title "${startup.name}"',
      content: 'Are you sure you want to $title this startup?',
      confirmText: title,
      isDanger: action == 'reject',
    );

    if (confirmed != true || !mounted) return;

    try {
      if (action == 'approve') {
        await ref
            .read(adminNotifierProvider.notifier)
            .approveStartup(startup.id, note: note.isEmpty ? null : note);
      } else if (action == 'conditionally_approve') {
        await ref
            .read(adminNotifierProvider.notifier)
            .conditionallyApproveStartup(startup.id,
                note: note.isEmpty ? null : note);
      } else {
        await ref
            .read(adminNotifierProvider.notifier)
            .rejectStartup(startup.id, note: note.isEmpty ? null : note);
      }

      if (mounted) {
        context.showSnackBar('Startup processed successfully');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar(
            ref.read(adminNotifierProvider).error ?? 'Action failed',
            isError: true);
      }
    }
  }

  Future<void> _deleteStartup(StartupModel startup) async {
    final confirmed = await context.showConfirmDialog(
      title: 'Delete "${startup.name}"',
      content:
          'Are you sure you want to PERMANENTLY delete this startup and all its data? This action cannot be undone.',
      confirmText: 'Delete Permanently',
      isDanger: true,
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(adminNotifierProvider.notifier).deleteStartup(startup.id);
      if (mounted) {
        context.showSnackBar('Startup deleted successfully');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Failed to delete startup: $e', isError: true);
      }
    }
  }

  Future<void> _deleteRound(FundingRoundModel round) async {
    final confirmed = await context.showConfirmDialog(
      title: 'Delete Round "${round.title}"',
      content: 'Are you sure you want to delete this funding round?',
      confirmText: 'Delete',
      isDanger: true,
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(adminNotifierProvider.notifier)
          .deleteFundingRound(round.id);
      if (mounted) {
        context.showSnackBar('Round deleted successfully');
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Failed to delete round: $e', isError: true);
      }
    }
  }

  Future<void> _editStartup(StartupModel startup) async {
    final nameController = TextEditingController(text: startup.name);
    final industryController = TextEditingController(text: startup.industry);
    final descriptionController =
        TextEditingController(text: startup.description);
    final valuationController =
        TextEditingController(text: startup.valuation?.toString() ?? '');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Startup Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(label: 'Startup Name', controller: nameController),
            const SizedBox(height: 12),
            AppTextField(label: 'Industry', controller: industryController),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Description',
                controller: descriptionController,
                maxLines: 3),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Current Valuation',
                controller: valuationController,
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(adminNotifierProvider.notifier)
            .updateStartup(startup.id, {
          'name': nameController.text.trim(),
          'industry': industryController.text.trim(),
          'description': descriptionController.text.trim(),
          'valuation': num.tryParse(valuationController.text),
        });
        if (!mounted) return;
        context.showSnackBar('Startup updated successfully');
      } catch (e) {
        if (!mounted) return;
        context.showSnackBar('Failed to update startup: $e', isError: true);
      }
    }
  }

  Future<void> _assignNumber(String startupId) async {
    final confirmed = await context.showConfirmDialog(
      title: 'Assign Reference Number',
      content:
          'Assign a unique FDR reference number to this startup? This will replace FDR-000000.',
      confirmText: 'Assign',
    );
    if (confirmed != true) return;

    try {
      // Using direct firebase service for now or adding a method to AdminNotifier
      // For simplicity, I'll assume we add a method to AdminNotifier
      await ref
          .read(adminNotifierProvider.notifier)
          .assignReferenceNumber(startupId);
      if (!mounted) return;
      context.showSnackBar('Reference number assigned!');
    } catch (e) {
      if (!mounted) return;
      context.showSnackBar('Failed to assign number: $e', isError: true);
    }
  }

  Future<void> _editRound(FundingRoundModel round) async {
    final titleController = TextEditingController(text: round.title);
    final targetController =
        TextEditingController(text: round.targetAmount.toString());
    final valuationController =
        TextEditingController(text: round.valuation?.toString() ?? '');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Funding Round'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(label: 'Round Title', controller: titleController),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Target Amount',
                controller: targetController,
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Round Valuation',
                controller: valuationController,
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(adminNotifierProvider.notifier)
            .updateFundingRound(round.id, {
          'title': titleController.text.trim(),
          'targetAmount':
              double.tryParse(targetController.text) ?? round.targetAmount,
          'valuation': double.tryParse(valuationController.text),
        });
        if (!mounted) return;
        context.showSnackBar('Round updated successfully');
      } catch (e) {
        if (!mounted) return;
        context.showSnackBar('Failed to update round: $e', isError: true);
      }
    }
  }

  void _showInvestorPortfolio(
      BuildContext context, String investorName, String investorId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _InvestorPortfolioBottomSheet(
        investorName: investorName,
        investorId: investorId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final startupAsync = ref.watch(startupDetailProvider(widget.startupId));
    final adminState = ref.watch(adminNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Review Startup')),
      body: startupAsync.when(
        loading: () => const Center(child: LoadingIndicator()),
        error: (e, _) => ErrorView(message: e.toString()),
        data: (startup) {
          if (startup == null) {
            return const ErrorView(message: 'Startup not found');
          }
          final s = startup;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(startup: s),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FDRBadge(
                        startupNumber: s.startupNumber, showCopyButton: true),
                    if (s.startupNumber == 'FDR-000000') ...[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => _assignNumber(s.id),
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 14),
                        label: const Text('ASSIGN #',
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _RiskScoreBadge(score: s.riskScore, flags: s.riskFlags),
                const SizedBox(height: 24),
                _sectionTitle('FOUNDER VERIFICATION'),
                _infoRow('Legal Name', s.founderLegalName ?? 'N/A'),
                _infoRow('CNIC/Passport', s.founderCNIC ?? 'N/A'),
                _infoRow('Phone', s.founderPhone ?? 'N/A'),
                _linkRow('LinkedIn', s.founderLinkedIn),
                const SizedBox(height: 24),
                _sectionTitle('LEGAL IDENTITY'),
                _infoRow('Reg Number', s.businessRegNumber ?? 'Pending'),
                _infoRow('Country', s.countryOfRegistration ?? 'N/A'),
                _infoRow('Business Type', s.businessType ?? 'N/A'),
                _infoRow('Year Founded', s.yearFounded?.toString() ?? 'N/A'),
                const SizedBox(height: 24),
                _sectionTitle('FINANCIALS'),
                _infoRow('Target Amount',
                    AppFormatters.currency((s.targetAmount ?? 0).toDouble())),
                _infoRow('Equity Offered', '${s.equityOffered ?? 0}%'),
                _infoRow('Monthly Burn',
                    AppFormatters.currency((s.burnRate ?? 0).toDouble())),
                _infoRow('Current Stage', s.currentStage ?? 'N/A'),
                const SizedBox(height: 24),
                _sectionTitle('DOCUMENTS'),
                _DocumentList(documents: s.documents ?? {}, startupId: s.id),
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 16),
                _sectionTitle('MODERATION ACTION'),
                const SizedBox(height: 8),
                AppTextField(
                  label: 'Moderation Note (Visible to founder)',
                  controller: _noteController,
                  maxLines: 3,
                ),
                const SizedBox(height: 20),
                _ModerationButtons(
                  isActing: adminState.isActing,
                  onApprove: () => _moderate('approve', s),
                  onConditionallyApprove: () =>
                      _moderate('conditionally_approve', s),
                  onReject: () => _moderate('reject', s),
                  onDelete: () => _deleteStartup(s),
                  onEdit: () => _editStartup(s),
                ),
                const SizedBox(height: 32),
                _sectionTitle('INVESTOR CAP TABLE SUMMARY'),
                Consumer(
                  builder: (context, ref, child) {
                    final investmentsAsync =
                        ref.watch(startupInvestmentsProvider(s.id));
                    return investmentsAsync.when(
                      loading: () => const ShimmerList(itemCount: 3),
                      error: (e, _) => Text('Error loading cap table: $e'),
                      data: (investments) {
                        if (investments.isEmpty) {
                          return const Text('No investors yet.',
                              style: TextStyle(color: AppTheme.textMuted));
                        }

                        // Aggregate by investor
                        final Map<String, _AggregatedInvestor> aggregated = {};
                        double totalRaised = 0;

                        for (final inv in investments) {
                          totalRaised += inv.amount;
                          if (aggregated.containsKey(inv.investorId)) {
                            aggregated[inv.investorId]!.totalAmount +=
                                inv.amount;
                            if (inv.createdAt.isAfter(
                                aggregated[inv.investorId]!.lastInvestment)) {
                              aggregated[inv.investorId]!.lastInvestment =
                                  inv.createdAt;
                            }
                          } else {
                            aggregated[inv.investorId] = _AggregatedInvestor(
                              id: inv.investorId,
                              name: inv.investorName,
                              totalAmount: inv.amount,
                              lastInvestment: inv.createdAt,
                            );
                          }
                        }

                        final sortedInvestors = aggregated.values.toList()
                          ..sort(
                              (a, b) => b.totalAmount.compareTo(a.totalAmount));

                        return Container(
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppTheme.border.withValues(alpha: 0.5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLight.withValues(alpha: 0.3),
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(16)),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('TOTAL PLATFORM ROUNDS FUNDING',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                            color: AppTheme.primary)),
                                    Text(AppFormatters.currency(totalRaised),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.primary,
                                            fontSize: 16)),
                                  ],
                                ),
                              ),
                              ...sortedInvestors.map((investor) {
                                final percentage =
                                    (investor.totalAmount / totalRaised) * 100;
                                return ListTile(
                                  onTap: () => _showInvestorPortfolio(
                                      context,
                                      investor.name,
                                      investments
                                          .firstWhere((inv) =>
                                              inv.investorId == investor.id)
                                          .investorId),
                                  visualDensity: VisualDensity.compact,
                                  leading: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: const BoxDecoration(
                                        color: AppTheme.background,
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.person_outline,
                                        size: 16, color: AppTheme.textMuted),
                                  ),
                                  title: Text(investor.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                  subtitle: Text(
                                      'Last invested: ${AppFormatters.date(investor.lastInvestment)}',
                                      style: const TextStyle(fontSize: 10)),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                          AppFormatters.currency(
                                              investor.totalAmount),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13)),
                                      Text(
                                          '${percentage.toStringAsFixed(1)}% share',
                                          style: const TextStyle(
                                              color: AppTheme.primary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 32),
                _sectionTitle('FUNDING ROUNDS'),
                Consumer(
                  builder: (context, ref, child) {
                    final roundsAsync =
                        ref.watch(startupRoundsAdminProvider(s.id));
                    return roundsAsync.when(
                      loading: () => const ShimmerList(itemCount: 2),
                      error: (e, _) => Text('Error loading rounds: $e'),
                      data: (rounds) {
                        if (rounds.isEmpty) {
                          return const Text('No funding rounds found.',
                              style: TextStyle(color: AppTheme.textMuted));
                        }
                        final sortedRounds = rounds.toList()
                          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: sortedRounds.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final round = sortedRounds[index];
                            return _AdminRoundCard(
                              round: round,
                              onEdit: () => _editRound(round),
                              onDelete: () => _deleteRound(round),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: AppTheme.sectionLabel),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _linkRow(String label, String? url) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          if (url != null && url.isNotEmpty)
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(url)),
              child: const Text('View Profile ↗',
                  style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
            )
          else
            const Text('N/A', style: TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

class _RiskScoreBadge extends StatelessWidget {
  final int score;
  final List<String> flags;
  const _RiskScoreBadge({required this.score, required this.flags});

  @override
  Widget build(BuildContext context) {
    final color = score >= 3
        ? AppTheme.error
        : (score >= 1 ? AppTheme.warning : AppTheme.success);
    final label =
        score >= 3 ? 'HIGH RISK' : (score >= 1 ? 'MEDIUM RISK' : 'LOW RISK');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.security, color: color, size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w900, fontSize: 14)),
              const Spacer(),
              Text('Score: $score',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
          if (flags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: flags
                  .map((f) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(f,
                            style: TextStyle(
                                color: color,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _DocumentList extends StatelessWidget {
  final Map<String, String> documents;
  final String startupId;
  const _DocumentList({required this.documents, required this.startupId});

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return const Text('No documents uploaded yet',
          style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: 13,
              fontStyle: FontStyle.italic));
    }
    return Column(
      children: documents.entries
          .map((e) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined,
                    color: AppTheme.primary),
                title: Text(
                    e.key.replaceAll(RegExp(r'([A-Z])'), ' \\1').toUpperCase(),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
                trailing: TextButton(
                  onPressed: () => launchUrl(Uri.parse(e.value)),
                  child: const Text('VIEW'),
                ),
              ))
          .toList(),
    );
  }
}

class _ModerationButtons extends StatelessWidget {
  final bool isActing;
  final VoidCallback onApprove;
  final VoidCallback onConditionallyApprove;
  final VoidCallback onReject;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _ModerationButtons({
    required this.isActing,
    required this.onApprove,
    required this.onConditionallyApprove,
    required this.onReject,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Edit Details',
                variant: AppButtonVariant.outlined,
                onPressed: isActing ? null : onEdit,
                icon: Icons.edit_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Conditionally Approve',
                variant: AppButtonVariant.outlined,
                onPressed: isActing ? null : onConditionallyApprove,
                isLoading: isActing,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Full Approve',
                onPressed: isActing ? null : onApprove,
                isLoading: isActing,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Reject Startup',
                variant: AppButtonVariant.danger,
                onPressed: isActing ? null : onReject,
                isLoading: isActing,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'DELETE STARTUP PERMANENTLY',
          variant: AppButtonVariant.danger,
          onPressed: isActing ? null : onDelete,
          isLoading: isActing,
          icon: Icons.delete_forever,
        ),
      ],
    );
  }
}

class _AdminRoundCard extends StatelessWidget {
  final FundingRoundModel round;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AdminRoundCard({
    required this.round,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = round.status == RoundStatus.open
        ? AppTheme.success
        : AppTheme.textMuted;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(round.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      'Status: ${round.status.name.toUpperCase()}',
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        color: AppTheme.primary),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon:
                        const Icon(Icons.delete_outline, color: AppTheme.error),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _roundInfo('Target', AppFormatters.currency(round.targetAmount)),
              _roundInfo('Raised', AppFormatters.currency(round.raisedAmount)),
              _roundInfo('Investors', round.investorCount.toString()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _roundInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final StartupModel startup;
  const _Header({required this.startup});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppTheme.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: startup.logoUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                      imageUrl: startup.logoUrl!, fit: BoxFit.cover),
                )
              : const Icon(Icons.rocket_launch_rounded,
                  color: AppTheme.primary, size: 32),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(startup.name,
                  style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              Text(startup.industry,
                  style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _AggregatedInvestor {
  final String id;
  final String name;
  double totalAmount;
  DateTime lastInvestment;

  _AggregatedInvestor({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.lastInvestment,
  });
}

class _InvestorPortfolioBottomSheet extends ConsumerWidget {
  final String investorName;
  final String investorId;

  const _InvestorPortfolioBottomSheet({
    required this.investorName,
    required this.investorId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolioAsync = ref.watch(investorPortfolioProvider(investorId));

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(investorName.toUpperCase(),
                      style: AppTheme.sectionLabel),
                  const Text('Full Portfolio Details',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                ],
              ),
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          portfolioAsync.when(
            loading: () => const ShimmerList(itemCount: 4),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (investments) {
              if (investments.isEmpty) {
                return const Text('No portfolio history found.');
              }

              // Group by startup
              final Map<String, List<InvestmentModel>> grouped = {};
              for (final inv in investments) {
                if (!grouped.containsKey(inv.startupId)) {
                  grouped[inv.startupId] = [];
                }
                grouped[inv.startupId]!.add(inv);
              }

              return ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.6),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: grouped.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final startupId = grouped.keys.elementAt(index);
                    final startupInvestments = grouped[startupId]!;
                    final startupName = startupInvestments.first.startupName;
                    final totalInStartup = startupInvestments.fold(
                        0.0, (sum, inv) => sum + inv.amount);

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(startupName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                              Text(AppFormatters.currency(totalInStartup),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.primary)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text('Individual Contributions:',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.textMuted,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          ...startupInvestments.map((inv) => Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Row(
                                  children: [
                                    Expanded(
                                        child: Text('${inv.roundTitle}:',
                                            style:
                                                const TextStyle(fontSize: 11))),
                                    Text(AppFormatters.currency(inv.amount),
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () =>
                                          _editInvestment(context, ref, inv),
                                      child: const Icon(Icons.edit_outlined,
                                          size: 14, color: AppTheme.primary),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () =>
                                          _deleteInvestment(context, ref, inv),
                                      child: const Icon(Icons.delete_outline,
                                          size: 14, color: AppTheme.error),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _editInvestment(
      BuildContext context, WidgetRef ref, InvestmentModel investment) async {
    final amountController =
        TextEditingController(text: investment.amount.toString());

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Investment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Investor: ${investment.investorName}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: amountController,
              decoration:
                  const InputDecoration(labelText: 'Amount', prefixText: '\$'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref
            .read(adminNotifierProvider.notifier)
            .updateInvestment(investment.id, {
          'amount': double.tryParse(amountController.text) ?? investment.amount,
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Updated successfully')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Error: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  Future<void> _deleteInvestment(
      BuildContext context, WidgetRef ref, InvestmentModel investment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record'),
        content: const Text('Remove this investment record permanently?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref
            .read(adminNotifierProvider.notifier)
            .deleteInvestment(investment.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Record deleted')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Error: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }
}
