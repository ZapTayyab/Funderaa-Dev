class RouteNames {
  RouteNames._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String landing = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  static const String dashboard = '/dashboard';

  static const String startupList = '/startups';
  static const String startupDetail = '/startups/:startupId';
  static const String createStartup = '/startups/create';
  static const String editStartup = '/startups/:startupId/edit';

  static const String roundList = '/startups/:startupId/rounds';
  static const String roundDetail = '/startups/:startupId/rounds/:roundId';
  static const String createRound = '/startups/:startupId/rounds/create';

  static const String invest = '/startups/:startupId/rounds/:roundId/invest';

  static const String myInvestments = '/my-investments';
  static const String explorer = '/explorer';
  static const String myStartups = '/my-startups';
  static const String profile = '/profile';
  static const String verification = '/profile/verification';
  static const String notifications = '/notifications';

  static const String adminPanel = '/admin/pending';
  static const String adminStartupDetail = '/admin/startups/:startupId';
  static const String adminPaymentReview = '/admin/payments';
  static const String adminPaymentDetail = '/admin/payments/:submissionId';
  static const String adminPaymentSettings = '/admin/payment-settings';
  static const String adminVerifications = '/admin/verifications';
  static const String adminProfitDistribution = '/admin/distributions';
  static const String adminClaimReview = '/admin/claims';
}
