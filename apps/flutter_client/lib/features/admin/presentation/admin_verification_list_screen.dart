import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/error_view.dart';
import '../domain/admin_notifier.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/extensions/context_extensions.dart';

class AdminVerificationListScreen extends ConsumerWidget {
  const AdminVerificationListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingVerificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile Verifications'),
      ),
      body: pendingAsync.when(
        data: (users) => users.isEmpty
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user_outlined, size: 64, color: AppTheme.textMuted),
                    SizedBox(height: 16),
                    Text('No pending verifications', style: TextStyle(color: AppTheme.textMuted, fontSize: 16)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppSizes.md),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return _UserVerificationTile(user: user);
                },
              ),
        loading: () => const _LoadingList(),
        error: (e, st) => ErrorView(message: e.toString(), onRetry: () => ref.invalidate(pendingVerificationsProvider)),
      ),
    );
  }
}

class _UserVerificationTile extends StatelessWidget {
  final UserModel user;

  const _UserVerificationTile({required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 28,
          backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
          child: user.photoUrl == null ? Text(user.displayName[0]) : null,
        ),
        title: Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.badge_outlined, size: 14, color: AppTheme.primary),
                const SizedBox(width: 4),
                Text(user.verificationIdType ?? 'ID', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(
                  'Submitted ${AppFormatters.relativeTime(user.verificationSubmittedAt ?? DateTime.now())}',
                  style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                ),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          // Open detail sheet or screen
          _showModerationSheet(context, user);
        },
      ),
    );
  }

  void _showModerationSheet(BuildContext context, UserModel user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _VerificationModerationSheet(user: user),
    );
  }
}

class _VerificationModerationSheet extends ConsumerStatefulWidget {
  final UserModel user;
  const _VerificationModerationSheet({required this.user});

  @override
  ConsumerState<_VerificationModerationSheet> createState() => __VerificationModerationSheetState();
}

class __VerificationModerationSheetState extends ConsumerState<_VerificationModerationSheet> {
  final _reasonController = TextEditingController();
  bool _isActing = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _moderate(bool approve) async {
    if (!approve && _reasonController.text.trim().isEmpty) {
      context.showSnackBar('Please provide a reason for rejection', isError: true);
      return;
    }

    setState(() => _isActing = true);
    try {
      await ref.read(adminNotifierProvider.notifier).moderateVerification(
            uid: widget.user.uid,
            approve: approve,
            reason: approve ? null : _reasonController.text.trim(),
          );
      if (mounted) {
        context.showSnackBar(approve ? 'Profile verified' : 'Verification rejected');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) context.showSnackBar('Action failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Review Verification', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            _buildDocPreview('ID Document Front (${widget.user.verificationIdType})', widget.user.verificationIdUrl),
            if (widget.user.verificationIdBackUrl != null) ...[
              const SizedBox(height: 16),
              _buildDocPreview('ID Document Back', widget.user.verificationIdBackUrl),
            ],
            const SizedBox(height: 16),
            _buildDocPreview('Selfie Image', widget.user.verificationSelfieUrl),
            const SizedBox(height: 24),
            const Text('Decision', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (!_isActing) ...[
              TextField(
                controller: _reasonController,
                decoration: const InputDecoration(
                  hintText: 'Reason for rejection (required if rejecting)',
                  labelText: 'Notes/Reason',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: AppTheme.error),
                      onPressed: () => _moderate(false),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _moderate(true),
                      child: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ] else
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }

  Widget _buildDocPreview(String label, String? url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMuted)),
        const SizedBox(height: 8),
        if (url != null)
          GestureDetector(
            onTap: () {
              // Show full screen image
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 100,
                  color: AppTheme.surface,
                  child: const Center(child: Icon(Icons.broken_image, color: AppTheme.textMuted)),
                ),
              ),
            ),
          )
        else
          const Text('No image provided'),
      ],
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSizes.md),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: ShimmerContainer(width: double.infinity, height: 80, borderRadius: 16),
      ),
    );
  }
}
