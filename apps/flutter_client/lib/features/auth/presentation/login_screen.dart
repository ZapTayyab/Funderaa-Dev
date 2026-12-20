import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/funderaa_colors.dart';
import '../../../../core/theme/funderaa_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../domain/auth_notifier.dart';
import 'widgets/auth_backdrop.dart';
import 'widgets/auth_form_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(kIsWeb ? RouteNames.landing : RouteNames.onboarding);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await ref.read(authNotifierProvider.notifier).login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (mounted) context.go(RouteNames.dashboard);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = ref.read(authNotifierProvider).error?.message ??
              'Unable to sign in. Check your details and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _google() async {
    if (_isGoogleLoading || _isLoading) return;
    setState(() {
      _isGoogleLoading = true;
      _error = null;
    });
    try {
      await ref.read(authNotifierProvider.notifier).signInWithGoogle();
      if (mounted) context.go(RouteNames.dashboard);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = ref.read(authNotifierProvider).error?.message ??
              'Google sign-in is unavailable in this build.';
        });
      }
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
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
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 36,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextButton.icon(
                              onPressed: _back,
                              style: TextButton.styleFrom(
                                foregroundColor: FunderaaColors.mutedLabel,
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                              ),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: Text(
                                kIsWeb ? 'Home' : 'Back',
                                style: FunderaaTypography.caption.copyWith(
                                  color: FunderaaColors.mutedLabel,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            GlassCard(
                              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Welcome back', style: FunderaaTypography.h1),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Sign in to your Funderaa dual-ledger investment portal',
                                      style: FunderaaTypography.body.copyWith(fontSize: 13.5),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 16),
                                      AuthErrorBanner(message: _error!),
                                    ],
                                    const SizedBox(height: 20),
                                    AuthTextField(
                                      controller: _emailController,
                                      label: 'Email Address',
                                      icon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [AutofillHints.email],
                                      validator: Validators.email,
                                    ),
                                    const SizedBox(height: 13),
                                    AuthTextField(
                                      controller: _passwordController,
                                      label: 'Password',
                                      icon: Icons.lock_outline_rounded,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [AutofillHints.password],
                                      validator: (v) =>
                                          Validators.required(v, fieldName: 'Password'),
                                      onFieldSubmitted: (_) => _login(),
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
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () =>
                                            context.push(RouteNames.forgotPassword),
                                        child: const Text('Forgot Password?'),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: ElevatedButton(
                                        onPressed: _isLoading ? null : _login,
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Text('Sign In'),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    const _OrDivider(),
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
                                  "Don't have an account?",
                                  style: FunderaaTypography.caption.copyWith(fontSize: 13),
                                ),
                                TextButton(
                                  onPressed: () => context.push(RouteNames.register),
                                  child: const Text('Create Account'),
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

class _OrDivider extends StatelessWidget {
  const _OrDivider();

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
            style: FunderaaTypography.caption.copyWith(
              color: FunderaaColors.mutedLabel,
              fontSize: 12,
            ),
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
