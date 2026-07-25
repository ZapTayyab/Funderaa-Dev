import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../auth/domain/auth_notifier.dart';
import '../domain/profile_notifier.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/enums/startup_status.dart';
import '../../../shared/enums/verification_status.dart';
import '../../../shared/models/investment_model.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../features/investments/domain/investment_notifier.dart';
import '../../../features/startups/domain/startup_notifier.dart';
import '../../../features/admin/domain/admin_notifier.dart';
import '../../../features/support/domain/support_notifier.dart';
import '../../../shared/widgets/investor_contract_modal.dart';
import '../../../shared/models/support_ticket_model.dart';

class ProfileScreenRedesign extends ConsumerStatefulWidget {
  const ProfileScreenRedesign({super.key});

  @override
  ConsumerState<ProfileScreenRedesign> createState() =>
      _ProfileScreenRedesignState();
}

class _ProfileScreenRedesignState extends ConsumerState<ProfileScreenRedesign> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _walletController;
  bool _editing = false;
  bool _notificationsEnabled = true;
  bool _twoFactorEnabled = false;

  static const List<String> _supportCategories = [
    'Account',
    'Investments',
    'Funding Rounds',
    'Payments',
    'Compliance',
    'Technical',
    'Other',
  ];

  static const List<String> _supportPriorities = [
    'Low',
    'Normal',
    'High',
    'Urgent',
  ];

  static const List<String> _walletProviders = [
    'MetaMask',
    'Binance',
    'Trust Wallet',
    'Coinbase',
    'Other',
  ];

  bool _didLoadAdminMetrics = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = ref.read(authNotifierProvider).user;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _walletController = TextEditingController(text: user?.walletAddress ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _walletController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;
    try {
      final user = ref.read(authNotifierProvider).user;
      if (user == null) return;
      await ref.read(profileNotifierProvider.notifier).updateProfile(
            displayName: _nameController.text.trim(),
            walletProvider: user.walletProvider,
            updateWallet: false,
          );
      if (!mounted) return;
      setState(() => _editing = false);
      context.showSnackBar('Profile updated!');
    } catch (_) {
      if (!mounted) return;
      context.showSnackBar('Update failed', isError: true);
    }
  }

  Future<void> _logout() async {
    final confirmed = await context.showConfirmDialog(
      title: AppStrings.logout,
      content: 'Are you sure you want to log out?',
      confirmText: AppStrings.logout,
      isDanger: true,
    );
    if (confirmed != true || !mounted) return;
    await ref.read(authNotifierProvider.notifier).logout();
  }

  void _showInfoDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(title, style: const TextStyle(color: AppTheme.textPrimary)),
        content: SingleChildScrollView(
            child: Text(content,
                style: const TextStyle(color: AppTheme.textMuted))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text('Close', style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final newPasswordController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: AppTextField(
            label: 'New Password',
            controller: newPasswordController,
            obscureText: true,
            validator: (v) => v != null && v.length >= 6
                ? null
                : 'Password must be at least 6 characters',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          AppButton(
            label: 'Update',
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(context, true);
              }
            },
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        await FirebaseAuth.instance.currentUser
            ?.updatePassword(newPasswordController.text);
        if (mounted) context.showSnackBar('Password updated successfully');
      } catch (e) {
        if (mounted)
          context.showSnackBar(
              'Failed to update password. You may need to re-login.',
              isError: true);
      }
    }
  }

  Future<void> _showSupportTickets() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          height: MediaQuery.of(sheetContext).size.height * 0.7,
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Consumer(
            builder: (context, ref, child) {
              final user = ref.read(authNotifierProvider).user;
              if (user == null) return const SizedBox();
              final ticketsAsync =
                  ref.watch(supportTicketsForUserProvider(user.uid));

              return ticketsAsync.when(
                data: (tickets) {
                  if (tickets.isEmpty) {
                    return const Center(
                        child: Text('No support tickets found.',
                            style: TextStyle(color: AppTheme.textMuted)));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: tickets.length,
                    itemBuilder: (context, index) {
                      final ticket = tickets[index];
                      return Card(
                        color: AppTheme.background,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(ticket.subject,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary)),
                          subtitle: Text(
                              '\${ticket.category} - \${ticket.status.toUpperCase()}',
                              style:
                                  const TextStyle(color: AppTheme.textMuted)),
                          trailing: Text(ticket.priority,
                              style: TextStyle(
                                  color: ticket.priority == 'High' ||
                                          ticket.priority == 'Urgent'
                                      ? AppTheme.error
                                      : AppTheme.primary)),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) =>
                    Center(child: Text('Error loading tickets: \$e')),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showWalletDialog(UserModel user) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(text: user.walletAddress ?? '');
    String provider = user.walletProvider ?? _walletProviders.first;

    final result = await showModalBottomSheet<_WalletUpdate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softShadow,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Wallet Connection',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Update or remove your connected wallet address.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: provider,
                    items: _walletProviders
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text(p),
                            ))
                        .toList(),
                    onChanged: (v) => provider = v ?? provider,
                    decoration: const InputDecoration(
                      labelText: 'Wallet Provider',
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Wallet Address',
                    hint: '0x...',
                    controller: controller,
                    validator: Validators.ethAddressOptional,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if ((user.walletAddress ?? '').isNotEmpty)
                        Expanded(
                          child: AppButton(
                            label: 'Remove',
                            variant: AppButtonVariant.outlined,
                            onPressed: () => Navigator.of(sheetContext)
                                .pop(const _WalletUpdate.remove()),
                          ),
                        ),
                      if ((user.walletAddress ?? '').isNotEmpty)
                        const SizedBox(width: 12),
                      Expanded(
                        child: AppButton(
                          label: 'Save',
                          onPressed: () {
                            if (formKey.currentState?.validate() != true) {
                              return;
                            }
                            Navigator.of(sheetContext).pop(
                              _WalletUpdate.save(
                                address: controller.text.trim(),
                                provider: provider,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    controller.dispose();
    if (!mounted || result == null) return;

    try {
      if (result.remove) {
        await ref.read(profileNotifierProvider.notifier).updateProfile(
              displayName: user.displayName,
              walletAddress: null,
              walletProvider: null,
              updateWallet: true,
            );
        if (mounted) context.showSnackBar('Wallet removed');
        return;
      }

      await ref.read(profileNotifierProvider.notifier).updateProfile(
            displayName: user.displayName,
            walletAddress: result.address,
            walletProvider: result.provider,
            updateWallet: true,
          );
      if (mounted) context.showSnackBar('Wallet updated');
    } catch (_) {
      if (mounted) context.showSnackBar('Wallet update failed', isError: true);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final xfile = await _picker.pickImage(
      source: ImageSource.gallery,
      // Reduce upload size for faster UX.
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (xfile == null || !mounted) return;

    final bytes = await xfile.readAsBytes();
    final name = xfile.name;
    final parts = name.split('.');
    final extension = parts.length >= 2 ? parts.last.toLowerCase() : 'jpg';

    try {
      await ref
          .read(profileNotifierProvider.notifier)
          .updateProfilePhoto(bytes: bytes, extension: extension);
      if (!mounted) return;
      context.showSnackBar('Profile photo updated!');
    } catch (_) {
      if (!mounted) return;
      context.showSnackBar('Photo upload failed', isError: true);
    }
  }

  Future<void> _openSupportForm(UserModel user) async {
    final subjectController = TextEditingController();
    final messageController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String category = _supportCategories.first;
    String priority = _supportPriorities[1];
    XFile? selectedImage;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Help & Support',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Share the details below and our team will respond.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Subject',
                        controller: subjectController,
                        validator: (v) =>
                            Validators.minLength(v, 4, fieldName: 'Subject'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: category,
                              items: _supportCategories
                                  .map((c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => category = v ?? category),
                              decoration: const InputDecoration(
                                labelText: 'Category',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: priority,
                              items: _supportPriorities
                                  .map((p) => DropdownMenuItem(
                                        value: p,
                                        child: Text(p),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => priority = v ?? priority),
                              decoration: const InputDecoration(
                                labelText: 'Priority',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Message',
                        controller: messageController,
                        maxLines: 4,
                        validator: (v) =>
                            Validators.minLength(v, 10, fieldName: 'Message'),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surface.withOpacity(0.5),
                          border: Border.all(color: AppTheme.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            selectedImage == null
                                ? 'Attach Screenshot (optional)'
                                : 'Image: ${selectedImage!.name}',
                            style: const TextStyle(fontSize: 14),
                          ),
                          trailing: Icon(
                            selectedImage == null
                                ? Icons.image_outlined
                                : Icons.check_circle,
                            color: selectedImage == null
                                ? AppTheme.textMuted
                                : AppTheme.success,
                          ),
                          onTap: () async {
                            final xfile = await _picker.pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 800,
                              maxHeight: 800,
                              imageQuality: 85,
                            );
                            if (xfile != null) {
                              selectedImage = xfile;
                              setState(() {});
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: AppStrings.cancel,
                              variant: AppButtonVariant.outlined,
                              onPressed: () =>
                                  Navigator.of(sheetContext).pop(false),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppButton(
                              label: 'Submit Request',
                              onPressed: () {
                                if (formKey.currentState?.validate() != true) {
                                  return;
                                }
                                Navigator.of(sheetContext).pop(true);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (result != true) return;

    String? base64Image;
    String? imageName;
    String? imageMime;
    if (selectedImage != null) {
      final bytes = await selectedImage!.readAsBytes();
      base64Image = base64Encode(bytes);
      imageName = selectedImage!.name;
      imageMime = 'image/${selectedImage!.name.split('.').last}';
    }

    final ticket = SupportTicketModel(
      id: '',
      userId: user.uid,
      userName: user.displayName,
      userEmail: user.email,
      role: user.role,
      subject: subjectController.text.trim(),
      message: messageController.text.trim(),
      category: category,
      priority: priority,
      attachmentBase64: base64Image,
      attachmentName: imageName,
      attachmentMime: imageMime,
      status: 'open',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      await ref.read(supportRepositoryProvider).createTicket(ticket);
      if (!mounted) return;
      context.showSnackBar('Support request submitted.');
    } catch (_) {
      if (!mounted) return;
      context.showSnackBar('Failed to submit support request', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    final user = auth.user;
    if (auth.isLoading || user == null) {
      return const _ProfileLoadingSkeleton();
    }

    // Keep metrics fresh for Admin profiles (only once per session).
    if (user.role == UserRole.admin && !_didLoadAdminMetrics) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _didLoadAdminMetrics = true;
        ref.read(adminNotifierProvider.notifier).loadMetrics();
      });
    }

    final role = user.role;
    final profileState = ref.watch(profileNotifierProvider);
    final investmentsAsync = ref.watch(myInvestmentsProvider(user.uid));
    final founderStartupsAsync = ref.watch(founderStartupsProvider(user.uid));
    final adminState = ref.watch(adminNotifierProvider);
    final pendingAsync = ref.watch(pendingStartupsAdminProvider);
    final bottomNavHeight = 60 + MediaQuery.of(context).padding.bottom;

    return ColoredBox(
      color: AppTheme.background,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(authNotifierProvider);
          if (user.role == UserRole.admin) {
            ref.read(adminNotifierProvider.notifier).loadMetrics();
            ref.invalidate(pendingStartupsAdminProvider);
          }
          if (user.role == UserRole.entrepreneur) {
            ref.invalidate(founderStartupsProvider(user.uid));
          }
          if (user.role == UserRole.investor) {
            ref.invalidate(myInvestmentsProvider(user.uid));
          }
          ref.invalidate(supportTicketsForUserProvider(user.uid));
          await Future.delayed(const Duration(milliseconds: 500));
        },
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                userName: user.displayName,
                userEmail: user.email,
                role: role,
                verificationStatus: user.verificationStatus,
                joinedAt: user.createdAt,
                updatedAt: user.updatedAt,
                avatarUrl: user.photoUrl,
                editing: _editing,
                onAvatarUpload: _pickAndUploadAvatar,
                isAvatarUploading: profileState.isUpdating,
                onEditToggle: () {
                  setState(() => _editing = !_editing);
                  _nameController.text = user.displayName;
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _EditingPanel(
                  editing: _editing,
                  formKey: _formKey,
                  nameController: _nameController,
                  isSaving: profileState.isUpdating,
                  onCancel: () {
                    setState(() => _editing = false);
                    _nameController.text = user.displayName;
                  },
                  onSave: _save,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _AccountOverview(
                  user: user,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),
            if (user.verificationStatus != VerificationStatus.verified)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
                sliver: SliverToBoxAdapter(
                  child: _VerificationCard(status: user.verificationStatus),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),

            // Role-specific content
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _RoleSpecific(
                  role: role,
                  investmentsAsync: investmentsAsync,
                  founderStartupsAsync: founderStartupsAsync,
                  adminState: adminState,
                  pendingAsync: pendingAsync,
                ),
              ),
            ),
            // Security & Preferences
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _SettingsGroup(
                  title: 'SECURITY & PREFERENCES',
                  children: [
                    _SettingsTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'Change Password',
                      onTap: _showChangePasswordDialog,
                    ),
                    _SettingsTile(
                      icon: Icons.security_rounded,
                      title: 'Two-Factor Authentication',
                      subtitle: 'Extra account security',
                      trailing: Switch.adaptive(
                        value: _twoFactorEnabled,
                        activeColor: AppTheme.primary,
                        onChanged: (v) => setState(() => _twoFactorEnabled = v),
                      ),
                      onTap: () => setState(
                          () => _twoFactorEnabled = !_twoFactorEnabled),
                    ),
                    _SettingsTile(
                      icon: Icons.notifications_none_rounded,
                      title: 'Push Notifications',
                      trailing: Switch.adaptive(
                        value: _notificationsEnabled,
                        activeColor: AppTheme.primary,
                        onChanged: (v) =>
                            setState(() => _notificationsEnabled = v),
                      ),
                      onTap: () => setState(
                          () => _notificationsEnabled = !_notificationsEnabled),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),

            // Help & Support
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _SettingsGroup(
                  title: 'HELP & SUPPORT',
                  children: [
                    _SettingsTile(
                      icon: Icons.help_outline_rounded,
                      title: 'Help Center',
                      onTap: () => _showInfoDialog('Help Center',
                          'For any inquiries or support, please submit a support ticket using the Contact Support option or email us at support@venturelink.com.'),
                    ),
                    _SettingsTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Contact Support',
                      onTap: () => _openSupportForm(user),
                    ),
                    _SettingsTile(
                      icon: Icons.history_rounded,
                      title: 'Support Tickets',
                      subtitle: 'View your request history',
                      onTap: _showSupportTickets,
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),

            // Legal & Compliance
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _SettingsGroup(
                  title: 'LEGAL & COMPLIANCE',
                  children: [
                    _SettingsTile(
                      icon: Icons.description_outlined,
                      title: 'Terms of Service',
                      onTap: () => InvestorContractModal.show(context),
                    ),
                    _SettingsTile(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      onTap: () => _showInfoDialog('Privacy Policy',
                          'Your privacy is important to us. Funderaa encrypts all sensitive data and never shares your personal information with third parties without your explicit consent.'),
                    ),
                    _SettingsTile(
                      icon: Icons.gavel_rounded,
                      title: 'Risk Disclosures',
                      onTap: () => _showInfoDialog('Risk Disclosures',
                          'Investing in startups involves significant risks, including loss of capital, illiquidity, and lack of dividends. You should only invest an amount you can afford to lose.'),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.md)),

            // Account
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverToBoxAdapter(
                child: _SettingsGroup(
                  title: 'ACCOUNT',
                  children: [
                    _SettingsTile(
                      icon: Icons.logout_rounded,
                      title: 'Log Out',
                      isDestructive: true,
                      onTap: _logout,
                    ),
                    _SettingsTile(
                      icon: Icons.delete_forever_rounded,
                      title: 'Delete Account',
                      isDestructive: true,
                      onTap: () async {
                        final confirmed = await context.showConfirmDialog(
                          title: 'Delete Account',
                          content:
                              'Are you sure you want to permanently delete your account? This action cannot be undone.',
                          confirmText: 'Delete',
                          isDanger: true,
                        );
                        if (!context.mounted) return;
                        if (confirmed == true) {
                          try {
                            await FirebaseAuth.instance.currentUser?.delete();
                            await ref
                                .read(authNotifierProvider.notifier)
                                .logout();
                          } catch (e) {
                            if (context.mounted) {
                              context.showSnackBar(
                                  'Failed to delete account. Please re-login and try again.',
                                  isError: true);
                            }
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
                child: SizedBox(height: bottomNavHeight + AppSizes.lg)),
          ],
        ),
      ),
    );
  }
}

class _ProfileLoadingSkeleton extends StatelessWidget {
  const _ProfileLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomNavHeight = 60 + MediaQuery.of(context).padding.bottom;
    return Container(
      color: AppTheme.background,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSizes.lg,
          topPad + 16,
          AppSizes.lg,
          bottomNavHeight + AppSizes.lg,
        ),
        children: const [
          ShimmerContainer(
              width: double.infinity, height: 180, borderRadius: 28),
          SizedBox(height: 12),
          Text(
            'Loading your profile...',
            style: TextStyle(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          SizedBox(height: 16),
          ShimmerContainer(
              width: double.infinity, height: 70, borderRadius: 20),
          SizedBox(height: 16),
          ShimmerContainer(
              width: double.infinity, height: 240, borderRadius: 20),
          SizedBox(height: 16),
          ShimmerContainer(
              width: double.infinity, height: 56, borderRadius: 18),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  final String userEmail;
  final UserRole role;
  final VerificationStatus verificationStatus;
  final DateTime joinedAt;
  final DateTime updatedAt;
  final String? avatarUrl;
  final bool editing;
  final VoidCallback? onAvatarUpload;
  final bool isAvatarUploading;
  final VoidCallback onEditToggle;

  const _Header({
    required this.userName,
    required this.userEmail,
    required this.role,
    required this.verificationStatus,
    required this.joinedAt,
    required this.updatedAt,
    required this.avatarUrl,
    required this.editing,
    required this.onAvatarUpload,
    required this.isAvatarUploading,
    required this.onEditToggle,
  });

  String _initials() {
    final name = userName.trim();
    if (name.isEmpty) return '?';
    return name
        .split(RegExp(r'\\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = switch (role) {
      UserRole.admin => const Color(0xFF7B2FBE),
      UserRole.entrepreneur => AppTheme.secondary,
      _ => AppTheme.primary,
    };
    final avatar = avatarUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.md),
      padding: EdgeInsets.fromLTRB(
        AppSizes.lg,
        MediaQuery.of(context).padding.top + 16,
        AppSizes.lg,
        16,
      ),
      decoration: BoxDecoration(
        gradient: AppTheme.entryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    backgroundImage: hasAvatar ? NetworkImage(avatar) : null,
                    child: !hasAvatar
                        ? Text(
                            _initials(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          )
                        : null,
                  ),
                  if (onAvatarUpload != null)
                    Positioned(
                      right: -6,
                      bottom: -6,
                      child: Material(
                        color: Colors.black.withOpacity(0.35),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: isAvatarUploading ? null : onAvatarUpload,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: Center(
                              child: isAvatarUploading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Colors.white),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      userEmail,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEditToggle,
                icon: Icon(
                  editing ? Icons.close_rounded : Icons.edit_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                        role == UserRole.admin
                            ? Icons.admin_panel_settings_rounded
                            : role == UserRole.entrepreneur
                                ? Icons.business_center_rounded
                                : Icons.account_balance_wallet_rounded,
                        size: 16,
                        color: Colors.white.withOpacity(0.9)),
                    const SizedBox(width: 8),
                    Text(
                      role.displayName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: verificationStatus == VerificationStatus.verified
                      ? AppTheme.successLight
                      : verificationStatus == VerificationStatus.pending
                          ? AppTheme.primary.withOpacity(0.12)
                          : verificationStatus == VerificationStatus.rejected
                              ? AppTheme.error.withOpacity(0.08)
                              : Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: verificationStatus == VerificationStatus.verified
                          ? AppTheme.success.withOpacity(0.35)
                          : verificationStatus == VerificationStatus.pending
                              ? AppTheme.primary.withOpacity(0.3)
                              : verificationStatus ==
                                      VerificationStatus.rejected
                                  ? AppTheme.error.withOpacity(0.3)
                                  : Colors.white.withOpacity(0.18)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      verificationStatus == VerificationStatus.verified
                          ? Icons.verified_rounded
                          : verificationStatus == VerificationStatus.pending
                              ? Icons.pending_actions_rounded
                              : verificationStatus ==
                                      VerificationStatus.rejected
                                  ? Icons.error_outline_rounded
                                  : Icons.info_outline_rounded,
                      size: 16,
                      color: verificationStatus == VerificationStatus.verified
                          ? AppTheme.success
                          : verificationStatus == VerificationStatus.pending
                              ? AppTheme.primary
                              : verificationStatus ==
                                      VerificationStatus.rejected
                                  ? AppTheme.error
                                  : Colors.white.withOpacity(0.85),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      verificationStatus.displayName,
                      style: TextStyle(
                        color: verificationStatus == VerificationStatus.verified
                            ? AppTheme.success
                            : verificationStatus == VerificationStatus.pending
                                ? AppTheme.primary
                                : verificationStatus ==
                                        VerificationStatus.rejected
                                    ? AppTheme.error
                                    : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.16)),
                ),
                child: Text(
                  'Joined ${AppFormatters.date(joinedAt)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.16)),
                ),
                child: Text(
                  'Updated ${AppFormatters.relativeTime(updatedAt)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // A tiny role accent line for a premium feel.
          Container(
            height: 3,
            width: double.infinity,
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                colors: [
                  roleColor.withOpacity(0.0),
                  roleColor.withOpacity(0.9),
                  roleColor.withOpacity(0.0)
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditingPanel extends StatelessWidget {
  final bool editing;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final bool isSaving;
  final VoidCallback onCancel;
  final Future<void> Function() onSave;

  const _EditingPanel({
    required this.editing,
    required this.formKey,
    required this.nameController,
    required this.isSaving,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Profile Details',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: AppStrings.fullName,
              controller: nameController,
              validator: (v) => Validators.minLength(v, 2, fieldName: 'Name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: AppStrings.cancel,
                    variant: AppButtonVariant.outlined,
                    onPressed: onCancel,
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: AppButton(
                    label: AppStrings.save,
                    isLoading: isSaving,
                    onPressed: () => onSave(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountOverview extends StatelessWidget {
  final UserModel user;
  const _AccountOverview({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account Summary',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _InfoTile(label: 'Full Name', value: user.displayName),
          _Divider(),
          _InfoTile(label: 'Email', value: user.email),
          _Divider(),
          _InfoTile(label: 'Role', value: user.role.displayName),
          _Divider(),
          _InfoTile(
            label: 'Status',
            value: user.isVerified ? 'Verified' : 'Not verified',
          ),
          _Divider(),
          _InfoTile(label: 'User ID', value: user.uid),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 20, color: AppTheme.border);
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  final String? address;
  final String? provider;
  final VoidCallback onTap;

  const _WalletTile({
    required this.address,
    required this.provider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final value =
        (address == null || address!.isEmpty) ? 'Not connected' : address!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const SizedBox(
              width: 120,
              child: Text(
                'Wallet',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                (provider == null || provider!.isEmpty) ? 'Edit' : provider!,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletUpdate {
  final String? address;
  final String? provider;
  final bool remove;

  const _WalletUpdate._({this.address, this.provider, required this.remove});

  const _WalletUpdate.save({required this.address, required this.provider})
      : remove = false;

  const _WalletUpdate.remove()
      : address = null,
        provider = null,
        remove = true;
}

class _RoleSpecific extends StatelessWidget {
  final UserRole role;
  final AsyncValue<List<InvestmentModel>> investmentsAsync;
  final AsyncValue<List<StartupModel>> founderStartupsAsync;
  final AdminState adminState;
  final AsyncValue<List<StartupModel>> pendingAsync;

  const _RoleSpecific({
    required this.role,
    required this.investmentsAsync,
    required this.founderStartupsAsync,
    required this.adminState,
    required this.pendingAsync,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Professional Overview',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (role == UserRole.investor)
          _InvestorProDetails(investmentsAsync: investmentsAsync)
        else if (role == UserRole.entrepreneur)
          _FounderProDetails(founderStartupsAsync: founderStartupsAsync)
        else
          _AdminProDetails(adminState: adminState, pendingAsync: pendingAsync),
      ],
    );
  }
}

class _InvestorProDetails extends StatelessWidget {
  final AsyncValue<List<InvestmentModel>> investmentsAsync;
  const _InvestorProDetails({required this.investmentsAsync});

  @override
  Widget build(BuildContext context) {
    return investmentsAsync.when(
      loading: () => const _SkeletonCard(),
      error: (e, _) => _CardError(message: e.toString()),
      data: (investments) {
        final confirmed = investments
            .where((i) => i.status == InvestmentStatus.confirmed)
            .toList();
        final total = investments.fold<double>(0, (sum, i) => sum + i.amount);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatRow(
              a: _StatItem(
                  label: 'Total Invested',
                  value: AppFormatters.currency(total),
                  icon: Icons.trending_up_rounded,
                  color: AppTheme.primary),
              b: _StatItem(
                  label: 'Investments',
                  value: investments.length.toString(),
                  icon: Icons.account_balance_wallet_outlined,
                  color: AppTheme.secondary),
            ),
            const SizedBox(height: 12),
            _StatRow(
              a: _StatItem(
                  label: 'Confirmed',
                  value: confirmed.length.toString(),
                  icon: Icons.check_circle_outline_rounded,
                  color: AppTheme.success),
              b: _StatItem(
                  label: 'Pending/Other',
                  value: (investments.length - confirmed.length).toString(),
                  icon: Icons.hourglass_empty_rounded,
                  color: AppTheme.warning),
            ),
            const SizedBox(height: 24),
            _PortfolioInsights(investments: investments),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(RouteNames.myInvestments),
                    icon: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text('Detailed Analytics',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(RouteNames.startupList),
                    icon: const Icon(Icons.explore_outlined, size: 16),
                    label: const Text('Explore Startups',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _FounderProDetails extends StatelessWidget {
  final AsyncValue<List<StartupModel>> founderStartupsAsync;
  const _FounderProDetails({required this.founderStartupsAsync});

  @override
  Widget build(BuildContext context) {
    return founderStartupsAsync.when(
      loading: () => const _SkeletonCard(),
      error: (e, _) => _CardError(message: e.toString()),
      data: (startups) {
        final approved =
            startups.where((s) => s.status == StartupStatus.approved).toList();
        final submitted =
            startups.where((s) => s.status == StartupStatus.submitted).toList();
        final conditionallyApproved = startups
            .where((s) => s.status == StartupStatus.conditionallyApproved)
            .toList();
        final rejected =
            startups.where((s) => s.status == StartupStatus.rejected).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatRow(
              a: _StatItem(
                  label: 'Approved',
                  value: approved.length.toString(),
                  icon: Icons.verified_rounded,
                  color: AppTheme.success),
              b: _StatItem(
                  label: 'Submitted',
                  value: submitted.length.toString(),
                  icon: Icons.hourglass_empty_rounded,
                  color: AppTheme.warning),
            ),
            const SizedBox(height: 12),
            _StatRow(
              a: _StatItem(
                  label: 'Conditionals',
                  value: conditionallyApproved.length.toString(),
                  icon: Icons.pending_actions_rounded,
                  color: Colors.orange),
              b: _StatItem(
                  label: 'Rejected',
                  value: rejected.length.toString(),
                  icon: Icons.cancel_outlined,
                  color: AppTheme.error),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(RouteNames.myStartups),
                    icon: const Icon(Icons.business_outlined, size: 16),
                    label: const Text('My Startups',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(RouteNames.createStartup),
                    icon:
                        const Icon(Icons.add_circle_outline_rounded, size: 16),
                    label: const Text('Create Startup',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AdminProDetails extends StatelessWidget {
  final AdminState adminState;
  final AsyncValue<List<StartupModel>> pendingAsync;

  const _AdminProDetails(
      {required this.adminState, required this.pendingAsync});

  @override
  Widget build(BuildContext context) {
    final metrics = adminState.metrics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (metrics == null)
          const _SkeletonCard()
        else
          _StatRow(
            a: _StatItem(
              label: 'Total Users',
              value: metrics['totalUsers']?.toString() ?? '0',
              icon: Icons.people_outline_rounded,
              color: AppTheme.primary,
            ),
            b: _StatItem(
              label: 'Startups',
              value: metrics['totalStartups']?.toString() ?? '0',
              icon: Icons.business_outlined,
              color: const Color(0xFF7B2FBE),
            ),
          ),
        const SizedBox(height: 12),
        if (metrics != null)
          _StatRow(
            a: _StatItem(
              label: 'Total Raised',
              value: AppFormatters.currencyCompact(
                  (metrics['totalRaised'] as num?)?.toDouble() ?? 0),
              icon: Icons.trending_up_rounded,
              color: AppTheme.success,
            ),
            b: _StatItem(
              label: 'Pending',
              value: metrics['pendingStartups']?.toString() ?? '0',
              icon: Icons.hourglass_empty_rounded,
              color: AppTheme.warning,
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'Moderation Queue',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 12),
        pendingAsync.when(
          loading: () => const _EmptyRecent(message: 'Loading queue...'),
          error: (e, _) => _CardError(message: e.toString()),
          data: (list) {
            if (list.isEmpty) {
              return const _EmptyRecent(
                  message: 'All caught up. No pending approvals.');
            }

            return Column(
              children:
                  list.take(5).map((s) => _AdminQueueRow(startup: s)).toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push(RouteNames.adminPanel),
                icon: const Icon(Icons.admin_panel_settings_rounded, size: 16),
                label: const Text('Admin Panel',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push(RouteNames.adminPanel),
                icon: const Icon(Icons.gavel_rounded, size: 16),
                label: const Text('Pending Approvals',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final _StatItem a;
  final _StatItem b;

  const _StatRow({required this.a, required this.b});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _StatCard(item: a)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(item: b)),
      ],
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class _StatCard extends StatelessWidget {
  final _StatItem item;
  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: item.color.withOpacity(0.35)),
                ),
                child: Icon(item.icon, size: 18, color: item.color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.value,
            style: AppTheme.numeric.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvestmentRow extends StatelessWidget {
  final InvestmentModel investment;
  const _InvestmentRow({required this.investment});

  @override
  Widget build(BuildContext context) {
    final logoUrl = investment.startupLogoUrl;
    final statusColor = switch (investment.status) {
      InvestmentStatus.confirmed => AppTheme.success,
      InvestmentStatus.failed => AppTheme.error,
      InvestmentStatus.refunded => AppTheme.warning,
      _ => AppTheme.textMuted,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primary.withOpacity(0.12)),
            ),
            child: logoUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: logoUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const ShimmerContainer(
                          width: 44, height: 44, borderRadius: 14),
                      errorWidget: (context, url, error) => const Icon(
                          Icons.rocket_launch_rounded,
                          color: AppTheme.primary),
                    ),
                  )
                : const Icon(Icons.rocket_launch_rounded,
                    color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  investment.startupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${investment.roundTitle} · ${AppFormatters.relativeTime(investment.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.currencyCompact(investment.amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: AppTheme.numeric.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withOpacity(0.25)),
                  ),
                  child: Text(
                    investment.status.name.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class _StartupRow extends StatelessWidget {
  final StartupModel startup;
  const _StartupRow({required this.startup});

  @override
  Widget build(BuildContext context) {
    final logoUrl = startup.logoUrl;
    final statusColor = switch (startup.status) {
      StartupStatus.approved => AppTheme.success,
      StartupStatus.rejected => AppTheme.error,
      StartupStatus.submitted => AppTheme.warning,
      StartupStatus.conditionallyApproved => Colors.orange,
      StartupStatus.suspended => AppTheme.textMuted,
      _ => AppTheme.textMuted,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.12)),
                ),
                child: logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: CachedNetworkImage(
                          imageUrl: logoUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const ShimmerContainer(
                              width: 44, height: 44, borderRadius: 14),
                          errorWidget: (context, url, error) => const Icon(
                              Icons.rocket_launch_rounded,
                              color: AppTheme.primary),
                        ),
                      )
                    : const Icon(Icons.rocket_launch_rounded,
                        color: AppTheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      startup.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      startup.industry,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withOpacity(0.25)),
                  ),
                  child: Text(
                    startup.status.displayName.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/startups/${startup.id}'),
                  icon: const Icon(Icons.description_outlined, size: 16),
                  label: const Text('View Details'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: (startup.status == StartupStatus.approved ||
                          startup.status == StartupStatus.conditionallyApproved)
                      ? () =>
                          context.push('/startups/${startup.id}/rounds/create')
                      : null,
                  icon: const Icon(Icons.add_circle_rounded, size: 16),
                  label: const Text('Create Round'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminQueueRow extends StatelessWidget {
  final StartupModel startup;
  const _AdminQueueRow({required this.startup});

  @override
  Widget build(BuildContext context) {
    final logoUrl = startup.logoUrl;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.warningLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.warning.withOpacity(0.18)),
            ),
            child: logoUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: logoUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const ShimmerContainer(
                          width: 44, height: 44, borderRadius: 14),
                      errorWidget: (context, url, error) => const Icon(
                          Icons.rocket_launch_rounded,
                          color: AppTheme.warning),
                    ),
                  )
                : const Icon(Icons.rocket_launch_rounded,
                    color: AppTheme.warning),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  startup.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  startup.industry,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/admin/startups/${startup.id}'),
              icon: const Icon(Icons.gavel_rounded, size: 16),
              label: const Text('Review',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.01),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: children.asMap().entries.map((entry) {
              final idx = entry.key;
              final child = entry.value;
              final isLast = idx == children.length - 1;

              if (isLast) return child;

              return Column(
                children: [
                  child,
                  Padding(
                    padding: const EdgeInsets.only(left: 56),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: AppTheme.border.withOpacity(0.5),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool isDestructive;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.trailing,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppTheme.error : AppTheme.textPrimary;
    final iconColor = isDestructive ? AppTheme.error : AppTheme.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDestructive
                      ? AppTheme.errorLight
                      : AppTheme.primaryLight.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ]
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppTheme.textMuted.withOpacity(0.4),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        ShimmerContainer(width: double.infinity, height: 140, borderRadius: 18),
        SizedBox(height: 12),
        ShimmerContainer(width: double.infinity, height: 140, borderRadius: 18),
      ],
    );
  }
}

class _CardError extends StatelessWidget {
  final String message;
  const _CardError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.errorLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.error.withOpacity(0.3)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppTheme.error,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyRecent extends StatelessWidget {
  final String message;
  const _EmptyRecent({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _PortfolioInsights extends ConsumerWidget {
  final List<InvestmentModel> investments;

  const _PortfolioInsights({required this.investments});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startupsAsync = ref.watch(allStartupsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Portfolio Insights',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),

        // Investment Thesis Section
        const _InsightCard(
          title: 'Investment Thesis',
          icon: Icons.lightbulb_outline_rounded,
          child: Text(
            'Focused on early-stage Tech startups with high scalability and social impact. Primarily interested in FinTech, AI, and Sustainable Energy sectors.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Sector Focus Section
        startupsAsync.when(
          data: (allStartups) {
            final sectorMap = <String, int>{};
            for (final inv in investments) {
              final startup = allStartups.firstWhere(
                (s) => s.id == inv.startupId,
                orElse: () => StartupModel(
                    id: '',
                    founderId: '',
                    founderName: '',
                    name: '',
                    description: '',
                    industry: 'Unknown',
                    teamSize: 0,
                    startupNumber: 'FDR-000000',
                    status: StartupStatus.submitted,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now()),
              );
              if (startup.id.isNotEmpty) {
                sectorMap[startup.industry] =
                    (sectorMap[startup.industry] ?? 0) + 1;
              }
            }

            if (sectorMap.isEmpty) {
              return const _InsightCard(
                title: 'Sector Focus',
                icon: Icons.pie_chart_outline_rounded,
                child: Text(
                  'No investment data available to determine sector focus. Scale your portfolio to see insights.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              );
            }

            final sortedSectors = sectorMap.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

            return _InsightCard(
              title: 'Sector Focus',
              icon: Icons.pie_chart_outline_rounded,
              child: Column(
                children: sortedSectors.map((e) {
                  final pct =
                      e.value / (investments.isEmpty ? 1 : investments.length);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              e.key,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              '${(pct * 100).toStringAsFixed(0)}%',
                              style: AppTheme.numeric.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 6,
                            backgroundColor: AppTheme.primaryLight,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.primary),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            );
          },
          loading: () => const ShimmerContainer(
              width: double.infinity, height: 120, borderRadius: 20),
          error: (_, __) => const SizedBox.shrink(),
        ),

        const SizedBox(height: 16),

        // Preferred Stage / Strategy
        const _InsightCard(
          title: 'Investment Preferences',
          icon: Icons.tune_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PreferenceTag(label: 'Seed Stage', icon: Icons.eco_outlined),
              _PreferenceTag(label: 'Series A', icon: Icons.auto_graph_rounded),
              _PreferenceTag(label: 'B2B SaaS', icon: Icons.cloud_outlined),
              _PreferenceTag(
                  label: 'Social Impact', icon: Icons.public_rounded),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _InsightCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _PreferenceTag extends StatelessWidget {
  final String label;
  final IconData icon;

  const _PreferenceTag({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border.withOpacity(0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationCard extends StatelessWidget {
  final VerificationStatus status;

  const _VerificationCard({required this.status});

  @override
  Widget build(BuildContext context) {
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

    final color = switch (status) {
      VerificationStatus.pending => AppTheme.primary,
      VerificationStatus.rejected => AppTheme.error,
      _ => AppTheme.primary,
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  status == VerificationStatus.pending
                      ? Icons.history_rounded
                      : status == VerificationStatus.rejected
                          ? Icons.warning_amber_rounded
                          : Icons.verified_user_outlined,
                  color: color,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: color.withOpacity(0.8),
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (status != VerificationStatus.pending) ...[
            const SizedBox(height: 20),
            AppButton(
              label: status == VerificationStatus.rejected
                  ? 'Retry Verification'
                  : 'Start Verification',
              onPressed: () => context.push(RouteNames.verification),
            ),
          ],
        ],
      ),
    );
  }
}
