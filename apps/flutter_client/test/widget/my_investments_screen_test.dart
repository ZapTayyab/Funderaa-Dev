import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/auth/data/auth_repository.dart';
import 'package:funderaa/features/auth/domain/auth_notifier.dart';
import 'package:funderaa/features/auth/domain/auth_state.dart';
import 'package:funderaa/features/funding_rounds/domain/round_notifier.dart';
import 'package:funderaa/features/investments/domain/investment_notifier.dart';
import 'package:funderaa/features/investments/presentation/my_investments_screen.dart';
import 'package:funderaa/features/notifications/domain/notification_notifier.dart';
import 'package:funderaa/shared/enums/round_status.dart';
import 'package:funderaa/shared/enums/user_role.dart';
import 'package:funderaa/shared/models/funding_round_model.dart';
import 'package:funderaa/shared/models/investment_model.dart';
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

UserModel _investor() => UserModel(
      uid: 'investor-1',
      email: 'investor@example.com',
      displayName: 'Test Investor',
      role: UserRole.investor,
      isVerified: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

InvestmentModel _investment() => InvestmentModel(
      id: 'investment-1',
      investorId: 'investor-1',
      investorName: 'Test Investor',
      startupId: 'startup-1',
      startupName: 'Acme AI',
      roundId: 'round-1',
      roundTitle: 'Seed Round',
      amount: 1000,
      status: InvestmentStatus.confirmed,
      createdAt: DateTime(2026, 1, 1),
      paymentStatus: 'approved',
      escrowStatus: 'held',
    );

FundingRoundModel _round() => FundingRoundModel(
      id: 'round-1',
      startupId: 'startup-1',
      startupName: 'Acme AI',
      founderId: 'founder-1',
      title: 'Seed Round',
      targetAmount: 5000,
      raisedAmount: 3000,
      minInvestment: 10,
      status: RoundStatus.closed,
      deadline: DateTime(2026, 12, 31),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 2),
      investorCount: 3,
    );

void main() {
  testWidgets('investor ownership is calculated from current round funding',
      (tester) async {
    tester.view.physicalSize = const Size(700, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _ControllableAuthNotifier()
      ..emit(AuthState(user: _investor(), isLoading: false));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((ref) => auth),
          myInvestmentsProvider.overrideWith(
            (ref, investorId) =>
                Stream<List<InvestmentModel>>.value([_investment()]),
          ),
          roundDetailProvider.overrideWith(
            (ref, roundId) => Stream<FundingRoundModel?>.value(_round()),
          ),
          unreadNotificationsCountProvider.overrideWith(
            (ref) => Stream<int>.value(0),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MyInvestmentsScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 5));

    expect(tester.takeException(), isNull);
    expect(find.text('Your ownership'), findsOneWidget);
    expect(find.text('33.33%'), findsOneWidget);
  });
}
