import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/auth/data/auth_repository.dart';
import 'package:funderaa/features/auth/domain/auth_notifier.dart';
import 'package:funderaa/features/auth/domain/auth_state.dart';
import 'package:funderaa/features/dashboard/presentation/dashboard_router.dart';
import 'package:funderaa/features/notifications/domain/notification_notifier.dart';
import 'package:funderaa/features/startups/domain/startup_notifier.dart';
import 'package:funderaa/shared/enums/startup_status.dart';
import 'package:funderaa/shared/enums/user_role.dart';
import 'package:funderaa/shared/models/funding_round_model.dart';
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

UserModel _founder() => UserModel(
      uid: 'founder-1',
      email: 'founder@example.com',
      displayName: 'Tayyab Founder',
      role: UserRole.entrepreneur,
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

void main() {
  testWidgets(
      'DashboardRouter switches to founder dashboard after auth restore',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 730);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _ControllableAuthNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((ref) => auth),
          unreadNotificationsCountProvider.overrideWith(
            (ref) => Stream<int>.value(0),
          ),
          founderStartupsProvider.overrideWith(
            (ref, founderId) =>
                Stream<List<StartupModel>>.value(const <StartupModel>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Row(
            children: [
              SizedBox(width: 252),
              Expanded(child: DashboardRouter()),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Founder Dashboard'), findsNothing);

    auth.emit(
      AuthState(user: _founder(), isLoading: false),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.text('Founder Dashboard'), findsOneWidget);
    expect(find.text('Raise Capital'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Founder desktop dashboard renders with startup data on desktop',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 730);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _ControllableAuthNotifier()
      ..emit(AuthState(user: _founder(), isLoading: false));
    final startup = StartupModel(
      id: 's1',
      founderId: 'founder-1',
      founderName: 'Tayyab Founder',
      name: 'Acme AI',
      description: 'AI platform',
      industry: 'Technology',
      teamSize: 4,
      status: StartupStatus.approved,
      startupNumber: 'FDR-000001',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 2),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((ref) => auth),
          unreadNotificationsCountProvider.overrideWith(
            (ref) => Stream<int>.value(0),
          ),
          founderStartupsProvider.overrideWith(
            (ref, founderId) => Stream<List<StartupModel>>.value([startup]),
          ),
          startupRoundsProvider.overrideWith(
            (ref, startupId) => Stream<List<FundingRoundModel>>.value(
                const <FundingRoundModel>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Row(
            children: [
              SizedBox(width: 252),
              Expanded(child: DashboardRouter()),
            ],
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Founder Dashboard'), findsOneWidget);
    expect(find.text('Profit Distribution'), findsOneWidget);
    expect(find.text('Acme AI'), findsWidgets);

    await tester.pump(const Duration(seconds: 5));
  });
}
