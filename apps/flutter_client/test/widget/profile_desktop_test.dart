import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/auth/data/auth_repository.dart';
import 'package:funderaa/features/auth/domain/auth_notifier.dart';
import 'package:funderaa/features/auth/domain/auth_state.dart';
import 'package:funderaa/features/investments/domain/investment_notifier.dart';
import 'package:funderaa/features/profile/data/profile_repository.dart';
import 'package:funderaa/features/profile/domain/profile_notifier.dart';
import 'package:funderaa/features/profile/presentation/profile_screen_redesign.dart';
import 'package:funderaa/features/startups/domain/startup_notifier.dart';
import 'package:funderaa/features/admin/domain/admin_notifier.dart';
import 'package:funderaa/shared/enums/startup_status.dart';
import 'package:funderaa/shared/enums/user_role.dart';
import 'package:funderaa/shared/enums/verification_status.dart';
import 'package:funderaa/shared/models/investment_model.dart';
import 'package:funderaa/shared/models/startup_model.dart';
import 'package:funderaa/shared/models/user_model.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ControllableAuthNotifier extends AuthNotifier {
  _ControllableAuthNotifier() : super(_FakeAuthRepository());

  void emit(AuthState newState) => state = newState;
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel _founder() => UserModel(
      uid: 'CYJUkqD9qzdjzGvfLx2yj3sfPou2',
      email: 'tayyabmu8@gmail.com',
      displayName: 'Tayyab',
      role: UserRole.entrepreneur,
      isVerified: false,
      verificationStatus: VerificationStatus.unverified,
      createdAt: DateTime(2026, 9, 24),
      updatedAt: DateTime.now().subtract(const Duration(days: 60)),
    );

StartupModel _approvedStartup() => StartupModel(
      id: 's1',
      founderId: 'CYJUkqD9qzdjzGvfLx2yj3sfPou2',
      founderName: 'Tayyab',
      name: 'Acme AI',
      description: 'AI platform',
      industry: 'Technology',
      teamSize: 4,
      status: StartupStatus.approved,
      startupNumber: 'FDR-000001',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 2),
    );

Future<void> _pumpProfile(
  WidgetTester tester, {
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = _ControllableAuthNotifier()
    ..emit(AuthState(user: _founder(), isLoading: false));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith((ref) => auth),
        profileNotifierProvider.overrideWith(
          (ref) => ProfileNotifier(_FakeProfileRepository(), ref),
        ),
        myInvestmentsProvider.overrideWith(
          (ref, investorId) =>
              Stream<List<InvestmentModel>>.value(const <InvestmentModel>[]),
        ),
        founderStartupsProvider.overrideWith(
          (ref, founderId) =>
              Stream<List<StartupModel>>.value([_approvedStartup()]),
        ),
        pendingStartupsAdminProvider.overrideWith(
          (ref) => Stream<List<StartupModel>>.value(const <StartupModel>[]),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: ProfileScreenRedesign()),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Profile desktop workspace renders clean 2-column SaaS layout',
      (tester) async {
    final clipboardCalls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      clipboardCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await _pumpProfile(tester, size: const Size(1440, 900));

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('profile-desktop-workspace')),
      findsOneWidget,
    );

    expect(find.text('Tayyab'), findsWidgets);
    expect(find.text('tayyabmu8@gmail.com'), findsWidgets);
    expect(find.text('Founder'), findsWidgets);
    expect(find.text('Unverified'), findsOneWidget);
    expect(find.text('Joined Sep 24, 2026'), findsOneWidget);
    expect(find.textContaining('Updated '), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);

    expect(find.text('Account Summary'), findsOneWidget);
    expect(find.text('Not verified'), findsOneWidget);
    expect(
      find.text('CYJUkqD9qzdjzGvfLx2yj3sfPou2'),
      findsOneWidget,
    );
    expect(find.text('Verify Your Identity'), findsOneWidget);
    expect(find.text('Start Verification'), findsOneWidget);

    expect(find.text('Professional Overview'), findsOneWidget);
    expect(find.text('My Startups'), findsOneWidget);
    expect(find.text('Create Startup'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Conditionals'), findsOneWidget);
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    expect(find.text('Security & Preferences'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Two-Factor Authentication'), findsOneWidget);
    expect(find.text('Extra account security'), findsOneWidget);
    expect(find.text('Push Notifications'), findsOneWidget);

    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Help Center'), findsOneWidget);
    expect(find.text('Contact Support'), findsOneWidget);
    expect(find.text('Support Tickets'), findsOneWidget);
    expect(find.text('View your request history'), findsOneWidget);
    expect(find.text('Legal & Compliance'), findsOneWidget);
    expect(find.text('Terms of Service'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Risk Disclosures'), findsOneWidget);

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('copy-user-id-button')));
    await tester.pump();
    expect(
      clipboardCalls.any(
        (call) =>
            call.method == 'Clipboard.setData' &&
            (call.arguments as Map?)?['text'] == 'CYJUkqD9qzdjzGvfLx2yj3sfPou2',
      ),
      isTrue,
    );
    expect(find.text('User ID copied to clipboard'), findsOneWidget);

    final twoFactorFinder =
        find.byKey(const ValueKey('desktop-two-factor-switch'));
    final notificationsFinder =
        find.byKey(const ValueKey('desktop-notifications-switch'));
    expect(tester.widget<Switch>(twoFactorFinder).value, isFalse);
    expect(tester.widget<Switch>(notificationsFinder).value, isTrue);

    await tester.tap(twoFactorFinder);
    await tester.pump();
    expect(tester.widget<Switch>(twoFactorFinder).value, isTrue);

    await tester.tap(notificationsFinder);
    await tester.pump();
    expect(tester.widget<Switch>(notificationsFinder).value, isFalse);

    await tester.tap(find.byKey(const ValueKey('desktop-edit-profile-button')));
    await tester.pump();
    expect(find.text('Profile Details'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.text('Profile Details'), findsNothing);

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Profile mobile layout is unchanged below the desktop breakpoint',
      (tester) async {
    await _pumpProfile(tester, size: const Size(390, 844));

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('profile-desktop-workspace')),
      findsNothing,
    );
    expect(find.text('Edit Profile'), findsNothing);
    expect(find.text('Tayyab'), findsWidgets);
    expect(find.text('Account Summary'), findsOneWidget);

    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -900),
    );
    await tester.pump();
    expect(find.text('SECURITY & PREFERENCES'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });
}
