enum VerificationStatus {
  unverified,
  pending,
  verified,
  rejected;

  static VerificationStatus fromString(String? value) {
    return VerificationStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VerificationStatus.unverified,
    );
  }

  String get displayName => switch (this) {
        VerificationStatus.unverified => 'Unverified',
        VerificationStatus.pending => 'Pending Verification',
        VerificationStatus.verified => 'Verified',
        VerificationStatus.rejected => 'Verification Rejected',
      };
}
