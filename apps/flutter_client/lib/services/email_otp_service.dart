import 'package:firebase_auth/firebase_auth.dart';

/// Capability boundary for numeric email OTP. The default Firebase project
/// uses email verification links; a backend/email provider can plug in here.
abstract class EmailOtpService {
  bool get isConfigured;
  Future<void> sendCode(String email);
  Future<bool> verifyCode(String code);
}

class UnavailableEmailOtpService implements EmailOtpService {
  const UnavailableEmailOtpService();

  @override
  bool get isConfigured => false;

  @override
  Future<void> sendCode(String email) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) await user.sendEmailVerification();
  }

  @override
  Future<bool> verifyCode(String code) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    await user.reload();
    return FirebaseAuth.instance.currentUser?.emailVerified ?? false;
  }
}

const EmailOtpService emailOtpService = UnavailableEmailOtpService();
