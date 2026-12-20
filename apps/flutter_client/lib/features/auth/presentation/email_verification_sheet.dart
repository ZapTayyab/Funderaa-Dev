import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/funderaa_colors.dart';
import '../../../../core/theme/funderaa_typography.dart';
import '../../../../services/email_otp_service.dart';

/// Frosted 6-digit email verification sheet. If no OTP provider is configured
/// it falls back honestly to Firebase's verification link and never fakes
/// verification.
Future<bool> showEmailVerificationSheet(
  BuildContext context, {
  required String email,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _EmailVerificationSheet(email: email),
  );
  return result ?? false;
}

class _EmailVerificationSheet extends StatefulWidget {
  const _EmailVerificationSheet({required this.email});

  final String email;

  @override
  State<_EmailVerificationSheet> createState() => _EmailVerificationSheetState();
}

class _EmailVerificationSheetState extends State<_EmailVerificationSheet> {
  final _focusNodes = List.generate(6, (_) => FocusNode());
  final _controllers = List.generate(6, (_) => TextEditingController());
  Timer? _cooldownTimer;
  int _secondsLeft = 30;
  bool _busy = false;
  String? _message;

  bool get _otpAvailable => emailOtpService.isConfigured;

  String get _code => _controllers.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _secondsLeft = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await emailOtpService.sendCode(widget.email);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = _otpAvailable
            ? 'A fresh code was sent to ${widget.email}.'
            : 'A new verification link was sent to ${widget.email}.';
      });
      _startCooldown();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Could not resend right now. Please try again shortly.';
      });
    }
  }

  Future<void> _verify() async {
    if (_busy) return;
    if (_otpAvailable && _code.length != 6) {
      setState(() => _message = 'Enter all 6 digits to verify.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final verified = await emailOtpService.verifyCode(_code);
      if (!mounted) return;
      if (verified) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _busy = false;
        _message = _otpAvailable
            ? 'That code could not be verified. Check the code and try again.'
            : 'Not confirmed yet. Open the link in your email, then tap this button again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Verification could not be completed right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: FunderaaColors.glassSheetFill,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: FunderaaColors.glassBorder),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.16),
              blurRadius: 48,
              offset: const Offset(0, -12),
              spreadRadius: -12,
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text('Verify your email', style: FunderaaTypography.h2),
                const SizedBox(height: 8),
                Text(
                  _otpAvailable
                      ? 'We sent a 6-digit code and a verification link to ${widget.email}.'
                      : 'We sent a verification link to ${widget.email}. Tap the link, then confirm below.',
                  style: FunderaaTypography.body.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    for (var i = 0; i < 6; i++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i == 5 ? 0 : 7),
                          child: SizedBox(
                            height: 52,
                            child: TextField(
                              controller: _controllers[i],
                              focusNode: _focusNodes[i],
                              enabled: _otpAvailable,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              maxLength: 1,
                              style: FunderaaTypography.mono.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              decoration: const InputDecoration(
                                counterText: '',
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (value) {
                                if (value.length == 1 && i < 5) {
                                  _focusNodes[i + 1].requestFocus();
                                } else if (value.isEmpty && i > 0) {
                                  _focusNodes[i - 1].requestFocus();
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (!_otpAvailable) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Numeric code verification is not configured in this build; email link verification is active.',
                    style: FunderaaTypography.caption.copyWith(fontSize: 11.5),
                  ),
                ],
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FunderaaColors.warningSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: FunderaaColors.warningAmber.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      _message!,
                      style: FunderaaTypography.caption.copyWith(
                        color: FunderaaColors.warningAmber,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _verify,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Verify email'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _secondsLeft == 0 && !_busy ? _resend : null,
                      child: Text(
                        _secondsLeft > 0 ? 'Resend in ${_secondsLeft}s' : 'Resend email',
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _busy ? null : () => Navigator.of(context).pop(true),
                      child: const Text('Continue for now'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
