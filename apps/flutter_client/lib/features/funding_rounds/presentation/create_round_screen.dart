import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../domain/round_notifier.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/startup_model.dart';
import './widgets/simulator_widget.dart';

class CreateRoundScreen extends ConsumerStatefulWidget {
  final String startupId;
  const CreateRoundScreen({super.key, required this.startupId});

  @override
  ConsumerState<CreateRoundScreen> createState() => _CreateRoundScreenState();
}

class _CreateRoundScreenState extends ConsumerState<CreateRoundScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _pitchController = TextEditingController();
  final _targetController = TextEditingController();
  final _otherPurposeController = TextEditingController();

  DateTime? _deadline;

  // Stepper phase: 0 = Goal, 1 = Details, 2 = Terms, 3 = Review
  int _phase = 0;
  int _previousPhase = 0;

  double _targetAmount = 0;
  double _minInvestment = 50000;
  bool _termsAccepted = false;
  bool _founderContractAccepted = false;

  // UI-only fields to match the "wow factor" without changing backend payload
  final Set<String> _purposeSelected = {};

  PlatformFile? _pitchDeckFile;

  static const double _currentValuation = 4000000; // For dilution estimate UI

  double get _estimatedDilutionPct {
    if (_currentValuation <= 0) return 0;
    return (_targetAmount / _currentValuation * 100).clamp(0, 100);
  }

  @override
  void initState() {
    super.initState();
    _targetController.text = '0';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _pitchController.dispose();
    _targetController.dispose();
    _otherPurposeController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 28)),
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _pickPitchDeck() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'ppt',
        'pptx',
        'doc',
        'docx',
      ],
    );

    if (result == null || result.files.isEmpty) return;
    setState(() {
      _pitchDeckFile = result.files.first;
    });
  }

  void _setPhase(int next) {
    if (next == _phase) return;
    setState(() {
      _previousPhase = _phase;
      _phase = next;
    });
  }

  bool _validateGoal() {
    if (_targetAmount <= 0) {
      context.showSnackBar('Please set a valid funding goal.', isError: true);
      return false;
    }
    if (_deadline == null) {
      context.showSnackBar('Please select a deadline.', isError: true);
      return false;
    }
    return true;
  }

  bool _validateDetails() {
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return false;
    if (_titleController.text.trim().length < 3) {
      context.showSnackBar('Round title looks too short.', isError: true);
      return false;
    }

    // Funding Purpose - "Other" requires a manual entry.
    if (_purposeSelected.contains('Other')) {
      final other = _otherPurposeController.text.trim();
      if (other.isEmpty) {
        context.showSnackBar(
          'Please write your “Other” funding purpose to continue.',
          isError: true,
        );
        return false;
      }
    }

    return true;
  }

  bool _validateTerms() {
    if (_minInvestment < 0) {
      context.showSnackBar('Please set a valid minimum investment.', isError: true);
      return false;
    }
    if (!_termsAccepted) {
      context.showSnackBar('Please accept the investment terms to continue.', isError: true);
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_validateGoal()) return;
    if (!_validateDetails()) return;
    if (!_validateTerms()) return;
    if (_deadline == null) {
      context.showSnackBar('Please select a deadline', isError: true);
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    try {
      await ref.read(roundFormNotifierProvider.notifier).createRound({
        'startupId': widget.startupId,
        'title': _titleController.text.trim(),
        'targetAmount': _targetAmount,
        'minInvestment': _minInvestment,
        'deadline': _deadline!.toIso8601String(),
      });
      if (mounted) {
        context.showSnackBar('Funding round created!');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar(
          ref.read(roundFormNotifierProvider).error ??
              'Failed to create round',
          isError: true,
        );
      }
    }
  }

  double _clampDouble(double v, double min, double max) => v.clamp(min, max);

  void _onNext() {
    const lastPhase = 3;
    if (_phase == 0) {
      if (!_validateGoal()) return;
      _setPhase(1);
      return;
    }
    if (_phase == 1) {
      if (!_validateDetails()) return;
      _setPhase(2);
      return;
    }
    if (_phase == 2) {
      if (!_validateTerms()) return;
      _setPhase(3);
      return;
    }
    if (_phase == lastPhase) {
      if (!_founderContractAccepted) {
        context.showSnackBar('Please agree to the platform commission terms to continue.', isError: true);
        return;
      }
      _submit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(roundFormNotifierProvider);
    final startupAsync = ref.watch(startupDetailProvider(widget.startupId));
    final isSpecialCategory = startupAsync.valueOrNull?.isSpecialCategory ?? false;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxFormWidth),
            child: Column(
              children: [
                _WizardTopBar(
                  phase: _phase,
                  onBack: () {
                    if (_phase > 0) {
                      _setPhase(_phase - 1);
                      return;
                    }
                    context.pop();
                  },
                ),
                const SizedBox(height: 14),

                Form(
                  key: _formKey,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) {
                      final forward = _phase >= _previousPhase;
                      final begin = forward ? const Offset(0.06, 0) : const Offset(-0.06, 0);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(begin: begin, end: Offset.zero)
                              .animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _phase == 0
                        ? _GoalPhase(
                            key: const ValueKey('phase_goal'),
                            targetAmount: _targetAmount,
                            targetController: _targetController,
                            estimatedDilutionPct: _estimatedDilutionPct,
                            deadline: _deadline,
                            startup: startupAsync.valueOrNull,
                            onTargetChanged: (v) {
                              final clamped = _clampDouble(v, 0, 2000000);
                              setState(() {
                                _targetAmount = clamped;
                                _targetController.text =
                                    clamped.toStringAsFixed(0);
                              });
                            },
                            onTargetTextChanged: (text) {
                              final n = double.tryParse(text.trim()) ?? 0;
                              setState(() {
                                _targetAmount = _clampDouble(n, 0, 2000000);
                              });
                            },
                            onPickDeadline: _pickDeadline,
                          )
                        : _phase == 1
                            ? _DetailsPhase(
                                key: const ValueKey('phase_details'),
                                titleController: _titleController,
                                pitchController: _pitchController,
                                selectedPurposes: _purposeSelected,
                                onTogglePurpose: (p) {
                                  setState(() {
                                    if (_purposeSelected.contains(p)) {
                                      _purposeSelected.remove(p);
                                    } else {
                                      _purposeSelected.add(p);
                                    }
                                  });
                                },
                                otherPurposeController: _otherPurposeController,
                                pitchDeckFile: _pitchDeckFile,
                                onPickPitchDeck: _pickPitchDeck,
                              )
                            : _phase == 2
                                ? _TermsPhase(
                                    key: const ValueKey('phase_terms'),
                                    minInvestment: _minInvestment,
                                    termsAccepted: _termsAccepted,
                                    onMinChanged: (v) =>
                                        setState(() => _minInvestment = _clampDouble(v, 0, 250000)),
                                    onTermsAcceptedChanged: (v) =>
                                        setState(() => _termsAccepted = v),
                                  )
                                : _ReviewPhase(
                                    key: const ValueKey('phase_review'),
                                    title: _titleController.text.trim(),
                                    targetAmount: _targetAmount,
                                    minInvestment: _minInvestment,
                                    deadline: _deadline,
                                    estimatedDilutionPct: _estimatedDilutionPct,
                                    purposeSelected: _purposeSelected,
                                    otherPurposeText:
                                        _otherPurposeController.text.trim(),
                                    pitch: _pitchController.text.trim(),
                                    pitchDeckFileName:
                                        _pitchDeckFile?.name ?? '',
                                    founderContractAccepted: _founderContractAccepted,
                                    isSpecialCategory: isSpecialCategory,
                                    onFounderContractAcceptedChanged: (v) =>
                                        setState(() => _founderContractAccepted = v),
                                    onEditGoal: () => _setPhase(0),
                                    onEditDetails: () => _setPhase(1),
                                    onEditTerms: () => _setPhase(2),
                                  ),
                  ),
                ),

                const SizedBox(height: 18),

                // Footer / primary action
                AppButton(
                  label: _phase < 2
                      ? 'Next'
                      : _phase == 2
                          ? 'Review'
                          : 'Create Round',
                  onPressed: state.isSubmitting ? null : _onNext,
                  isLoading: state.isSubmitting,
                ),

                const SizedBox(height: 10),

                TextButton(
                  onPressed: () {
                    context.showSnackBar('Saved for later.', isError: false);
                  },
                  child: const Text(
                    'Save for later',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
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

class _WizardTopBar extends StatelessWidget {
  final int phase;
  final VoidCallback onBack;

  const _WizardTopBar({
    required this.phase,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final stepText = 'Step ${phase + 1} of 4';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: onBack,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Raise Capital',
                    style: AppTextStyles.heading4.copyWith(height: 1.2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stepText,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _PhaseStepper(phase: phase),
        const SizedBox(height: 8),
        _PhaseLabelsRow(phase: phase),
      ],
    );
  }
}

class _PhaseStepper extends StatelessWidget {
  final int phase;
  const _PhaseStepper({required this.phase});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _stepDot(0, phase == 0, phase > 0),
        const SizedBox(width: 10),
        Expanded(
          child: _stepLine(0, phase),
        ),
        const SizedBox(width: 10),
        _stepDot(1, phase == 1, phase > 1),
        const SizedBox(width: 10),
        Expanded(
          child: _stepLine(1, phase),
        ),
        const SizedBox(width: 10),
        _stepDot(2, phase == 2, phase > 2),
        const SizedBox(width: 10),
        Expanded(
          child: _stepLine(2, phase),
        ),
        const SizedBox(width: 10),
        _stepDot(3, phase == 3, phase > 3),
      ],
    );
  }

  Widget _stepDot(int index, bool active, bool done) {
    final color = done ? AppTheme.primary : (active ? AppTheme.primary : AppTheme.borderStrong);
    final bg = done ? AppTheme.primaryLight : (active ? AppTheme.primaryLight : AppTheme.surfaceVariant);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: color, width: 2),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: done
              ? const Icon(Icons.check_rounded, size: 14, color: AppTheme.primary)
              : active
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.primary,
                      ),
                    )
                  : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _stepLine(int segIndex, int phase) {
    final done = phase > segIndex;
    return Container(
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: done ? AppTheme.primary : AppTheme.border.withValues(alpha: 0.5),
      ),
    );
  }
}

class _PhaseLabelsRow extends StatelessWidget {
  final int phase;
  const _PhaseLabelsRow({required this.phase});

  @override
  Widget build(BuildContext context) {
    TextStyle labelStyle(bool active, bool done) {
      final color = done
          ? AppTheme.primary
          : (active ? AppTheme.primary : AppTheme.textMuted);
      return TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: color,
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _phaseLabel('Goal', 0, labelStyle(phase == 0, phase > 0)),
        _phaseLabel('Details', 1, labelStyle(phase == 1, phase > 1)),
        _phaseLabel('Terms', 2, labelStyle(phase == 2, phase > 2)),
        _phaseLabel('Review', 3, labelStyle(phase == 3, phase > 3)),
      ],
    );
  }

  Widget _phaseLabel(String text, int index, TextStyle style) {
    return Text(text, style: style);
  }
}

class _GoalPhase extends StatelessWidget {
  final double targetAmount;
  final TextEditingController targetController;
  final double estimatedDilutionPct;
  final DateTime? deadline;
  final StartupModel? startup;
  final ValueChanged<double> onTargetChanged;
  final ValueChanged<String> onTargetTextChanged;
  final VoidCallback onPickDeadline;

  const _GoalPhase({
    super.key,
    required this.targetAmount,
    required this.targetController,
    required this.estimatedDilutionPct,
    required this.deadline,
    this.startup,
    required this.onTargetChanged,
    required this.onTargetTextChanged,
    required this.onPickDeadline,
  });

  @override
  Widget build(BuildContext context) {
    const min = 0.0;
    const max = 2000000.0;

    return Container(
      key: key,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What is your funding goal?',
            style: AppTextStyles.heading2.copyWith(fontSize: 24, height: 1.15),
          ),
          const SizedBox(height: 14),
          _PillAmount(
            amount: targetAmount,
            icon: Icons.monetization_on_rounded,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: targetController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: false),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(r'^\d*$'),
              ),
            ],
            decoration: InputDecoration(
              hintText: '0',
              filled: true,
              fillColor: AppTheme.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: AppTheme.border.withValues(alpha: 0.8)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: AppTheme.border.withValues(alpha: 0.8)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.primary, width: 2),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
            onChanged: onTargetTextChanged,
          ),
          const SizedBox(height: 18),

          Text(
            'Drag the slider',
            style: AppTextStyles.bodySmall.copyWith(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 8),

          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
              activeTrackColor: AppTheme.primary,
              inactiveTrackColor: AppTheme.border.withValues(alpha: 0.35),
              thumbColor: AppTheme.primary,
            ),
            child: Slider(
              value: targetAmount,
              min: min,
              max: max,
              onChanged: onTargetChanged,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppFormatters.currencyCompact(min),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                AppFormatters.currencyCompact(max),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Text(
            'Estimated Equity to Dilute: ${estimatedDilutionPct.toStringAsFixed(1)}%',
            style: AppTextStyles.body.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),

          if (startup != null) ...[
            const SizedBox(height: 16),
            SimulatorWidget(
              targetAmount: targetAmount,
              equityPercentage: estimatedDilutionPct,
              industry: startup!.industry,
              currentRevenue: startup!.monthlyRevenue ?? '',
              teamSize: startup!.teamSize,
            ),
          ],

          const SizedBox(height: 16),
          const _InfoBox(
            title: 'Funding Insights',
            items: [
              (
                text: 'Connect with VCs & Angels for small business growth.',
                icon: Icons.people_alt_outlined,
              ),
              (
                text: 'Transparent terms and milestone-based funding.',
                icon: Icons.account_balance_wallet_outlined,
              ),
            ],
          ),

          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text(AppStrings.deadline),
            subtitle: Text(
              deadline != null ? AppFormatters.date(deadline!) : 'Tap to select',
              style: TextStyle(
                color: deadline != null ? null : Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: onPickDeadline,
            trailing: const Icon(Icons.chevron_right_rounded),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              side: const BorderSide(color: AppTheme.border),
            ),
            tileColor: AppTheme.surfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _PillAmount extends StatelessWidget {
  final double amount;
  final IconData icon;
  const _PillAmount({
    required this.amount,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.10),
            AppTheme.primary.withValues(alpha: 0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Text(
            AppFormatters.currency(amount),
            style: AppTextStyles.amount.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final List<({String text, IconData icon})> items;

  const _InfoBox({
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.heading5.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final item in items) ...[
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, color: AppTheme.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.text,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _DetailsPhase extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController pitchController;
  final TextEditingController otherPurposeController;
  final Set<String> selectedPurposes;
  final ValueChanged<String> onTogglePurpose;
  final PlatformFile? pitchDeckFile;
  final Future<void> Function() onPickPitchDeck;

  const _DetailsPhase({
    super.key,
    required this.titleController,
    required this.pitchController,
    required this.otherPurposeController,
    required this.selectedPurposes,
    required this.onTogglePurpose,
    required this.pitchDeckFile,
    required this.onPickPitchDeck,
  });

  @override
  Widget build(BuildContext context) {
    const purposes = [
      'Marketing',
      'Hiring',
      'R&D',
      'Product Development',
      'Expansion',
      'Other',
    ];

    return Container(
      key: key,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Campaign Details',
            style: AppTextStyles.heading2.copyWith(fontSize: 24, height: 1.15),
          ),
          const SizedBox(height: 12),

          AppTextField(
            label: 'Round Title',
            controller: titleController,
            validator: (v) => Validators.required(v, fieldName: 'Round title'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async => onPickPitchDeck(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pitch Deck',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: AppTheme.surface,
                      border: Border.all(
                        color: AppTheme.border.withValues(alpha: 0.75),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.upload_file_rounded,
                              color: AppTheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: pitchDeckFile != null
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pitchDeckFile!.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppTheme.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tap to replace',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppTheme.textMuted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  'Drag & drop your pitch deck or browse files',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'One-Sentence Pitch',
                style: AppTextStyles.label.copyWith(letterSpacing: 0.4),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: pitchController,
                maxLength: 150,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'e.g., We are building the future of sustainable agriculture.',
                  hintStyle: const TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                  filled: true,
                  fillColor: AppTheme.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppTheme.border.withValues(alpha: 0.8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppTheme.border.withValues(alpha: 0.8)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.primary, width: 2),
                  ),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${pitchController.text.length}/150',
                style: AppTextStyles.bodySmall.copyWith(color: AppTheme.textMuted),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Text(
            'Funding Purpose',
            style: AppTextStyles.label.copyWith(letterSpacing: 0.4),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in purposes)
                FilterChip(
                  label: Text(
                    p,
                    style: TextStyle(
                      color: selectedPurposes.contains(p)
                          ? Colors.white
                          : AppTheme.textSecondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  selected: selectedPurposes.contains(p),
                  selectedColor: AppTheme.primary,
                  backgroundColor: AppTheme.surfaceVariant,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                    side: BorderSide(
                      color: selectedPurposes.contains(p)
                          ? AppTheme.primary
                          : AppTheme.border.withValues(alpha: 0.8),
                    ),
                  ),
                  onSelected: (_) => onTogglePurpose(p),
                ),
            ],
          ),

          if (selectedPurposes.contains('Other')) ...[
            const SizedBox(height: 12),
            AppTextField(
              label: 'Other purpose (required)',
              controller: otherPurposeController,
              validator: (v) {
                if (selectedPurposes.contains('Other')) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please describe your purpose.';
                  }
                }
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _TermsPhase extends StatelessWidget {
  final double minInvestment;
  final bool termsAccepted;
  final ValueChanged<double> onMinChanged;
  final ValueChanged<bool> onTermsAcceptedChanged;

  const _TermsPhase({
    super.key,
    required this.minInvestment,
    required this.termsAccepted,
    required this.onMinChanged,
    required this.onTermsAcceptedChanged,
  });

  @override
  Widget build(BuildContext context) {
    const min = 0.0;
    const max = 250000.0;

    return Container(
      key: key,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Terms',
            style: AppTextStyles.heading2.copyWith(fontSize: 24, height: 1.15),
          ),
          const SizedBox(height: 8),
          _PillAmount(
            amount: minInvestment,
            icon: Icons.balance_outlined,
          ),
          const SizedBox(height: 18),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
              activeTrackColor: AppTheme.secondary,
              inactiveTrackColor: AppTheme.border.withValues(alpha: 0.35),
              thumbColor: AppTheme.secondary,
            ),
            child: Slider(
              value: minInvestment,
              min: min,
              max: max,
              onChanged: onMinChanged,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppFormatters.currencyCompact(min),
                style: AppTextStyles.bodySmall.copyWith(color: AppTheme.textMuted, fontWeight: FontWeight.w700),
              ),
              Text(
                AppFormatters.currencyCompact(max),
                style: AppTextStyles.bodySmall.copyWith(color: AppTheme.textMuted, fontWeight: FontWeight.w700),
              ),
            ],
          ),

          const SizedBox(height: 16),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: termsAccepted,
            onChanged: (v) => onTermsAcceptedChanged(v ?? false),
            title: Text(
              'I understand the terms and minimum investment requirements.',
              style: AppTextStyles.bodySmall.copyWith(color: AppTheme.textSecondary, fontWeight: FontWeight.w700),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppTheme.secondary,
            dense: true,
          ),
        ],
      ),
    );
  }
}

class _ReviewPhase extends StatelessWidget {
  final String title;
  final double targetAmount;
  final double minInvestment;
  final DateTime? deadline;
  final double estimatedDilutionPct;
  final Set<String> purposeSelected;
  final String otherPurposeText;
  final String pitch;
  final String pitchDeckFileName;
  final bool founderContractAccepted;
  final bool isSpecialCategory;
  final ValueChanged<bool> onFounderContractAcceptedChanged;
  final VoidCallback onEditGoal;
  final VoidCallback onEditDetails;
  final VoidCallback onEditTerms;

  const _ReviewPhase({
    super.key,
    required this.title,
    required this.targetAmount,
    required this.minInvestment,
    required this.deadline,
    required this.estimatedDilutionPct,
    required this.purposeSelected,
    required this.otherPurposeText,
    required this.pitch,
    required this.pitchDeckFileName,
    required this.founderContractAccepted,
    required this.isSpecialCategory,
    required this.onFounderContractAcceptedChanged,
    required this.onEditGoal,
    required this.onEditDetails,
    required this.onEditTerms,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Review',
            style: AppTextStyles.heading2.copyWith(fontSize: 24, height: 1.15),
          ),
          const SizedBox(height: 8),

          _ReviewRow(
            label: 'Goal',
            value: AppFormatters.currency(targetAmount),
            onEdit: onEditGoal,
          ),
          const SizedBox(height: 10),
          _ReviewRow(
            label: 'Deadline',
            value: deadline != null ? AppFormatters.date(deadline!) : 'Not selected',
            onEdit: onEditGoal,
          ),
          const SizedBox(height: 10),
          _ReviewRow(
            label: 'Details',
            value: title.isNotEmpty ? title : 'Not set',
            onEdit: onEditDetails,
          ),
          const SizedBox(height: 10),
          _ReviewRow(
            label: 'Minimum Investment',
            value: AppFormatters.currency(minInvestment),
            onEdit: onEditTerms,
          ),

          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Impact Estimate',
                  style: AppTextStyles.heading5.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Estimated Equity to Dilute: ${estimatedDilutionPct.toStringAsFixed(1)}%',
                  style: AppTextStyles.body.copyWith(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (purposeSelected.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in purposeSelected)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            p == 'Other' ? 'Other: $otherPurposeText' : p,
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                if (pitch.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Pitch',
                    style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w800, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pitch,
                    style: AppTextStyles.body.copyWith(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.55,
                    ),
                  ),
                ],
                if (pitchDeckFileName.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Pitch Deck',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pitchDeckFileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.55,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PlatformCommissionAgreement(
            accepted: founderContractAccepted,
            isSpecialCategory: isSpecialCategory,
            onChanged: (v) => onFounderContractAcceptedChanged(v),
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onEdit;

  const _ReviewRow({
    required this.label,
    required this.value,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.check_circle_outline_rounded, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.label.copyWith(color: AppTheme.textMuted, letterSpacing: 0.4),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: const Text(
              'Edit',
              style: TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformCommissionAgreement extends StatelessWidget {
  final bool accepted;
  final bool isSpecialCategory;
  final ValueChanged<bool> onChanged;

  const _PlatformCommissionAgreement({
    required this.accepted,
    required this.isSpecialCategory,
    required this.onChanged,
  });

  void _showContractModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.85,
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.gavel_rounded,
                        color: AppTheme.error, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Platform Agreement',
                          style: AppTextStyles.heading3,
                        ),
                        Text(
                          'Funderaa Commission Terms',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(color: AppTheme.border),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Commission Fee Deduction Structure',
                      style: AppTextStyles.heading4.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'By executing this agreement and initiating a funding round on the Funderaa platform, the startup ("Founder") agrees to a mandatory platform commission fee of ${isSpecialCategory ? "3" : "5"}% on all successfully raised capital.',
                      style: AppTextStyles.body.copyWith(
                        color: AppTheme.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.receipt_long_rounded, color: AppTheme.primary, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Example Calculation',
                                style: AppTextStyles.heading5.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text('• Total Funding Collected: \$10,000'),
                          const SizedBox(height: 4),
                          Text('• Platform Commission (${isSpecialCategory ? "3" : "5"}%): -\$${isSpecialCategory ? "300" : "500"}', style: const TextStyle(color: AppTheme.error)),
                          const SizedBox(height: 4),
                          Text('• Net Capital Disbursed: \$${isSpecialCategory ? "9,700" : "9,500"}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.success)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Milestone Processing',
                      style: AppTextStyles.heading4.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'This ${isSpecialCategory ? "3" : "5"}% commission applies progressively upon the successful completion of each funding milestone. If a funding round fails to reach its minimum target, no fees are applied and funds are returned to investors.',
                      style: AppTextStyles.body.copyWith(
                        color: AppTheme.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          onChanged(true);
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          elevation: 0,
                        ),
                        child: Text('I Agree to the ${isSpecialCategory ? "3" : "5"}% Commission Terms', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accepted ? AppTheme.success.withValues(alpha: 0.05) : AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accepted ? AppTheme.success.withValues(alpha: 0.5) : AppTheme.error.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                accepted ? Icons.verified_user_rounded : Icons.gavel_rounded,
                color: accepted ? AppTheme.success : AppTheme.error,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Required Legal Agreement',
                  style: AppTextStyles.heading5.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accepted ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'By continuing, you agree to a ${isSpecialCategory ? "3" : "5"}% platform commission on all raised capital. Please review and sign the terms.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => _showContractModal(context),
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Checkbox(
                  value: accepted,
                  onChanged: (v) {
                    if (v == true) {
                      _showContractModal(context);
                    } else {
                      onChanged(false);
                    }
                  },
                  activeColor: AppTheme.success,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                Expanded(
                  child: Text(
                    'I agree to the ${isSpecialCategory ? "3" : "5"}% Commission Terms',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: accepted ? AppTheme.textPrimary : AppTheme.textSecondary,
                    ),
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
