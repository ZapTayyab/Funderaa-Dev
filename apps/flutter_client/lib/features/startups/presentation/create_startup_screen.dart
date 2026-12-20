import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/startup_notifier.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import './widgets/pitch_generator_widget.dart';

class CreateStartupScreen extends ConsumerStatefulWidget {
  const CreateStartupScreen({super.key});

  @override
  ConsumerState<CreateStartupScreen> createState() => _CreateStartupScreenState();
}

class _CreateStartupScreenState extends ConsumerState<CreateStartupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pageController = PageController();
  int _currentPage = 0;

  // Section 1: Basic Information
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _industryController = TextEditingController();
  final _websiteController = TextEditingController();
  final _locationController = TextEditingController();
  final _teamSizeController = TextEditingController(text: '1');
  bool _isSpecialCategory = false;

  // Section 2: Legal Identity
  final _regNumberController = TextEditingController();
  bool _provideLater = false;
  String _selectedCountry = 'Pakistan';
  final _yearFoundedController = TextEditingController();
  String _selectedBusinessType = 'Private Limited (Pvt Ltd)';

  // Section 3: Founder Verification
  final _legalNameController = TextEditingController();
  final _cnicController = TextEditingController();
  final _linkedInController = TextEditingController();
  final _phoneController = TextEditingController();

  // Section 4: Startup Credibility
  String _selectedStage = 'Idea Stage';
  String _selectedRevenueRange = '\$0';
  final _customerCountController = TextEditingController(text: '0');
  final _fundingRaisedController = TextEditingController(text: '0');
  final _teamFullTimeController = TextEditingController(text: '1');
  final _teamPartTimeController = TextEditingController(text: '0');

  // Section 5: Financials
  final _targetAmountController = TextEditingController();
  final _equityController = TextEditingController();
  final _burnRateController = TextEditingController();
  
  // Section 7: Declarations
  bool _confirmAccurate = false;
  bool _understandFraud = false;
  bool _agreeTerms = false;
  bool _consentVerify = false;
  bool _understandRelease = false;
  bool _agreeUpdates = false;
  final _signatureController = TextEditingController();

  final List<String> _countries = ['Pakistan', 'UAE', 'UK', 'USA', 'Other'];
  final List<String> _businessTypes = [
    'Sole Proprietorship',
    'Private Limited (Pvt Ltd)',
    'Partnership',
    'NGO/Non-profit',
    'Not yet registered'
  ];
  final List<String> _stages = ['Idea Stage', 'MVP Built', 'Early Revenue', 'Growth Stage', 'Scaling'];
  final List<String> _revenueRanges = ['\$0', '\$1-1K', '\$1K-10K', '\$10K-100K', '\$100K+'];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _descController.dispose();
    _industryController.dispose();
    _websiteController.dispose();
    _locationController.dispose();
    _teamSizeController.dispose();
    _regNumberController.dispose();
    _yearFoundedController.dispose();
    _legalNameController.dispose();
    _cnicController.dispose();
    _linkedInController.dispose();
    _phoneController.dispose();
    _customerCountController.dispose();
    _fundingRaisedController.dispose();
    _teamFullTimeController.dispose();
    _teamPartTimeController.dispose();
    _targetAmountController.dispose();
    _equityController.dispose();
    _burnRateController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  void _nextPage() {
    // We only want to validate the current section's fields.
    // However, _formKey.currentState!.validate() validates EVERYTHING by default.
    // Instead of using a single global key, we check if the current page the user is on is valid.
    
    final bool isValid = _isCurrentPageValid();

    if (!isValid) {
      context.showSnackBar('Please fill all required fields in this section', isError: true);
      return;
    }

    if (_currentPage < 5) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _isCurrentPageValid() {
    switch (_currentPage) {
      case 0: // Section 1: Basic
        return Validators.minLength(_nameController.text, 2) == null &&
               Validators.minLength(_descController.text, 20) == null &&
               Validators.required(_industryController.text) == null &&
               Validators.url(_websiteController.text) == null;
      case 1: // Section 2: Legal
        return (_provideLater || _regNumberController.text.isNotEmpty) &&
               _yearFoundedController.text.isNotEmpty;
      case 2: // Section 3: Founder
        return _legalNameController.text.isNotEmpty &&
               _cnicController.text.isNotEmpty &&
               Validators.phone(_phoneController.text) == null;
      case 3: // Section 4: Credibility
        return true; // Optional mostly
      case 4: // Section 5: Financials
        return _targetAmountController.text.isNotEmpty &&
               _equityController.text.isNotEmpty &&
               _burnRateController.text.isNotEmpty;
      default:
        return true;
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_allDeclarationsChecked) {
      context.showSnackBar('Please agree to all declarations', isError: true);
      return;
    }

    try {
      await ref.read(startupFormNotifierProvider.notifier).createStartup({
        'name': _nameController.text.trim(),
        'description': _descController.text.trim(),
        'industry': _industryController.text.trim(),
        'website': _websiteController.text.trim(),
        'location': _locationController.text.trim(),
        'teamSize': int.tryParse(_teamSizeController.text) ?? 1,
        'isSpecialCategory': _isSpecialCategory,
        
        'businessRegNumber': _provideLater ? null : _regNumberController.text.trim(),
        'countryOfRegistration': _selectedCountry,
        'yearFounded': int.tryParse(_yearFoundedController.text),
        'businessType': _selectedBusinessType,
        
        'founderLegalName': _legalNameController.text.trim(),
        'founderCNIC': _cnicController.text.trim(),
        'founderLinkedIn': _linkedInController.text.trim(),
        'founderPhone': _phoneController.text.trim(),
        
        'currentStage': _selectedStage,
        'monthlyRevenue': _selectedRevenueRange,
        'customerCount': int.tryParse(_customerCountController.text) ?? 0,
        'previousFunding': double.tryParse(_fundingRaisedController.text) ?? 0,
        'teamFullTime': int.tryParse(_teamFullTimeController.text) ?? 1,
        'teamPartTime': int.tryParse(_teamPartTimeController.text) ?? 0,
        
        'targetAmount': double.tryParse(_targetAmountController.text),
        'equityOffered': double.tryParse(_equityController.text),
        'burnRate': double.tryParse(_burnRateController.text),
        
        'declarationSignature': _signatureController.text.trim(),
      });
      
      if (mounted) {
        context.showSnackBar('Startup submitted! Please upload documents to complete approval.');
        context.pop();
      }
    } catch (e) {
       // Error handled by notifier
    }
  }

  bool get _allDeclarationsChecked =>
      _confirmAccurate && _understandFraud && _agreeTerms && _consentVerify && _understandRelease && _agreeUpdates;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(startupFormNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Startup Form'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentPage + 1) / 6,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (i) => setState(() => _currentPage = i),
          children: [
            _buildSection1(),
            _buildSection2(),
            _buildSection3(),
            _buildSection4(),
            _buildSection5(),
            _buildSection7(state.isLoading),
          ],
        ),
      ),
      bottomNavigationBar: _buildNavigationButtons(state.isLoading),
    );
  }

  Widget _buildSection1() {
    return _buildPageWrapper(
      title: 'Section 1 — Basic Information',
      children: [
        AppTextField(
          label: AppStrings.startupName,
          controller: _nameController,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
          ],
          validator: (v) {
            final base = Validators.minLength(v, 2, fieldName: 'Startup name');
            if (base != null) return base;
            if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v!.trim())) {
              return 'Startup name must contain letters and spaces only';
            }
            return null;
          },
          onChanged: (v) => setState(() {}),
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: AppStrings.startupDescription,
          controller: _descController,
          maxLines: 3,
          validator: (v) => Validators.minLength(v, 20, fieldName: 'Description'),
          onChanged: (v) => setState(() {}),
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: AppStrings.industry,
          controller: _industryController,
          validator: (v) => Validators.required(v, fieldName: 'Industry'),
          onChanged: (v) => setState(() {}),
        ),
        const SizedBox(height: AppSizes.md),
        PitchGeneratorWidget(
          founderInput: '${_nameController.text}: ${_descController.text}',
          industry: _industryController.text,
          targetMarket: _locationController.text,
          onPitchGenerated: (summary) {
            if (_descController.text.length < summary.length) {
              _descController.text = summary;
            }
          },
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: AppStrings.website,
          controller: _websiteController,
          validator: Validators.url,
          hint: 'https://',
          onChanged: (v) => setState(() {}),
        ),
        const SizedBox(height: AppSizes.md),
        Container(
          padding: const EdgeInsets.all(AppSizes.sm),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.3)),
          ),
          child: CheckboxListTile(
            title: const Text(
              'Special Category Startup',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'Is this startup for charity, society or environmental improvement?',
              style: TextStyle(fontSize: 12),
            ),
            value: _isSpecialCategory,
            onChanged: (v) => setState(() => _isSpecialCategory = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            activeColor: Theme.of(context).primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildSection2() {
    return _buildPageWrapper(
      title: 'Section 2 — Legal Identity',
      children: [
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Business Registration Number',
                controller: _regNumberController,
                readOnly: _provideLater,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(13),
                ],
                validator: (v) {
                  if (_provideLater) return null;
                  final base = Validators.required(v, fieldName: 'Reg number');
                  if (base != null) return base;
                  if (!RegExp(r'^[0-9]{1,13}$').hasMatch(v!.trim())) {
                    return 'Registration number must contain digits only (up to 13 digits)';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        CheckboxListTile(
          title: const Text('I will provide later'),
          value: _provideLater,
          onChanged: (v) => setState(() => _provideLater = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: AppSizes.md),
        DropdownButtonFormField<String>(
          initialValue: _selectedCountry,
          decoration: const InputDecoration(labelText: 'Country of Registration'),
          items: _countries.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _selectedCountry = v!),
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'Year Founded',
          controller: _yearFoundedController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          validator: Validators.year,
        ),
        const SizedBox(height: AppSizes.md),
        DropdownButtonFormField<String>(
          initialValue: _selectedBusinessType,
          decoration: const InputDecoration(labelText: 'Business Type'),
          items: _businessTypes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _selectedBusinessType = v!),
        ),
      ],
    );
  }

  Widget _buildSection3() {
    return _buildPageWrapper(
      title: 'Section 3 — Founder Verification',
      children: [
        AppTextField(
          label: 'Full Legal Name (as on CNIC/Passport)',
          controller: _legalNameController,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
          ],
          validator: (v) {
            final base = Validators.required(v, fieldName: 'Legal name');
            if (base != null) return base;
            if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(v!.trim())) {
              return 'Legal name must contain letters and spaces only';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'CNIC/Passport Number',
          controller: _cnicController,
          hint: 'XXXXX-XXXXXXX-X or Passport ID',
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
            TextInputFormatter.withFunction((oldValue, newValue) {
              final digitCount =
                  newValue.text.replaceAll(RegExp(r'[^0-9]'), '').length;
              return digitCount <= 13 ? newValue : oldValue;
            }),
          ],
          validator: (v) {
            final base = Validators.required(v, fieldName: 'ID number');
            if (base != null) return base;
            final digits = v!.replaceAll(RegExp(r'[^0-9]'), '');
            if (digits.isEmpty || digits.length > 13) {
              return 'ID number must contain 1 to 13 digits';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'LinkedIn Profile URL',
          controller: _linkedInController,
          validator: Validators.url,
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'Personal Phone Number',
          controller: _phoneController,
          hint: '03XXXXXXXXX or +92 3XXXXXXXXX',
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
            TextInputFormatter.withFunction((oldValue, newValue) {
              final text = newValue.text;
              final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
              if (text.startsWith('+')) {
                return digits.length <= 12 && text.length <= 14
                    ? newValue
                    : oldValue;
              }
              return digits.length <= 11 && !text.contains('+')
                  ? newValue
                  : oldValue;
            }),
          ],
          validator: Validators.phone,
        ),
      ],
    );
  }

  Widget _buildSection4() {
    return _buildPageWrapper(
      title: 'Section 4 — Startup Credibility',
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedStage,
          decoration: const InputDecoration(labelText: 'Current Stage'),
          items: _stages.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _selectedStage = v!),
        ),
        const SizedBox(height: AppSizes.md),
        DropdownButtonFormField<String>(
          initialValue: _selectedRevenueRange,
          decoration: const InputDecoration(labelText: 'Monthly Revenue (USD)'),
          items: _revenueRanges.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _selectedRevenueRange = v!),
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'Number of Customers',
          controller: _customerCountController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'Previous Funding Raised (USD)',
          controller: _fundingRaisedController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: AppSizes.md),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Team Size',
                controller: _teamSizeController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSection5() {
    return _buildPageWrapper(
      title: 'Section 5 — Financial Information',
      children: [
        AppTextField(
          label: 'Target Funding Amount (USD)',
          controller: _targetAmountController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (v) => Validators.range(v, 5000, 5000000, fieldName: 'Target amount'),
        ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'Equity Being Offered (%)',
          controller: _equityController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            TextInputFormatter.withFunction((oldValue, newValue) {
              return '.'.allMatches(newValue.text).length <= 1
                  ? newValue
                  : oldValue;
            }),
          ],
          validator: (v) => Validators.range(v, 1, 40, fieldName: 'Equity'),
          onChanged: (v) => setState(() {}),
        ),
        if (double.tryParse(_equityController.text) != null && double.parse(_equityController.text) > 25)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Warning: Offer > 25% equity is considered high.', style: TextStyle(color: Colors.orange, fontSize: 12)),
          ),
        const SizedBox(height: AppSizes.md),
        AppTextField(
          label: 'Monthly Burn Rate (USD)',
          controller: _burnRateController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ],
    );
  }

  Widget _buildSection7(bool isLoading) {
    return _buildPageWrapper(
      title: 'Section 7 — Declarations',
      children: [
        _buildCheckbox('I confirm all information provided is accurate and truthful', _confirmAccurate, (v) => setState(() => _confirmAccurate = v!)),
        _buildCheckbox('I understand that providing false information is fraudulent', _understandFraud, (v) => setState(() => _understandFraud = v!)),
        _buildCheckbox('I agree to Funderaa\'s Terms of Service and Privacy Policy', _agreeTerms, (v) => setState(() => _agreeTerms = v!)),
        _buildCheckbox('I consent to Funderaa verifying my identity and business details', _consentVerify, (v) => setState(() => _consentVerify = v!)),
        _buildCheckbox('I understand funds will only be released after target is reached', _understandRelease, (v) => setState(() => _understandRelease = v!)),
        _buildCheckbox('I agree to provide quarterly updates to investors', _agreeUpdates, (v) => setState(() => _agreeUpdates = v!)),
        const SizedBox(height: AppSizes.lg),
        AppTextField(
          label: 'Digital Signature (Type Full Legal Name)',
          controller: _signatureController,
          validator: (v) => Validators.required(v, fieldName: 'Signature'),
        ),
        const SizedBox(height: AppSizes.xl),
        AppButton(
          label: 'Submit Startup',
          onPressed: _allDeclarationsChecked ? _submit : null,
          isLoading: isLoading,
        ),
      ],
    );
  }

  Widget _buildCheckbox(String label, bool value, ValueChanged<bool?> onChanged) {
    return CheckboxListTile(
      title: Text(label, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: onChanged,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }

  Widget _buildPageWrapper({required String title, required List<Widget> children}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.heading4.copyWith(color: Theme.of(context).primaryColor)),
          const SizedBox(height: AppSizes.lg),
          ...children,
        ],
      ),
    );
  }

  Widget _buildNavigationButtons(bool isLoading) {
    if (isLoading) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
            Expanded(
              child: _currentPage > 0 
                ? AppButton(
                    label: 'Back', 
                    variant: AppButtonVariant.outlined,
                    onPressed: _prevPage
                  ) 
                : const SizedBox.shrink(),
            ),
            if (_currentPage > 0 && _currentPage < 5) const SizedBox(width: AppSizes.md),
            Expanded(
              child: _currentPage < 5 
                ? AppButton(
                    label: 'Next',
                    // Keep the action visible and let _nextPage show the
                    // section-specific validation message when needed.
                    onPressed: _nextPage,
                  ) 
                : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}
