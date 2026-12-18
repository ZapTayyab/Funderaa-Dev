import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/auth/data/auth_repository.dart';
import 'package:funderaa/features/auth/domain/auth_notifier.dart';
import 'package:funderaa/features/auth/domain/auth_state.dart';
import 'package:funderaa/features/funding_rounds/domain/round_notifier.dart';
import 'package:funderaa/features/funding_rounds/presentation/round_detail_screen.dart';
import 'package:funderaa/shared/enums/round_status.dart';
import 'package:funderaa/shared/enums/user_role.dart';
import 'package:funderaa/shared/models/funding_round_model.dart';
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

UserModel _user(UserRole role) => UserModel(
      uid: 'user-1',
      email: 'user@example.com',
      displayName: 'Test User',
      role: role,
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

FundingRoundModel _round({
  String title = 'Test Round',
  RoundStatus status = RoundStatus.open,
  String? settlementStatus,
  double raisedAmount = 0,
}) =>
    FundingRoundModel(
      id: 'round-1',
      startupId: 's1',
      startupName: 'Acme AI',
      founderId: 'founder-1',
      title: title,
      targetAmount: 100,
      raisedAmount: raisedAmount,
      minInvestment: 720,
      status: status,
      deadline: DateTime(2026, 12, 31),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 2),
      investorCount: 0,
      settlementStatus: settlementStatus,
    );

Future<void> _pumpDetail(
  WidgetTester tester, {
  required Size size,
  required UserModel user,
  required FundingRoundModel round,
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
        roundDetailProvider.overrideWith(
          (ref, roundId) => Stream<FundingRoundModel?>.value(round),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const RoundDetailScreen(startupId: 's1', roundId: 'round-1'),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(seconds: 5));
}

void main() {
  testWidgets('Round detail renders compact desktop SaaS layout for investor',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(1440, 900),
      user: _user(UserRole.investor),
      round: _round(),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('round_detail_header')), findsOneWidget);
    expect(find.text('Test Round'), findsOneWidget);
    expect(find.text('Open'), findsNWidgets(2));
    expect(find.text('Funding Progress'), findsOneWidget);
    expect(find.text('Round Details'), findsOneWidget);
    expect(find.text('DETAILS'), findsNothing);

    expect(find.text('Raised'), findsOneWidget);
    expect(find.text('Target'), findsOneWidget);
    expect(find.text('Investors'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text(r'$0'), findsOneWidget);
    expect(find.text(r'$100'), findsNWidgets(2));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('0.0%'), findsNWidgets(2));

    expect(find.text('Minimum Investment'), findsOneWidget);
    expect(find.text('Remaining Allocation'), findsOneWidget);
    expect(find.text('Deadline'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text(r'$720'), findsOneWidget);
    expect(find.text('Dec 31, 2026'), findsOneWidget);
    expect(find.text(r'$0 of $100 target'), findsOneWidget);
    expect(
      find.text(r'$100 remaining until target is reached'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ElevatedButton, 'Invest Now'), findsOneWidget);
    expect(find.text('Release Funds'), findsNothing);

    final kpiKeys = [
      const ValueKey('round_kpi_raised'),
      const ValueKey('round_kpi_target'),
      const ValueKey('round_kpi_investors'),
      const ValueKey('round_kpi_progress'),
    ];
    final kpiRects = kpiKeys.map((key) => tester.getRect(find.byKey(key)));
    final firstRect = kpiRects.first;
    for (final rect in kpiRects) {
      expect(rect.top, closeTo(firstRect.top, 0.5));
      expect(rect.height, closeTo(108, 0.5));
      expect(rect.width, closeTo(firstRect.width, 0.5));
    }
    expect(kpiRects.last.right, lessThanOrEqualTo(1440));

    final progressRect =
        tester.getRect(find.byKey(const ValueKey('round_progress_card')));
    final detailsRect =
        tester.getRect(find.byKey(const ValueKey('round_details_card')));
    expect(progressRect.top, closeTo(detailsRect.top, 0.5));
    expect(progressRect.right, lessThan(detailsRect.left));
    expect(detailsRect.width, greaterThan(progressRect.width));
    final combinedWidth = progressRect.width + detailsRect.width;
    expect(progressRect.width / combinedWidth, closeTo(5 / 12, 0.02));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Round detail hides invest action for fully funded round',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(1440, 900),
      user: _user(UserRole.investor),
      round: _round(raisedAmount: 100),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Invest Now'), findsNothing);
  });

  testWidgets('Round detail desktop hides investor actions for founder',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(1440, 900),
      user: _user(UserRole.entrepreneur),
      round: _round(),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Funding Progress'), findsOneWidget);
    expect(find.text('Round Details'), findsOneWidget);
    expect(find.text('Invest Now'), findsNothing);
    expect(find.text('Release Funds'), findsNothing);
    expect(find.text('Funds have been released to startup'), findsNothing);
  });

  testWidgets('Round detail desktop exposes release action for admin',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(1440, 900),
      user: _user(UserRole.admin),
      round: _round(status: RoundStatus.closed),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Closed'), findsNWidgets(2));
    expect(
        find.widgetWithText(OutlinedButton, 'Release Funds'), findsOneWidget);
    expect(find.text('Invest Now'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Release Funds'));
    await tester.pumpAndSettle();
    expect(find.text('Release Funds?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Release Funds?'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Round detail desktop shows released notice for admin',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(1440, 900),
      user: _user(UserRole.admin),
      round: _round(
        status: RoundStatus.closed,
        settlementStatus: 'released',
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Closed'), findsNWidgets(2));
    expect(find.text('Release Funds'), findsNothing);
    expect(find.text('Funds have been released to startup'), findsOneWidget);
  });

  testWidgets('Round detail mobile layout remains unchanged below breakpoint',
      (tester) async {
    await _pumpDetail(
      tester,
      size: const Size(390, 844),
      user: _user(UserRole.investor),
      round: _round(),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Test Round'), findsOneWidget);
    expect(find.text('DETAILS'), findsOneWidget);
    expect(find.text('Minimum Investment'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('Deadline'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text(r'$720'), findsOneWidget);
    expect(find.text('Dec 31, 2026'), findsOneWidget);
    expect(
      find.text(r'Invest Now — Min $720'),
      findsOneWidget,
    );
    expect(find.text('Funding Progress'), findsNothing);
    expect(find.text('Round Details'), findsNothing);
    expect(find.byKey(const ValueKey('round_detail_kpi_row')), findsNothing);
    expect(find.byKey(const ValueKey('round_progress_card')), findsNothing);
    expect(find.byKey(const ValueKey('round_details_card')), findsNothing);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
