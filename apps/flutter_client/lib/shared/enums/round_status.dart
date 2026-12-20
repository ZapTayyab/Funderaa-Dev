enum RoundStatus {
  draft,
  open,
  closed,
  cancelled,
  rejected;

  String get displayName => switch (this) {
        RoundStatus.draft => 'Draft',
        RoundStatus.open => 'Open',
        RoundStatus.closed => 'Closed',
        RoundStatus.cancelled => 'Cancelled',
        RoundStatus.rejected => 'Rejected',
      };

  static RoundStatus fromString(String? value) => switch (value?.toLowerCase()) {
        'open' => RoundStatus.open,
        'closed' => RoundStatus.closed,
        'cancelled' => RoundStatus.cancelled,
        'rejected' => RoundStatus.rejected,
        _ => RoundStatus.draft,
      };
}