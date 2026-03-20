import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/auth_notifier.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/widgets/gradient_button.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  UserRole _selectedRole = UserRole.investor;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _selectRole(UserRole role) {
    debugPrint('=== ROLE SELECTED: ${role.name} ===');
    setState(() => _selectedRole = role);
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    debugPrint('=== REGISTERING WITH ROLE: ${_selectedRole.name} ===');

    setState(() => _isLoading = true);
    try {
      await ref.read(authNotifierProvider.notifier).register(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            displayName: _nameController.text.trim(),
            role: _selectedRole,
          );
      if (mounted) context.go(RouteNames.dashboard);
    } catch (e) {
      if (mounted) {
        context.showSnackBar(
          ref.read(authNotifierProvider).error?.message ??
              'Registration failed',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration:
            const BoxDecoration(gradient: AppTheme.splashGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                    maxWidth: AppSizes.maxFormWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSizes.sm),

                    // Back button
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSizes.lg),

                    // Header
                    const Text(
                      'Create Account',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Join the future of fundraising',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: AppSizes.lg),

                    // Glass form card
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppSizes.radiusXl),
                      child: BackdropFilter(
                        filter:
                            ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          padding: const EdgeInsets.all(AppSizes.xl),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(
                                AppSizes.radiusXl),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.18),
                              width: 1.5,
                            ),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                // Full name
                                _GlassField(
                                  controller: _nameController,
                                  label: AppStrings.fullName,
                                  icon: Icons.person_outline,
                                  validator: (v) => Validators
                                      .minLength(v, 2,
                                          fieldName: 'Name'),
                                  textCapitalization:
                                      TextCapitalization.words,
                                ),
                                const SizedBox(height: AppSizes.md),

                                // Email
                                _GlassField(
                                  controller: _emailController,
                                  label: AppStrings.email,
                                  icon: Icons.email_outlined,
                                  keyboardType:
                                      TextInputType.emailAddress,
                                  validator: Validators.email,
                                ),
                                const SizedBox(height: AppSizes.md),

                                // Password
                                _GlassField(
                                  controller: _passwordController,
                                  label: AppStrings.password,
                                  icon: Icons.lock_outline,
                                  obscureText: _obscurePassword,
                                  validator: Validators.password,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons
                                              .visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.white
                                          .withOpacity(0.6),
                                      size: 20,
                                    ),
                                    onPressed: () => setState(() =>
                                        _obscurePassword =
                                            !_obscurePassword),
                                  ),
                                ),
                                const SizedBox(height: AppSizes.md),

                                // Confirm password
                                _GlassField(
                                  controller: _confirmController,
                                  label: AppStrings.confirmPassword,
                                  icon: Icons.lock_outline,
                                  obscureText: _obscureConfirm,
                                  validator: (v) =>
                                      Validators.confirmPassword(
                                          v,
                                          _passwordController.text),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureConfirm
                                          ? Icons
                                              .visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.white
                                          .withOpacity(0.6),
                                      size: 20,
                                    ),
                                    onPressed: () => setState(() =>
                                        _obscureConfirm =
                                            !_obscureConfirm),
                                  ),
                                ),

                                const SizedBox(height: AppSizes.lg),

                                // Role selector
                                Text(
                                  'I want to...',
                                  style: TextStyle(
                                    color:
                                        Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // Role options
                                Container(
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withOpacity(0.06),
                                    borderRadius:
                                        BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.white
                                          .withOpacity(0.12),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      // Investor row
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () => _selectRole(
                                              UserRole.investor),
                                          borderRadius:
                                              const BorderRadius
                                                  .vertical(
                                                      top: Radius
                                                          .circular(
                                                              14)),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 200),
                                            padding:
                                                const EdgeInsets.all(
                                                    14),
                                            decoration: BoxDecoration(
                                              color: _selectedRole ==
                                                      UserRole.investor
                                                  ? const Color(
                                                          0xFF00C896)
                                                      .withOpacity(
                                                          0.18)
                                                  : Colors.transparent,
                                              borderRadius:
                                                  const BorderRadius
                                                      .vertical(
                                                          top: Radius
                                                              .circular(
                                                                  14)),
                                            ),
                                            child: Row(
                                              children: [
                                                AnimatedContainer(
                                                  duration:
                                                      const Duration(
                                                          milliseconds:
                                                              200),
                                                  width: 40,
                                                  height: 40,
                                                  decoration:
                                                      BoxDecoration(
                                                    gradient: _selectedRole ==
                                                            UserRole
                                                                .investor
                                                        ? AppTheme.greenGradient
                                                        : null,
                                                    color: _selectedRole !=
                                                            UserRole
                                                                .investor
                                                        ? Colors.white
                                                            .withOpacity(
                                                                0.1)
                                                        : null,
                                                    shape:
                                                        BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons
                                                        .trending_up_rounded,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(
                                                    width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Text(
                                                        'Invest in startups',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .white,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w700,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Browse and fund companies',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .white
                                                              .withOpacity(
                                                                  0.5),
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Icon(
                                                  _selectedRole ==
                                                          UserRole
                                                              .investor
                                                      ? Icons
                                                          .radio_button_checked
                                                      : Icons
                                                          .radio_button_unchecked,
                                                  color: _selectedRole ==
                                                          UserRole
                                                              .investor
                                                      ? const Color(
                                                          0xFF00C896)
                                                      : Colors.white30,
                                                  size: 22,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),

                                      Divider(
                                        height: 1,
                                        color:
                                            Colors.white.withOpacity(
                                                0.1),
                                      ),

                                      // Founder row
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () => _selectRole(
                                              UserRole.entrepreneur),
                                          borderRadius:
                                              const BorderRadius
                                                  .vertical(
                                                      bottom: Radius
                                                          .circular(
                                                              14)),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 200),
                                            padding:
                                                const EdgeInsets.all(
                                                    14),
                                            decoration: BoxDecoration(
                                              color: _selectedRole ==
                                                      UserRole
                                                          .entrepreneur
                                                  ? AppTheme.primary
                                                      .withOpacity(0.18)
                                                  : Colors.transparent,
                                              borderRadius:
                                                  const BorderRadius
                                                      .vertical(
                                                          bottom: Radius
                                                              .circular(
                                                                  14)),
                                            ),
                                            child: Row(
                                              children: [
                                                AnimatedContainer(
                                                  duration:
                                                      const Duration(
                                                          milliseconds:
                                                              200),
                                                  width: 40,
                                                  height: 40,
                                                  decoration:
                                                      BoxDecoration(
                                                    gradient: _selectedRole ==
                                                            UserRole
                                                                .entrepreneur
                                                        ? AppTheme
                                                            .primaryGradient
                                                        : null,
                                                    color: _selectedRole !=
                                                            UserRole
                                                                .entrepreneur
                                                        ? Colors.white
                                                            .withOpacity(
                                                                0.1)
                                                        : null,
                                                    shape:
                                                        BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons
                                                        .rocket_launch_rounded,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(
                                                    width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Text(
                                                        'Raise capital for startup',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .white,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w700,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Create profile and attract investors',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .white
                                                              .withOpacity(
                                                                  0.5),
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Icon(
                                                  _selectedRole ==
                                                          UserRole
                                                              .entrepreneur
                                                      ? Icons
                                                          .radio_button_checked
                                                      : Icons
                                                          .radio_button_unchecked,
                                                  color: _selectedRole ==
                                                          UserRole
                                                              .entrepreneur
                                                      ? AppTheme
                                                          .primary
                                                      : Colors.white30,
                                                  size: 22,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Selected role indicator
                                const SizedBox(height: 10),
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 5),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withOpacity(0.08),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _selectedRole ==
                                              UserRole.entrepreneur
                                          ? '✅ Registering as Founder'
                                          : '✅ Registering as Investor',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: AppSizes.xl),

                                // Register button
                                GradientButton(
                                  label: AppStrings.register,
                                  onPressed: _register,
                                  isLoading: _isLoading,
                                  gradient: AppTheme.primaryGradient,
                                  icon: Icons.person_add_rounded,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSizes.lg),

                    // Login link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppStrings.alreadyHaveAccount,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.65),
                            fontSize: 13,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.pop(),
                          child: const Text(
                            AppStrings.login,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSizes.xl),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Glass text field ──────────────────────────────────────────

class _GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;
  final TextCapitalization textCapitalization;

  const _GlassField({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.suffixIcon,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      textCapitalization: textCapitalization,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 13),
        prefixIcon: Icon(icon,
            color: Colors.white.withOpacity(0.65), size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide:
              const BorderSide(color: Colors.white, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide: const BorderSide(color: AppTheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide:
              const BorderSide(color: AppTheme.error, width: 1.5),
        ),
        errorStyle: const TextStyle(color: AppTheme.error, fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
      ),
    );
  }
}