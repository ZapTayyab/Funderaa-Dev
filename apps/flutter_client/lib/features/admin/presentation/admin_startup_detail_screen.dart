import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/admin_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';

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
    final confirmed = await context.showConfirmDialog(
      title: action == 'approve' ? AppStrings.approve : AppStrings.reject,
      content:
          '${action == 'approve' ? 'Approve' : 'Reject'} "${startup.name}"?',
      confirmText: action == 'approve' ? AppStrings.approve : AppStrings.reject,
      isDanger: action == 'reject',
    );
    if (confirmed != true || !mounted) return;

    try {
      if (action == 'approve') {
        await ref
            .read(adminNotifierProvider.notifier)
            .approveStartup(startup.id, note: note.isEmpty ? null : note);
      } else {
        await ref
            .read(adminNotifierProvider.notifier)
            .rejectStartup(startup.id, note: note.isEmpty ? null : note);
      }
      if (mounted) {
        context.showSnackBar('Startup ${action}d successfully');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar(
        ref.read(adminNotifierProvider).error ??
              'Action failed',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final startupAsync = ref.watch(startupDetailProvider(widget.startupId));
    final adminState = ref.watch(adminNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Review Startup')),
      body: startupAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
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
        error: (e, _) => ErrorView(message: e.toString()),
        data: (startup) {
          if (startup == null) {
            return const ErrorView(message: 'Startup not found');
          }
          final s = startup as StartupModel;
          final isPending = s.status == StartupStatus.pending;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(startup: s),
                const SizedBox(height: 24),
                Text('DESCRIPTION', style: AppTheme.sectionLabel),
                const SizedBox(height: 12),
                Text(
                  s.description,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),
                Text('VITALS', style: AppTheme.sectionLabel),
                const SizedBox(height: 12),
                _VitalsGrid(startup: s),
                const SizedBox(height: 32),
                if (isPending) ...[
                  const Divider(),
                  const SizedBox(height: AppSizes.md),
                  Text(AppStrings.moderationNote,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: AppSizes.sm),
                  AppTextField(
                    label: AppStrings.moderationNote,
                    controller: _noteController,
                    maxLines: 3,
                  ),
                  const SizedBox(height: AppSizes.lg),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: AppStrings.reject,
                          variant: AppButtonVariant.danger,
                          onPressed: adminState.isActing
                              ? null
                              : () => _moderate('reject', s),
                          isLoading: adminState.isActing,
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: AppButton(
                          label: AppStrings.approve,
                          onPressed: adminState.isActing
                              ? null
                              : () => _moderate('approve', s),
                          isLoading: adminState.isActing,
                        ),
                      ),
                    ],
                  ),
                ] else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: (s.status == StartupStatus.approved
                              ? AppTheme.success
                              : AppTheme.error)
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (s.status == StartupStatus.approved
                                ? AppTheme.success
                                : AppTheme.error)
                            .withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          s.status == StartupStatus.approved
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: s.status == StartupStatus.approved
                              ? AppTheme.success
                              : AppTheme.error,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'MODERATION: ${s.status.displayName.toUpperCase()}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            fontSize: 12,
                            color: s.status == StartupStatus.approved
                                ? AppTheme.success
                                : AppTheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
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
        Hero(
          tag: 'startup_logo_${startup.id}',
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: startup.logoUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: startup.logoUrl!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const ShimmerContainer(width: 60, height: 60),
                      errorWidget: (context, url, error) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppTheme.primary,
                        size: 30,
                      ),
                    ),
                  )
                : const Icon(Icons.rocket_launch_rounded,
                    color: AppTheme.primary, size: 30),
          ),
        ),
        const SizedBox(width: 16),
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
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Text(
                startup.industry,
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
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
          label: 'Founder',
          value: startup.founderName,
          icon: Icons.person_outline,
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
      ],
    );
  }
}

class _VitalTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isNumeric;

  const _VitalTile({
    required this.label,
    required this.value,
    required this.icon,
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
          Icon(icon, size: 16, color: AppTheme.textMuted),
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
                    color: AppTheme.textPrimary,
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