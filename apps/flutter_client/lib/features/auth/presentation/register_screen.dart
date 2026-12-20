import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/funderaa_colors.dart';
import '../../../../core/theme/funderaa_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../domain/auth_notifier.dart';
import 'email_verification_sheet.dart';
import 'widgets/auth_backdrop.dart';
import 'widgets/auth_form_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.investor;
  bool _acceptedTerms = false;
  bool _termsError = false;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      setState(() {
        _termsError = true;
        _error = 'Please accept the Terms of Service and Privacy Policy to continue.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _termsError = false;
    });
    try {
      await ref.read(authNotifierProvider.notifier).register(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            displayName: _nameController.text.trim(),
            role: _selectedRole,
          );
      if (!mounted) return;
      await showEmailVerificationSheet(
        context,
        email: _emailController.text.trim(),
      );
      if (mounted) context.go(RouteNames.dashboard);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = ref.read(authNotifierProvider).error?.message ??
              'Registration failed. Check your details and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _google() async {
    if (_isGoogleLoading || _isLoading) return;
    if (!_acceptedTerms) {
      setState(() {
        _termsError = true;
        _error = 'Please accept the Terms of Service and Privacy Policy to continue.';
      });
      return;
    }
    setState(() {
      _isGoogleLoading = true;
      _error = null;
    });
    try {
      await ref
          .read(authNotifierProvider.notifier)
          .signInWithGoogle(role: _selectedRole);
      if (mounted) context.go(RouteNames.dashboard);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = ref.read(authNotifierProvider).error?.message ??
              'Google sign-up is unavailable in this build.';
        });
      }
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  void _showTerms() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms & Privacy'),
        content: Text(
          'By creating a Funderaa account you agree to provide accurate information, '
          'use the platform lawfully, and understand that startup investments carry risk. '
          'Safepay payments settle into escrow only after server-side verification.',
          style: FunderaaTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FunderaaColors.canvasPearl,
      body: AuthBackdrop(
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(RouteNames.login);
                                }
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: FunderaaColors.mutedLabel,
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                              ),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: Text(
                                'Back',
                                style: FunderaaTypography.caption.copyWith(
                                  color: FunderaaColors.mutedLabel,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            GlassCard(
                              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Create Account', style: FunderaaTypography.h1),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Join Funderaa as an investor or founder and track every rupee with clarity.',
                                      style: FunderaaTypography.body.copyWith(fontSize: 13.5),
                                    ),
                                    const SizedBox(height: 18),
                                    _RoleToggle(
                                      selected: _selectedRole,
                                      onChanged: (role) => setState(() => _selectedRole = role),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 14),
                                      AuthErrorBanner(message: _error!),
                                    ],
                                    const SizedBox(height: 16),
                                    AuthTextField(
                                      controller: _nameController,
                                      label: 'Full Name',
                                      icon: Icons.person_outline_rounded,
                                      textCapitalization: TextCapitalization.words,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [AutofillHints.name],
                                      validator: (v) =>
                                          Validators.minLength(v, 2, fieldName: 'Name'),
                                    ),
                                    const SizedBox(height: 12),
                                    AuthTextField(
                                      controller: _emailController,
                                      label: 'Email Address',
                                      icon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [AutofillHints.email],
                                      validator: Validators.email,
                                    ),
                                    const SizedBox(height: 12),
                                    AuthTextField(
                                      controller: _passwordController,
                                      label: 'Password',
                                      icon: Icons.lock_outline_rounded,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [AutofillHints.newPassword],
                                      validator: Validators.password,
                                      onFieldSubmitted: (_) => _register(),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () => setState(
                                          () => _obscurePassword = !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 19,
                                          color: FunderaaColors.mutedLabel,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _TermsRow(
                                      value: _acceptedTerms,
                                      hasError: _termsError,
                                      onChanged: (v) => setState(() {
                                        _acceptedTerms = v;
                                        _termsError = false;
                                        if (v) _error = null;
                                      }),
                                      onShowTerms: _showTerms,
                                    ),
                                    const SizedBox(height: 18),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: ElevatedButton(
                                        onPressed: _isLoading ? null : _register,
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Text('Create Account & Verify Email'),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    const _RegisterDivider(),
                                    const SizedBox(height: 14),
                                    GoogleAuthButton(
                                      onPressed: _google,
                                      loading: _isGoogleLoading,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Already have an account?',
                                  style: FunderaaTypography.caption.copyWith(fontSize: 13),
                                ),
                                TextButton(
                                  onPressed: () => context.go(RouteNames.login),
                                  child: const Text('Sign In'),
                                ),
                              ],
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
        ),
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.selected, required this.onChanged});

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.50),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FunderaaColors.subtleBorder),
      ),
      child: Row(
        children: [
          _segment(context, 'Investor', UserRole.investor, Icons.trending_up_rounded),
          _segment(context, 'Founder', UserRole.entrepreneur, Icons.rocket_launch_outlined),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, String label, UserRole role, IconData icon) {
    final active = selected == role;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: InkWell(
          onTap: () => onChanged(role),
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 42,
            decoration: BoxDecoration(
              color: active ? FunderaaColors.obsidianCharcoal : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: active ? Colors.white : FunderaaColors.slateBody,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: FunderaaTypography.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : FunderaaColors.slateBody,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TermsRow extends StatelessWidget {
  const _TermsRow({
    required this.value,
    required this.hasError,
    required this.onChanged,
    required this.onShowTerms,
  });

  final bool value;
  final bool hasError;
  final ValueChanged<bool> onChanged;
  final VoidCallback onShowTerms;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 30,
          height: 34,
          child: Checkbox(
            value: value,
            onChanged: (v) => onChanged(v ?? false),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            side: BorderSide(
              color: hasError
                  ? FunderaaColors.dangerRed
                  : FunderaaColors.obsidianCharcoal.withValues(alpha: 0.30),
            ),
            activeColor: FunderaaColors.obsidianCharcoal,
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'I agree to the ',
                  style: FunderaaTypography.caption.copyWith(fontSize: 12.4),
                ),
                GestureDetector(
                  onTap: onShowTerms,
                  child: Text(
                    'Terms & Privacy Policy',
                    style: FunderaaTypography.caption.copyWith(
                      fontSize: 12.4,
                      color: FunderaaColors.obsidianCharcoal,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RegisterDivider extends StatelessWidget {
  const _RegisterDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: FunderaaColors.obsidianCharcoal.withValues(alpha: 0.10),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or',
            style: FunderaaTypography.caption.copyWith(fontSize: 12),
          ),
        ),
        Expanded(
          child: Divider(
            color: FunderaaColors.obsidianCharcoal.withValues(alpha: 0.10),
          ),
        ),
      ],
    );
  }
}
