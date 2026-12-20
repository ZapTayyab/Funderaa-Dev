import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/auth/data/auth_repository.dart';
import 'package:funderaa/features/auth/domain/auth_notifier.dart';
import 'package:funderaa/features/auth/domain/auth_state.dart';
import 'package:funderaa/features/startups/domain/startup_notifier.dart';
import 'package:funderaa/features/startups/presentation/startup_detail_screen.dart';
import 'package:funderaa/shared/enums/round_status.dart';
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

UserModel _user({String uid = 'founder-1'}) => UserModel(
      uid: uid,
      email: 'founder@example.com',
      displayName: 'Tayyab Founder',
      role: UserRole.entrepreneur,
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

StartupModel _startup() => StartupModel(
      id: 's1',
      founderId: 'founder-1',
      founderName: 'Tayyab Founder',
      name: 'Acme AI',
      description:
          'Acme AI builds workflow automation tools for small businesses.',
      industry: 'Technology',
      website: 'https://www.acme-ai.example.com/',
      location: 'Lahore, Pakistan',
      teamSize: 6,
      status: StartupStatus.approved,
      startupNumber: 'FDR-000001',
      yearFounded: 2024,
      currentStage: 'Seed',
      monthlyRevenue: '\$12,500',
      customerCount: 48,
      targetAmount: 500000,
      equityOffered: 12.5,
      valuation: 4000000,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 2),
    );

List<FundingRoundModel> _rounds() => [
      FundingRoundModel(
        id: 'r1',
        startupId: 's1',
        startupName: 'Acme AI',
        founderId: 'founder-1',
        title: 'Seed Round',
        targetAmount: 500000,
        raisedAmount: 250000,
        minInvestment: 1000,
        status: RoundStatus.open,
        deadline: DateTime(2027, 6, 30),
        createdAt: DateTime(2026, 1, 3),
        updatedAt: DateTime(2026, 1, 4),
        investorCount: 14,
      ),
      FundingRoundModel(
        id: 'r2',
        startupId: 's1',
        startupName: 'Acme AI',
        founderId: 'founder-1',
        title:
            'Pre-Seed Round With A Very Long Descriptive Title To Stress Layout',
        targetAmount: 1000000000,
        raisedAmount: 1000000000,
        minInvestment: 500,
        status: RoundStatus.closed,
        deadline: DateTime(2025, 12, 31),
        createdAt: DateTime(2025, 1, 3),
        updatedAt: DateTime(2025, 12, 31),
        investorCount: 3,
      ),
    ];

Future<void> _pumpDetail(
  WidgetTester tester, {
  required Size size,
  required UserModel user,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = _ControllableAuthNotifier()
    ..emit(AuthState(user: user, isLoading: false));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith((ref) => auth),
        startupDetailProvider.overrideWith(
          (ref, startupId) => Stream<StartupModel?>.value(_startup()),
        ),
        startupRoundsProvider.overrideWith(
          (ref, startupId) => Stream<List<FundingRoundModel>>.value(_rounds()),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const StartupDetailScreen(startupId: 's1'),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  testWidgets('Startup detail renders cleanly on desktop for owner',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(1536, 730),
      user: _user(),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Startup Profile'), findsOneWidget);
    expect(find.text('Acme AI'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Company Vitals'), findsOneWidget);
    expect(find.text('Funding Rounds'), findsOneWidget);
    expect(find.text('AI Due Diligence'), findsOneWidget);
    expect(find.text('Seed Round'), findsOneWidget);
    expect(find.text('Add Funding Round'), findsOneWidget);
    expect(find.text('Edit Startup'), findsOneWidget);
    expect(find.text('Visit Website'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Startup detail renders without overflow on mobile for investor',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(390, 844),
      user: _user(uid: 'investor-9'),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Startup Profile'), findsOneWidget);
    expect(find.text('Acme AI'), findsOneWidget);
    expect(find.text('Funding Rounds'), findsOneWidget);
    expect(find.text('Visit Website'), findsOneWidget);
    expect(find.text('Add Funding Round'), findsNothing);
    expect(find.text('Edit Startup'), findsNothing);

    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -600));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('AI Due Diligence'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });
}
