import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/profile_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authNotifierProvider).user;
    _nameController = TextEditingController(text: user?.displayName ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    try {
      await ref.read(profileNotifierProvider.notifier).updateProfile(
            displayName: _nameController.text.trim(),
            updateWallet: false,
          );
      if (mounted) {
        context.showSnackBar('Profile updated successfully!');
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Update failed: ${e.toString()}', isError: true);
      }
    }
  }

  Future<void> _showEditProfileDialog() async {
    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    _nameController.text = user.displayName;

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Profile',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                label: AppStrings.fullName,
                controller: _nameController,
                validator: (v) => Validators.minLength(v, 2, fieldName: 'Name'),
                textCapitalization: TextCapitalization.words,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          AppButton(
            label: 'Save',
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            variant: AppButtonVariant.primary,
          ),
        ],
      ),
    );

    if (shouldSave == true) {
      await _saveProfile();
    }
  }

  void _showComingSoon(String feature) {
    context.showSnackBar('$feature is coming soon!', isError: false);
  }

  Future<void> _logout() async {
    final confirmed = await context.showConfirmDialog(
      title: AppStrings.logout,
      content: 'Are you sure you want to log out?',
      confirmText: AppStrings.logout,
      isDanger: true,
    );
    if (confirmed == true && mounted) {
      await ref.read(authNotifierProvider.notifier).logout();
      if (!mounted) return;
      context.go(RouteNames.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;

    if (user == null) return const SizedBox.shrink();

    final isFounder = user.role.name == 'entrepreneur';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: false,
        elevation: 0,
        backgroundColor: AppTheme.background,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppTheme.entryGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppTheme.softShadow,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    backgroundImage: user.photoUrl != null
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: user.photoUrl == null
                        ? Text(
                            user.displayName.isNotEmpty
                                ? user.displayName[0].toUpperCase()
                                : '?',
                            style: AppTextStyles.heading2
                                .copyWith(color: Colors.white),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            user.role.displayName.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    onPressed: _showEditProfileDialog,
                    tooltip: 'Edit Profile',
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSizes.xl),

            // Role Specific Settings
            if (isFounder)
              _SettingsGroup(
                title: 'COMPANY SETTINGS',
                children: [
                  _SettingsTile(
                    icon: Icons.business_outlined,
                    title: 'Legal Information',
                    subtitle: 'Manage business registration and tax IDs',
                    onTap: () => _showComingSoon('Legal Information'),
                  ),
                  const _Divider(),
                  _SettingsTile(
                    icon: Icons.account_balance_outlined,
                    title: 'Bank Accounts',
                    subtitle: 'Manage payout methods and escrow accounts',
                    onTap: () => _showComingSoon('Bank Accounts'),
                  ),
                  const _Divider(),
                  _SettingsTile(
                    icon: Icons.rocket_launch_outlined,
                    title: 'My Startups',
                    onTap: () => context.push(RouteNames.myStartups),
                  ),
                ],
              )
            else
              _SettingsGroup(
                title: 'INVESTMENT SETTINGS',
                children: [
                  _SettingsTile(
                    icon: Icons.trending_up_rounded,
                    title: 'Investment Preferences',
                    subtitle: 'Preferred industries and risk appetite',
                    onTap: () => _showComingSoon('Investment Preferences'),
                  ),
                  const _Divider(),
                  _SettingsTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Tax Information',
                    subtitle: 'Download K-1s and tax documents',
                    onTap: () => _showComingSoon('Tax Information'),
                  ),
                ],
              ),

            const SizedBox(height: AppSizes.lg),

            // Account & Security
            _SettingsGroup(
              title: 'SECURITY & PREFERENCES',
              children: [
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Change Password',
                  onTap: () => _showComingSoon('Change Password'),
                ),
                const _Divider(),
                _SettingsTile(
                  icon: Icons.security_rounded,
                  title: 'Two-Factor Authentication',
                  subtitle: 'Secure sign-in is coming soon',
                  trailing: const _ComingSoonBadge(),
                  onTap: () => _showComingSoon('Two-Factor Authentication'),
                ),
                const _Divider(),
                _SettingsTile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Push Notifications',
                  subtitle: 'Alerts are coming soon',
                  trailing: const _ComingSoonBadge(),
                  onTap: () => _showComingSoon('Push Notifications'),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.lg),

            // Support
            _SettingsGroup(
              title: 'SUPPORT & ABOUT',
              children: [
                _SettingsTile(
                  icon: Icons.help_outline_rounded,
                  title: 'Help Center',
                  onTap: () => _showComingSoon('Help Center'),
                ),
                const _Divider(),
                _SettingsTile(
                  icon: Icons.description_outlined,
                  title: 'Terms of Service',
                  onTap: () => _showComingSoon('Terms of Service'),
                ),
                const _Divider(),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => _showComingSoon('Privacy Policy'),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.xl),

            // Danger Zone
            _SettingsGroup(
              title: 'ACCOUNT',
              children: [
                _SettingsTile(
                  icon: Icons.logout_rounded,
                  title: 'Log Out',
                  isDestructive: true,
                  onTap: _logout,
                ),
                const _Divider(),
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
                    if (confirmed == true) {
                      _showComingSoon('Account deletion');
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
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
            border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: children,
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
        borderRadius:
            BorderRadius.circular(20), // Prevents sharp corners on press
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDestructive
                      ? AppTheme.errorLight
                      : AppTheme.primaryLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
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
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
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
                  color: AppTheme.textMuted.withValues(alpha: 0.5),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComingSoonBadge extends StatelessWidget {
  const _ComingSoonBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Coming soon',
        style: TextStyle(
          color: AppTheme.primary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56), // Align with text
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppTheme.border.withValues(alpha: 0.5),
      ),
    );
  }
}
