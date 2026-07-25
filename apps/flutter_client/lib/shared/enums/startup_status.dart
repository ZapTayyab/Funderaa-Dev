enum StartupStatus {
  submitted,
  underReview,
  conditionallyApproved,
  approved,
  rejected,
  suspended;

  String get displayName => switch (this) {
        StartupStatus.submitted => 'Submitted',
        StartupStatus.underReview => 'Under Review',
        StartupStatus.conditionallyApproved => 'Conditionally Approved',
        StartupStatus.approved => 'Approved',
        StartupStatus.rejected => 'Rejected',
        StartupStatus.suspended => 'Suspended',
      };

  static StartupStatus fromString(String? value) => switch (value?.toLowerCase()) {
        'under_review' => StartupStatus.underReview,
        'conditionally_approved' => StartupStatus.conditionallyApproved,
        'approved' => StartupStatus.approved,
        'rejected' => StartupStatus.rejected,
        'suspended' => StartupStatus.suspended,
        _ => StartupStatus.submitted,
      };

  String get dbValue => switch (this) {
        StartupStatus.submitted => 'submitted',
        StartupStatus.underReview => 'under_review',
        StartupStatus.conditionallyApproved => 'conditionally_approved',
        StartupStatus.approved => 'approved',
        StartupStatus.rejected => 'rejected',
        StartupStatus.suspended => 'suspended',
      };
}