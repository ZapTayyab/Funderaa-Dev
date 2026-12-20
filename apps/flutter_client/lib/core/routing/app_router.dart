import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../storage/device_preferences.dart';
import 'main_layout.dart';
import 'route_names.dart';
import '../../features/auth/domain/auth_notifier.dart';
import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/dashboard/presentation/dashboard_router.dart';
import '../../features/startups/presentation/startup_list_screen.dart';
import '../../features/startups/presentation/startup_detail_screen.dart';
import '../../features/startups/presentation/create_startup_screen.dart';
import '../../features/startups/presentation/edit_startup_screen.dart';
import '../../features/funding_rounds/presentation/round_detail_screen.dart';
import '../../features/funding_rounds/presentation/create_round_screen.dart';
import '../../features/investments/presentation/invest_screen.dart';
import '../../features/investments/presentation/my_investments_screen.dart';
import '../../features/explorer/presentation/blockchain_explorer_screen.dart';
import '../../features/profile/presentation/profile_screen_redesign.dart';
import '../../features/admin/presentation/admin_startup_list_screen.dart';
import '../../features/admin/presentation/admin_startup_detail_screen.dart';
import '../../features/admin/presentation/admin_payment_review_screen.dart';
import '../../features/admin/presentation/admin_payment_detail_screen.dart';
import '../../features/admin/presentation/admin_payment_settings_screen.dart';
import '../../features/admin/presentation/admin_verification_list_screen.dart';
import '../../features/admin/presentation/admin_claim_review_screen.dart';
import '../../features/admin/presentation/admin_profit_distribution_screen.dart';
import '../../features/notifications/presentation/notification_list_screen.dart';
import '../../features/startups/presentation/my_startups_screen.dart';
import '../../features/profile/presentation/verification_screen.dart';
import '../../features/landing/presentation/landing_screen.dart';

/// Keeps shell routes blank until the auth session has been restored, so
/// role-dependent navigation never builds with a null/unknown user.
class _AuthShellGate extends ConsumerWidget {
  final Widget child;

  const _AuthShellGate({required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authNotifierProvider);
    if (auth.isLoading || auth.user == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: SizedBox.shrink(),
      );
    }
    return MainLayout(child: child);
  }
}

class RouterNotifier extends ChangeNotifier {
  AuthState _authState;

  RouterNotifier(this._authState);

  AuthState get authState => _authState;

  void update(AuthState newState) {
    _authState = newState;
    notifyListeners();
  }
}

final routerNotifierProvider = ChangeNotifierProvider<RouterNotifier>((ref) {
  final notifier = RouterNotifier(ref.read(authNotifierProvider));
  ref.listen<AuthState>(authNotifierProvider, (_, next) {
    notifier.update(next);
  });
  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final routerNotifier = ref.read(routerNotifierProvider);
  final onboardingController = ref.read(onboardingControllerProvider);

  return GoRouter(
    initialLocation: kIsWeb ? RouteNames.landing : RouteNames.splash,
    refreshListenable: Listenable.merge([routerNotifier, onboardingController]),
    redirect: (context, state) {
      final authState = routerNotifier.authState;
      final isAuthenticated = authState.user != null;
      final isLoading = authState.isLoading;
      final hasSeenOnboarding = onboardingController.hasSeenOnboarding;
      final path = state.matchedLocation;

      final authPaths = [
        RouteNames.login,
        RouteNames.register,
        RouteNames.forgotPassword,
      ];

      // Web keeps the marketing landing page as a public root route.
      if (kIsWeb && path == RouteNames.landing) {
        return null;
      }

      // Splash and onboarding own their navigation; do not bounce them back
      // while the session or intro animation is resolving.
      if (path == RouteNames.splash || path == RouteNames.onboarding) {
        return null;
      }

      // Mobile never uses the marketing page as an entry point.
      if (!kIsWeb && path == RouteNames.landing) {
        if (!hasSeenOnboarding) return RouteNames.splash;
        return isAuthenticated ? RouteNames.dashboard : RouteNames.login;
      }

      // Mobile first launch: intro must be completed before protected routes.
      if (!kIsWeb && !hasSeenOnboarding) {
        return RouteNames.onboarding;
      }

      // While auth is loading stay put
      if (isLoading) return null;

      // Not authenticated → login
      if (!isAuthenticated && !authPaths.contains(path)) {
        return RouteNames.login;
      }

      // Authenticated on auth pages → dashboard
      if (isAuthenticated && authPaths.contains(path)) {
        return RouteNames.dashboard;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.landing,
        builder: (_, __) => const LandingScreen(),
      ),
      GoRoute(
        path: RouteNames.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.verification,
        builder: (_, __) => const VerificationScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => _AuthShellGate(child: child),
        routes: [
          GoRoute(
            path: RouteNames.dashboard,
            builder: (context, state) => const DashboardRouter(),
          ),
          GoRoute(
            path: RouteNames.startupList,
            builder: (_, __) => const StartupListScreen(),
          ),
          GoRoute(
            path: RouteNames.myStartups,
            builder: (_, __) => const MyStartupsScreen(),
          ),
          GoRoute(
            path: RouteNames.createStartup,
            builder: (_, __) => const CreateStartupScreen(),
          ),
          GoRoute(
            path: RouteNames.myInvestments,
            builder: (_, __) => const MyInvestmentsScreen(),
          ),
          GoRoute(
            path: '/blockchain-explorer',
            builder: (_, __) => const BlockchainExplorerScreen(),
          ),
          GoRoute(
            path: RouteNames.explorer,
            builder: (_, __) => const BlockchainExplorerScreen(),
          ),
          GoRoute(
            path: RouteNames.profile,
            builder: (_, __) => const ProfileScreenRedesign(),
          ),
          GoRoute(
            path: RouteNames.notifications,
            builder: (_, __) => const NotificationListScreen(),
          ),
          GoRoute(
            path: '/admin/pending',
            builder: (_, __) => const AdminStartupListScreen(),
          ),
          GoRoute(
            path: '/admin/startups/:startupId',
            pageBuilder: (context, state) {
              final startupId = state.pathParameters['startupId']!;
              return CustomTransitionPage(
                key: state.pageKey,
                child: AdminStartupDetailScreen(startupId: startupId),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                  return SlideTransition(
                    position: animation.drive(
                      Tween<Offset>(
                        begin: const Offset(0, 0.1),
                        end: Offset.zero,
                      ).chain(CurveTween(curve: Curves.easeOutCubic)),
                    ),
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
              );
            },
          ),
          GoRoute(
            path: RouteNames.adminPaymentReview,
            builder: (_, __) => const AdminPaymentReviewScreen(),
          ),
          GoRoute(
            path: RouteNames.adminPaymentDetail,
            builder: (context, state) {
              final submissionId = state.pathParameters['submissionId']!;
              return AdminPaymentDetailScreen(submissionId: submissionId);
            },
          ),
          GoRoute(
            path: RouteNames.adminPaymentSettings,
            builder: (_, __) => const AdminPaymentSettingsScreen(),
          ),
          GoRoute(
            path: RouteNames.adminVerifications,
            builder: (_, __) => const AdminVerificationListScreen(),
          ),
          GoRoute(
            path: RouteNames.adminClaimReview,
            builder: (_, __) => const AdminClaimReviewScreen(),
          ),
          GoRoute(
            path: RouteNames.adminProfitDistribution,
            builder: (_, __) => const AdminProfitDistributionScreen(),
          ),
          GoRoute(
            path: '/startups/:startupId',
            pageBuilder: (context, state) {
              final startupId = state.pathParameters['startupId']!;
              return CustomTransitionPage(
                key: state.pageKey,
                child: StartupDetailScreen(startupId: startupId),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                  return SlideTransition(
                    position: animation.drive(
                      Tween<Offset>(
                        begin: const Offset(0, 0.1),
                        end: Offset.zero,
                      ).chain(CurveTween(curve: Curves.easeOutCubic)),
                    ),
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
              );
            },
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) => EditStartupScreen(
                  startupId: state.pathParameters['startupId']!,
                ),
              ),
              GoRoute(
                path: 'rounds',
                builder: (_, state) => StartupDetailScreen(
                  startupId: state.pathParameters['startupId']!,
                ),
              ),
              GoRoute(
                path: 'rounds/create',
                builder: (_, state) => CreateRoundScreen(
                  startupId: state.pathParameters['startupId']!,
                ),
              ),
              GoRoute(
                path: 'rounds/:roundId',
                builder: (_, state) => RoundDetailScreen(
                  startupId: state.pathParameters['startupId']!,
                  roundId: state.pathParameters['roundId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'invest',
                    builder: (_, state) => InvestScreen(
                      startupId: state.pathParameters['startupId']!,
                      roundId: state.pathParameters['roundId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.error}')),
    ),
  );
});
