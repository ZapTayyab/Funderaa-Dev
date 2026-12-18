import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/enums/verification_status.dart';
import '../../../shared/models/investment_model.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../admin/domain/admin_notifier.dart';

const Color _kPageBg = Color(0xFFF8FAFC);
const Color _kCardBg = Color(0xFFFFFFFF);
const Color _kBorder = Color(0xFFE2E8F0);
const Color _kDivider = Color(0xFFF1F5F9);
const Color _kHeading = Color(0xFF0F172A);
const Color _kBody = Color(0xFF475569);
const Color _kMuted = Color(0xFF64748B);
const Color _kSubtle = Color(0xFF94A3B8);
const Color _kAccent = Color(0xFF2563EB);
const Color _kAccentSoft = Color(0xFFEFF6FF);
const Color _kDanger = Color(0xFFDC2626);
const Color _kDangerSoft = Color(0xFFFEF2F2);
const Color _kDangerBorder = Color(0xFFFECACA);

const BoxDecoration _kCardDecoration = BoxDecoration(
  color: _kCardBg,
  borderRadius: BorderRadius.all(Radius.circular(16)),
  border: Border.fromBorderSide(BorderSide(color: _kBorder)),
);

const TextStyle _kCardTitleStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w700,
  color: _kHeading,
  height: 1.2,
);

ButtonStyle _primaryButtonStyle({double height = 40}) {
  return FilledButton.styleFrom(
    backgroundColor: _kAccent,
    foregroundColor: Colors.white,
    minimumSize: Size(0, height),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

ButtonStyle _outlineButtonStyle({double height = 40}) {
  return OutlinedButton.styleFrom(
    foregroundColor: _kHeading,
    backgroundColor: Colors.white,
    minimumSize: Size(0, height),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    side: const BorderSide(color: _kBorder),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

String _initialFor(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed[0].toUpperCase();
}

class ProfileDesktopWorkspace extends StatelessWidget {
  final UserModel user;
  final bool editing;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final bool isSaving;
  final VoidCallback onEditToggle;
  final VoidCallback onCancelEdit;
  final Future<void> Function() onSave;
  final VoidCallback onAvatarUpload;
  final bool isAvatarUploading;

  final AsyncValue<List<InvestmentModel>> investmentsAsync;
  final AsyncValue<List<StartupModel>> founderStartupsAsync;
  final AdminState adminState;
  final VoidCallback onRetryOverview;

  final bool twoFactorEnabled;
  final bool notificationsEnabled;
  final ValueChanged<bool> onTwoFactorChanged;
  final ValueChanged<bool> onNotificationsChanged;

  final VoidCallback onChangePassword;
  final VoidCallback onContactSupport;
  final VoidCallback onSupportTickets;
  final VoidCallback onHelpCenter;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onRiskDisclosures;
  final Future<void> Function() onLogout;
  final Future<void> Function() onDeleteAccount;

  const ProfileDesktopWorkspace({
    super.key,
    required this.user,
    required this.editing,
    required this.formKey,
    required this.nameController,
    required this.isSaving,
    required this.onEditToggle,
    required this.onCancelEdit,
    required this.onSave,
    required this.onAvatarUpload,
    required this.isAvatarUploading,
    required this.investmentsAsync,
    required this.founderStartupsAsync,
    required this.adminState,
    required this.onRetryOverview,
    required this.twoFactorEnabled,
    required this.notificationsEnabled,
    required this.onTwoFactorChanged,
    required this.onNotificationsChanged,
    required this.onChangePassword,
    required this.onContactSupport,
    required this.onSupportTickets,
    required this.onHelpCenter,
    required this.onTerms,
    required this.onPrivacy,
    required this.onRiskDisclosures,
    required this.onLogout,
    required this.onDeleteAccount,
  });

  Future<void> _copyUserId(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: user.uid));
    if (!context.mounted) return;
    context.showSnackBar('User ID copied to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DesktopHeaderCard(
          user: user,
          isAvatarUploading: isAvatarUploading,
          onAvatarUpload: onAvatarUpload,
          onEditToggle: onEditToggle,
        ),
        if (editing) ...[
          const SizedBox(height: 16),
          _DesktopEditPanel(
            formKey: formKey,
            nameController: nameController,
            isSaving: isSaving,
            onCancel: onCancelEdit,
            onSave: onSave,
          ),
        ],
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AccountSummaryCard(
                    user: user,
                    onCopyUserId: () => _copyUserId(context),
                  ),
                  if (user.verificationStatus !=
                      VerificationStatus.verified) ...[
                    const SizedBox(height: 20),
                    _VerifyIdentityCard(status: user.verificationStatus),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfessionalOverviewCard(
                    role: user.role,
                    investmentsAsync: investmentsAsync,
                    founderStartupsAsync: founderStartupsAsync,
                    adminState: adminState,
                    onRetry: onRetryOverview,
                  ),
                  const SizedBox(height: 20),
                  _SecurityPreferencesCard(
                    twoFactorEnabled: twoFactorEnabled,
                    notificationsEnabled: notificationsEnabled,
                    onTwoFactorChanged: onTwoFactorChanged,
                    onNotificationsChanged: onNotificationsChanged,
                    onChangePassword: onChangePassword,
                  ),
                  const SizedBox(height: 20),
                  _HelpAndLegalRow(
                    onHelpCenter: onHelpCenter,
                    onContactSupport: onContactSupport,
                    onSupportTickets: onSupportTickets,
                    onTerms: onTerms,
                    onPrivacy: onPrivacy,
                    onRiskDisclosures: onRiskDisclosures,
                  ),
                  const SizedBox(height: 20),
                  _AccountFooterCard(
                    onLogout: onLogout,
                    onDeleteAccount: onDeleteAccount,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DesktopHeaderCard extends StatelessWidget {
  final UserModel user;
  final bool isAvatarUploading;
  final VoidCallback onAvatarUpload;
  final VoidCallback onEditToggle;

  const _DesktopHeaderCard({
    required this.user,
    required this.isAvatarUploading,
    required this.onAvatarUpload,
    required this.onEditToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProfileAvatar(
            user: user,
            isUploading: isAvatarUploading,
            onUpload: onAvatarUpload,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _kHeading,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: _kMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Pill(
                      label: user.role.displayName,
                      foreground: _kAccent,
                      background: _kAccentSoft,
                    ),
                    _VerificationPill(status: user.verificationStatus),
                    _Pill(
                      label: 'Joined ${AppFormatters.date(user.createdAt)}',
                      foreground: _kBody,
                      background: _kDivider,
                    ),
                    _Pill(
                      label:
                          'Updated ${AppFormatters.relativeTime(user.updatedAt)}',
                      foreground: _kBody,
                      background: _kDivider,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          FilledButton.icon(
            key: const ValueKey('desktop-edit-profile-button'),
            onPressed: onEditToggle,
            style: _primaryButtonStyle(),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Profile'),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final UserModel user;
  final bool isUploading;
  final VoidCallback onUpload;

  const _ProfileAvatar({
    required this.user,
    required this.isUploading,
    required this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = user.photoUrl?.trim();
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final initial = _initialFor(user.displayName);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: _kHeading,
          ),
          clipBehavior: Clip.antiAlias,
          child: hasPhoto
              ? CachedNetworkImage(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      const ColoredBox(color: Color(0xFF1E293B)),
                  errorWidget: (context, url, error) => Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Tooltip(
            message: 'Change profile photo',
            child: Material(
              color: _kAccent,
              shape: const CircleBorder(
                side: BorderSide(color: Colors.white, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: isUploading ? null : onUpload,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: Center(
                    child: isUploading
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color foreground;
  final Color background;

  const _Pill({
    required this.label,
    required this.foreground,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
    );
  }
}

class _VerificationPill extends StatelessWidget {
  final VerificationStatus status;

  const _VerificationPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = switch (status) {
      VerificationStatus.verified => (
          foreground: const Color(0xFF15803D),
          background: const Color(0xFFDCFCE7),
        ),
      VerificationStatus.pending => (
          foreground: const Color(0xFF1D4ED8),
          background: const Color(0xFFDBEAFE),
        ),
      VerificationStatus.rejected => (
          foreground: const Color(0xFFB91C1C),
          background: const Color(0xFFFEE2E2),
        ),
      VerificationStatus.unverified => (
          foreground: const Color(0xFFB45309),
          background: const Color(0xFFFEF3C7),
        ),
    };
    return _Pill(
      label: status.displayName,
      foreground: colors.foreground,
      background: colors.background,
    );
  }
}

class _DesktopEditPanel extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final bool isSaving;
  final VoidCallback onCancel;
  final Future<void> Function() onSave;

  const _DesktopEditPanel({
    required this.formKey,
    required this.nameController,
    required this.isSaving,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(24),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Profile Details', style: _kCardTitleStyle),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AppTextField(
                label: AppStrings.fullName,
                controller: nameController,
                validator: (v) => Validators.minLength(v, 2, fieldName: 'Name'),
                textCapitalization: TextCapitalization.words,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: isSaving ? null : onCancel,
                  style: _outlineButtonStyle(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: isSaving ? null : () => onSave(),
                  style: _primaryButtonStyle(),
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSummaryCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onCopyUserId;

  const _AccountSummaryCard({
    required this.user,
    required this.onCopyUserId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Account Summary', style: _kCardTitleStyle),
          const SizedBox(height: 8),
          _SummaryRow(label: 'Full Name', value: user.displayName),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _SummaryRow(label: 'Email', value: user.email),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _SummaryRow(label: 'Role', value: user.role.displayName),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _SummaryRow(
            label: 'Status',
            value: user.isVerified ? 'Verified' : 'Not verified',
          ),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _SummaryRow(
            label: 'User ID',
            value: user.uid,
            monospace: true,
            trailing: IconButton(
              key: const ValueKey('copy-user-id-button'),
              tooltip: 'Copy User ID',
              onPressed: onCopyUserId,
              icon: const Icon(Icons.copy_rounded, size: 15, color: _kMuted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              style: IconButton.styleFrom(
                backgroundColor: _kCardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: _kBorder),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool monospace;
  final Widget? trailing;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.monospace = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final labelWidget = Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: _kMuted,
      ),
    );
    final valueWidget = Tooltip(
      message: monospace ? value : '',
      waitDuration: const Duration(milliseconds: 600),
      child: Text(
        value,
        maxLines: monospace ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: monospace ? 13 : 13.5,
          fontWeight: monospace ? FontWeight.w500 : FontWeight.w600,
          color: _kHeading,
          fontFamily: monospace ? 'monospace' : null,
          letterSpacing: monospace ? 0.1 : null,
          height: 1.3,
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 300) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelWidget,
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(child: valueWidget),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                  ],
                ),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: 112, child: labelWidget),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: valueWidget),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VerifyIdentityCard extends StatelessWidget {
  final VerificationStatus status;

  const _VerifyIdentityCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final isRejected = status == VerificationStatus.rejected;
    final isPending = status == VerificationStatus.pending;
    final title = switch (status) {
      VerificationStatus.pending => 'Verification in Progress',
      VerificationStatus.rejected => 'Verification Rejected',
      _ => 'Verify Your Identity',
    };
    final subtitle = switch (status) {
      VerificationStatus.pending =>
        'Our team is currently reviewing your documents. This usually takes 24-48 hours.',
      VerificationStatus.rejected =>
        'Your documents were not accepted. Please check the details and try again.',
      _ =>
        'Complete your profile verification to unlock all platform features and increase trust.',
    };
    final actionLabel =
        isRejected ? 'Retry Verification' : 'Start Verification';
    final accent = isRejected ? _kDanger : _kAccent;
    final icon = isPending
        ? Icons.history_rounded
        : isRejected
            ? Icons.warning_amber_rounded
            : Icons.verified_user_outlined;

    return Container(
      decoration: BoxDecoration(
        color: isRejected ? _kDangerSoft : _kPageBg,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.fromBorderSide(
          BorderSide(
              color: isRejected ? _kDangerBorder : const Color(0xFFBFDBFE)),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isRejected ? _kDangerSoft : _kAccentSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        isRejected ? _kDangerBorder : const Color(0xFFDBEAFE),
                  ),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _kHeading,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: _kBody,
              height: 1.5,
            ),
          ),
          if (!isPending) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push(RouteNames.verification),
              style: _primaryButtonStyle(height: 42),
              child: Text(actionLabel),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfessionalOverviewCard extends StatelessWidget {
  final UserRole role;
  final AsyncValue<List<InvestmentModel>> investmentsAsync;
  final AsyncValue<List<StartupModel>> founderStartupsAsync;
  final AdminState adminState;
  final VoidCallback onRetry;

  const _ProfessionalOverviewCard({
    required this.role,
    required this.investmentsAsync,
    required this.founderStartupsAsync,
    required this.adminState,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> actions = switch (role) {
      UserRole.entrepreneur => [
          OutlinedButton.icon(
            onPressed: () => context.push(RouteNames.myStartups),
            style: _outlineButtonStyle(height: 38),
            icon: const Icon(Icons.business_outlined, size: 16),
            label: const Text('My Startups'),
          ),
          FilledButton.icon(
            onPressed: () => context.push(RouteNames.createStartup),
            style: _primaryButtonStyle(height: 38),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Create Startup'),
          ),
        ],
      UserRole.investor => [
          OutlinedButton.icon(
            onPressed: () => context.push(RouteNames.myInvestments),
            style: _outlineButtonStyle(height: 38),
            icon: const Icon(Icons.analytics_outlined, size: 16),
            label: const Text('Detailed Analytics'),
          ),
          FilledButton.icon(
            onPressed: () => context.push(RouteNames.startupList),
            style: _primaryButtonStyle(height: 38),
            icon: const Icon(Icons.explore_outlined, size: 16),
            label: const Text('Explore Startups'),
          ),
        ],
      UserRole.admin => [
          OutlinedButton.icon(
            onPressed: () => context.push(RouteNames.adminPanel),
            style: _outlineButtonStyle(height: 38),
            icon: const Icon(Icons.admin_panel_settings_rounded, size: 16),
            label: const Text('Admin Panel'),
          ),
          FilledButton.icon(
            onPressed: () => context.push(RouteNames.adminPanel),
            style: _primaryButtonStyle(height: 38),
            icon: const Icon(Icons.gavel_rounded, size: 16),
            label: const Text('Pending Approvals'),
          ),
        ],
    };

    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wideHeader = constraints.maxWidth >= 520;
          final actionWrap = Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.end,
            children: actions,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wideHeader)
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Professional Overview',
                        style: _kCardTitleStyle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    actionWrap,
                  ],
                )
              else ...[
                const Text('Professional Overview', style: _kCardTitleStyle),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: actionWrap),
              ],
              const SizedBox(height: 20),
              switch (role) {
                UserRole.entrepreneur => _buildFounderOverview(),
                UserRole.investor => _buildInvestorOverview(),
                UserRole.admin => _buildAdminOverview(),
              },
            ],
          );
        },
      ),
    );
  }

  Widget _buildFounderOverview() {
    return founderStartupsAsync.when(
      loading: () => const _KpiLoading(),
      error: (e, _) => _OverviewError(
        message: 'Could not load your startup overview.',
        onRetry: onRetry,
      ),
      data: (startups) {
        final approved =
            startups.where((s) => s.status == StartupStatus.approved).length;
        final submitted =
            startups.where((s) => s.status == StartupStatus.submitted).length;
        final conditionals = startups
            .where((s) => s.status == StartupStatus.conditionallyApproved)
            .length;
        final rejected =
            startups.where((s) => s.status == StartupStatus.rejected).length;
        return _KpiStrip(
          items: [
            _KpiItem(
              label: 'Approved',
              value: '$approved',
              icon: Icons.verified_rounded,
              color: const Color(0xFF16A34A),
            ),
            _KpiItem(
              label: 'Submitted',
              value: '$submitted',
              icon: Icons.hourglass_empty_rounded,
              color: const Color(0xFFD97706),
            ),
            _KpiItem(
              label: 'Conditionals',
              value: '$conditionals',
              icon: Icons.pending_actions_rounded,
              color: const Color(0xFFEA580C),
            ),
            _KpiItem(
              label: 'Rejected',
              value: '$rejected',
              icon: Icons.cancel_outlined,
              color: _kDanger,
            ),
          ],
        );
      },
    );
  }

  Widget _buildInvestorOverview() {
    return investmentsAsync.when(
      loading: () => const _KpiLoading(),
      error: (e, _) => _OverviewError(
        message: 'Could not load your investment overview.',
        onRetry: onRetry,
      ),
      data: (investments) {
        final confirmed =
            investments.where((i) => i.status == InvestmentStatus.confirmed);
        final total = investments.fold<double>(0, (sum, i) => sum + i.amount);
        return _KpiStrip(
          items: [
            _KpiItem(
              label: 'Total Invested',
              value: AppFormatters.currency(total),
              icon: Icons.trending_up_rounded,
              color: _kAccent,
            ),
            _KpiItem(
              label: 'Investments',
              value: '${investments.length}',
              icon: Icons.account_balance_wallet_outlined,
              color: const Color(0xFF0F766E),
            ),
            _KpiItem(
              label: 'Confirmed',
              value: '${confirmed.length}',
              icon: Icons.check_circle_outline_rounded,
              color: const Color(0xFF16A34A),
            ),
            _KpiItem(
              label: 'Pending/Other',
              value: '${investments.length - confirmed.length}',
              icon: Icons.hourglass_empty_rounded,
              color: const Color(0xFFD97706),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdminOverview() {
    final metrics = adminState.metrics;
    if (metrics == null) return const _KpiLoading();
    return _KpiStrip(
      items: [
        _KpiItem(
          label: 'Total Users',
          value: metrics['totalUsers']?.toString() ?? '0',
          icon: Icons.people_outline_rounded,
          color: _kAccent,
        ),
        _KpiItem(
          label: 'Startups',
          value: metrics['totalStartups']?.toString() ?? '0',
          icon: Icons.business_outlined,
          color: const Color(0xFF7C3AED),
        ),
        _KpiItem(
          label: 'Total Raised',
          value: AppFormatters.currencyCompact(
            (metrics['totalRaised'] as num?)?.toDouble() ?? 0,
          ),
          icon: Icons.trending_up_rounded,
          color: const Color(0xFF16A34A),
        ),
        _KpiItem(
          label: 'Pending',
          value: metrics['pendingStartups']?.toString() ?? '0',
          icon: Icons.hourglass_empty_rounded,
          color: const Color(0xFFD97706),
        ),
      ],
    );
  }
}

class _KpiItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class _KpiStrip extends StatelessWidget {
  final List<_KpiItem> items;

  const _KpiStrip({required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 480) {
          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: _KpiTile(item: items[i])),
              ],
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: _KpiTile(item: items[0])),
                const SizedBox(width: 12),
                Expanded(child: _KpiTile(item: items[1])),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _KpiTile(item: items[2])),
                const SizedBox(width: 12),
                Expanded(child: _KpiTile(item: items[3])),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  final _KpiItem item;

  const _KpiTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _kPageBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, size: 15, color: item.color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _kHeading,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiLoading extends StatelessWidget {
  const _KpiLoading();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          const Expanded(
            child: ShimmerContainer(
              width: double.infinity,
              height: 78,
              borderRadius: 12,
            ),
          ),
        ],
      ],
    );
  }
}

class _OverviewError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _OverviewError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _kPageBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 17, color: _kMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5, color: _kBody),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: _kAccent,
              minimumSize: const Size(0, 32),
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

class _SecurityPreferencesCard extends StatelessWidget {
  final bool twoFactorEnabled;
  final bool notificationsEnabled;
  final ValueChanged<bool> onTwoFactorChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final VoidCallback onChangePassword;

  const _SecurityPreferencesCard({
    required this.twoFactorEnabled,
    required this.notificationsEnabled,
    required this.onTwoFactorChanged,
    required this.onNotificationsChanged,
    required this.onChangePassword,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Security & Preferences', style: _kCardTitleStyle),
          const SizedBox(height: 10),
          _DesktopRow(
            icon: Icons.lock_outline_rounded,
            title: 'Change Password',
            onTap: onChangePassword,
          ),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _DesktopRow(
            icon: Icons.security_rounded,
            title: 'Two-Factor Authentication',
            subtitle: 'Secure sign-in is coming soon',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Two-Factor Authentication is coming soon.'),
              ),
            ),
            trailing: const _ComingSoonBadge(),
          ),
          const Divider(height: 1, thickness: 1, color: _kDivider),
          _DesktopRow(
            icon: Icons.notifications_none_rounded,
            title: 'Push Notifications',
            subtitle: 'Alerts are coming soon',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Push Notifications are coming soon.'),
              ),
            ),
            trailing: const _ComingSoonBadge(),
          ),
        ],
      ),
    );
  }
}

class _ComingSoonBadge extends StatelessWidget {
  const _ComingSoonBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE0ECFF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Coming soon',
        style: TextStyle(
          color: Color(0xFF2563EB),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DesktopRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _DesktopRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: _kPageBg,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _kAccentSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: _kAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _kHeading,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: _kMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: _kSubtle,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpAndLegalRow extends StatelessWidget {
  final VoidCallback onHelpCenter;
  final VoidCallback onContactSupport;
  final VoidCallback onSupportTickets;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onRiskDisclosures;

  const _HelpAndLegalRow({
    required this.onHelpCenter,
    required this.onContactSupport,
    required this.onSupportTickets,
    required this.onTerms,
    required this.onPrivacy,
    required this.onRiskDisclosures,
  });

  @override
  Widget build(BuildContext context) {
    final helpCard = _LinkListCard(
      title: 'Help & Support',
      rows: [
        _DesktopRow(
          icon: Icons.help_outline_rounded,
          title: 'Help Center',
          onTap: onHelpCenter,
        ),
        const Divider(height: 1, thickness: 1, color: _kDivider),
        _DesktopRow(
          icon: Icons.support_agent_rounded,
          title: 'Contact Support',
          onTap: onContactSupport,
        ),
        const Divider(height: 1, thickness: 1, color: _kDivider),
        _DesktopRow(
          icon: Icons.history_rounded,
          title: 'Support Tickets',
          subtitle: 'View your request history',
          onTap: onSupportTickets,
        ),
      ],
    );
    final legalCard = _LinkListCard(
      title: 'Legal & Compliance',
      rows: [
        _DesktopRow(
          icon: Icons.description_outlined,
          title: 'Terms of Service',
          onTap: onTerms,
        ),
        const Divider(height: 1, thickness: 1, color: _kDivider),
        _DesktopRow(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy Policy',
          onTap: onPrivacy,
        ),
        const Divider(height: 1, thickness: 1, color: _kDivider),
        _DesktopRow(
          icon: Icons.gavel_rounded,
          title: 'Risk Disclosures',
          onTap: onRiskDisclosures,
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 480) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: helpCard),
              const SizedBox(width: 20),
              Expanded(child: legalCard),
            ],
          );
        }
        return Column(
          children: [
            helpCard,
            const SizedBox(height: 20),
            legalCard,
          ],
        );
      },
    );
  }
}

class _LinkListCard extends StatelessWidget {
  final String title;
  final List<Widget> rows;

  const _LinkListCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _kCardTitleStyle),
          const SizedBox(height: 10),
          ...rows,
        ],
      ),
    );
  }
}

class _AccountFooterCard extends StatelessWidget {
  final Future<void> Function() onLogout;
  final Future<void> Function() onDeleteAccount;

  const _AccountFooterCard({
    required this.onLogout,
    required this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context) {
    final logoutButton = OutlinedButton.icon(
      key: const ValueKey('desktop-logout-button'),
      onPressed: () => onLogout(),
      style: OutlinedButton.styleFrom(
        foregroundColor: _kDanger,
        backgroundColor: Colors.white,
        overlayColor: _kDangerSoft,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        side: const BorderSide(color: _kBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      icon: const Icon(Icons.logout_rounded, size: 16),
      label: const Text('Log Out'),
    );
    final deleteButton = OutlinedButton.icon(
      key: const ValueKey('desktop-delete-account-button'),
      onPressed: () => onDeleteAccount(),
      style: OutlinedButton.styleFrom(
        foregroundColor: _kDanger,
        backgroundColor: _kDangerSoft,
        overlayColor: const Color(0xFFFEE2E2),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        side: const BorderSide(color: _kDangerBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      icon: const Icon(Icons.delete_outline_rounded, size: 16),
      label: const Text('Delete Account'),
    );

    return Container(
      decoration: _kCardDecoration,
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const label = Text(
            'Account',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _kHeading,
            ),
          );
          final buttons = Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [logoutButton, deleteButton],
          );
          if (constraints.maxWidth >= 440) {
            return Row(
              children: [
                label,
                const Spacer(),
                buttons,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              const SizedBox(height: 12),
              buttons,
            ],
          );
        },
      ),
    );
  }
}
