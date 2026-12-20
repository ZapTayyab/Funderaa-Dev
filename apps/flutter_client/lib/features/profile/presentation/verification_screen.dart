import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../domain/profile_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../shared/models/user_model.dart';
import '../../../core/extensions/context_extensions.dart';

class VerificationScreen extends ConsumerStatefulWidget {
  const VerificationScreen({super.key});

  @override
  ConsumerState<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends ConsumerState<VerificationScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  String? _selectedIdType;
  XFile? _idImage;
  XFile? _idBackImage;
  XFile? _selfieImage;
  bool _isSubmitting = false;

  final List<String> _idTypes = [
    'Passport',
    'National ID Card',
    'Driver\'s License',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentStep < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    }
  }

  void _prevPage() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    }
  }

  Future<void> _pickImage(bool isSelfie, {bool isBack = false}) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: isSelfie ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );

    if (image != null) {
      setState(() {
        if (isSelfie) {
          _selfieImage = image;
        } else if (isBack) {
          _idBackImage = image;
        } else {
          _idImage = image;
        }
      });
    }
  }

  bool _isOnCooldown(UserModel? user) {
    if (user == null) return false;
    if (user.verificationAttempts < 3) return false;
    if (user.lastVerificationAttemptAt == null) return false;

    final cooldownEnd = user.lastVerificationAttemptAt!.add(const Duration(hours: 24));
    return DateTime.now().isBefore(cooldownEnd);
  }

  String _getTimeRemaining(UserModel? user) {
    if (user?.lastVerificationAttemptAt == null) return "";
    final cooldownEnd = user!.lastVerificationAttemptAt!.add(const Duration(hours: 24));
    final diff = cooldownEnd.difference(DateTime.now());
    if (diff.isNegative) return "Ready";
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    return "${hours}h ${minutes}m";
  }

  bool get _needsBackImage {
    return _selectedIdType == 'National ID Card' || _selectedIdType == 'Driver\'s License';
  }

  Future<void> _submit(UserModel? user) async {
    if (_selectedIdType == null || _idImage == null || _selfieImage == null || (_needsBackImage && _idBackImage == null)) {
      context.showSnackBar('Please complete all steps', isError: true);
      return;
    }

    if (_isOnCooldown(user)) {
      context.showSnackBar('You are on cooldown. Please try again in ${_getTimeRemaining(user)}.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final idBytes = await _idImage!.readAsBytes();
      final selfieBytes = await _selfieImage!.readAsBytes();
      
      final idExt = _idImage!.name.split('.').last;
      final selfieExt = _selfieImage!.name.split('.').last;

      Uint8List? idBackBytes;
      String? idBackExt;
      if (_needsBackImage && _idBackImage != null) {
        idBackBytes = await _idBackImage!.readAsBytes();
        idBackExt = _idBackImage!.name.split('.').last;
      }

      await ref.read(profileNotifierProvider.notifier).submitVerification(
            idType: _selectedIdType!,
            idBytes: idBytes,
            idExtension: idExt,
            idBackBytes: idBackBytes,
            idBackExtension: idBackExt,
            selfieBytes: selfieBytes,
            selfieExtension: selfieExt,
          );

      if (mounted) {
        context.showSnackBar('Verification submitted successfully!');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Submission failed. Please try again.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    final isOnCooldown = _isOnCooldown(user);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Identity Verification'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _currentStep == 0 ? () => context.pop() : _prevPage,
        ),
      ),
      body: isOnCooldown
          ? _buildCooldownState(user)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  children: [
                    _buildStepIndicator(),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildIntroStep(),
                          _buildIdTypeStep(),
                          _buildUploadIdStep(),
                          _buildSelfieStep(),
                        ],
                      ),
                    ),
                    _buildBottomActions(user),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Row(
        children: List.generate(4, (index) {
          final isActive = index <= _currentStep;
          return Expanded(
            child: Container(
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primary : AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildIntroStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.verified_user_outlined, size: 80, color: AppTheme.primary),
          const SizedBox(height: AppSizes.lg),
          const Text(
            'Secure Your Profile',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.md),
          const Text(
            'To comply with international financial standards and ensure the safety of our community, we require all users to verify their identity.',
            style: TextStyle(fontSize: 16, color: AppTheme.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.xl),
          _buildInfoItem(Icons.lock_outline, 'End-to-end encrypted storage'),
          _buildInfoItem(Icons.gavel_outlined, 'KYC/AML compliance'),
          _buildInfoItem(Icons.speed_outlined, 'Fast 24-hour review'),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.primary),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildIdTypeStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Document Type',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSizes.md),
          const Text(
            'Please choose the document you would like to use for verification.',
            style: TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: AppSizes.lg),
          ..._idTypes.map((type) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => setState(() => _selectedIdType = type),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _selectedIdType == type ? AppTheme.primary : AppTheme.border,
                    width: _selectedIdType == type ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: _selectedIdType == type ? AppTheme.primary.withValues(alpha: 0.05) : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      type == 'Passport' ? Icons.public : Icons.badge_outlined,
                      color: _selectedIdType == type ? AppTheme.primary : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      type,
                      style: TextStyle(
                        fontWeight: _selectedIdType == type ? FontWeight.bold : FontWeight.normal,
                        color: _selectedIdType == type ? AppTheme.primary : AppTheme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedIdType == type)
                      const Icon(Icons.check_circle, color: AppTheme.primary),
                  ],
                ),
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildCooldownState(UserModel? user) {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timer_outlined, size: 80, color: AppTheme.error),
          const SizedBox(height: AppSizes.lg),
          const Text(
            'Verification Cooldown',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSizes.md),
          const Text(
            'You have reached the maximum number of attempts (3). For security reasons, please wait 24 hours before trying again.',
            style: TextStyle(fontSize: 16, color: AppTheme.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.xl),
          Container(
            padding: const EdgeInsets.all(AppSizes.lg),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.error.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.access_time, color: AppTheme.error),
                const SizedBox(width: 12),
                Text(
                  'Time remaining: ${_getTimeRemaining(user)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.error,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.xl),
          AppButton(
            label: 'Go Back',
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadIdStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upload ${_selectedIdType ?? "ID"}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSizes.md),
          _buildGuidelines(),
          const SizedBox(height: AppSizes.xl),
          const Text(
            'Front Side',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          _buildImagePicker(
            image: _idImage,
            onTap: () => _pickImage(false),
            placeholder: 'Tap to upload front photo',
          ),
          if (_needsBackImage) ...[
            const SizedBox(height: AppSizes.xl),
            const Text(
              'Back Side',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            _buildImagePicker(
              image: _idBackImage,
              onTap: () => _pickImage(false, isBack: true),
              placeholder: 'Tap to upload back photo',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGuidelines() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, size: 20, color: Colors.blue),
              SizedBox(width: 8),
              Text(
                'Verification Guidelines',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildGuidelineItem('Use a well-lit environment (no glare/shadows)'),
          _buildGuidelineItem('Ensure all 4 corners of the document are visible'),
          _buildGuidelineItem('Text must be clearly legible and high-resolution'),
          _buildGuidelineItem('Do not use photocopies or scanned documents'),
        ],
      ),
    );
  }

  Widget _buildGuidelineItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildImagePicker({
    required XFile? image,
    required VoidCallback onTap,
    required String placeholder,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          border: Border.all(
            color: image != null ? AppTheme.primary : AppTheme.border,
            style: image != null ? BorderStyle.solid : BorderStyle.none,
          ),
          borderRadius: BorderRadius.circular(16),
          color: AppTheme.surface,
        ),
        child: image != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: double.infinity,
                      child: kIsWeb
                          ? Image.network(image.path, fit: BoxFit.cover)
                          : Image.file(File(image.path), fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      radius: 16,
                      child: IconButton(
                        icon: const Icon(Icons.refresh, size: 16, color: Colors.white),
                        onPressed: onTap,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, size: 40, color: AppTheme.primary.withValues(alpha: 0.5)),
                  const SizedBox(height: 8),
                  Text(placeholder, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                ],
              ),
      ),
    );
  }

  Widget _buildSelfieStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Take a Selfie',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSizes.md),
          const Text(
            'We use this to verify that you are the person on the document.',
            style: TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: AppSizes.xl),
          Center(
            child: InkWell(
              onTap: () => _pickImage(true),
              borderRadius: BorderRadius.circular(100),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.primary, width: 2),
                  color: AppTheme.surface,
                ),
                child: _selfieImage != null
                    ? ClipOval(
                        child: kIsWeb
                            ? Image.network(_selfieImage!.path, fit: BoxFit.cover)
                            : Image.file(File(_selfieImage!.path), fit: BoxFit.cover),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.face_outlined, size: 64, color: AppTheme.primary),
                          SizedBox(height: 12),
                          Text('Open Camera', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
              ),
            ),
          ),
          if (_selfieImage != null)
            Center(
              child: TextButton.icon(
                onPressed: () => _pickImage(true),
                icon: const Icon(Icons.refresh),
                label: const Text('Retake Selfie'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(UserModel? user) {
    bool canGoNext = false;
    if (_currentStep == 0) canGoNext = true;
    if (_currentStep == 1) canGoNext = _selectedIdType != null;
    if (_currentStep == 2) canGoNext = _idImage != null && (!_needsBackImage || _idBackImage != null);
    if (_currentStep == 3) canGoNext = _selfieImage != null;

    return Padding(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outlined,
                  onPressed: _isSubmitting ? null : _prevPage,
                ),
              ),
            ),
          Expanded(
            flex: 2,
            child: AppButton(
              label: _currentStep == 3 ? 'Submit for Review' : 'Next Step',
              isLoading: _isSubmitting,
              onPressed: canGoNext ? (_currentStep == 3 ? () => _submit(user) : _nextPage) : null,
            ),
          ),
        ],
      ),
    );
  }
}
