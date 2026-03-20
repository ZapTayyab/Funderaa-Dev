enum UserRole {
  investor,
  entrepreneur,
  admin;

  static UserRole fromString(String? value) {
    return switch (value) {
      'entrepreneur' => UserRole.entrepreneur,
      'admin' => UserRole.admin,
      _ => UserRole.investor,
    };
  }

  String get displayName => switch (this) {
        UserRole.entrepreneur => 'Founder',
        UserRole.admin => 'Admin',
        UserRole.investor => 'Investor',
      };

  String get label => switch (this) {
        UserRole.entrepreneur => 'entrepreneur',
        UserRole.admin => 'admin',
        UserRole.investor => 'investor',
      };
}