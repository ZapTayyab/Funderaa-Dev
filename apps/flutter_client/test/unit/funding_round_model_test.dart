import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/shared/enums/round_status.dart';
import 'package:funderaa/shared/models/funding_round_model.dart';

FundingRoundModel _round({
  required double raisedAmount,
  double targetAmount = 100,
  RoundStatus status = RoundStatus.open,
}) =>
    FundingRoundModel(
      id: 'round-1',
      startupId: 's1',
      startupName: 'Acme AI',
      founderId: 'founder-1',
      title: 'Test Round',
      targetAmount: targetAmount,
      raisedAmount: raisedAmount,
      minInvestment: 10,
      status: status,
      deadline: DateTime.now().add(const Duration(days: 30)),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 2),
      investorCount: 0,
    );

void main() {
  group('FundingRoundModel.isOpen', () {
    test('is open while below target', () {
      expect(_round(raisedAmount: 99).isOpen, isTrue);
    });

    test('is closed at exactly 100% funded', () {
      final round = _round(raisedAmount: 100);
      expect(round.isFullyFunded, isTrue);
      expect(round.isOpen, isFalse);
    });

    test('is closed when raised above target', () {
      final round = _round(raisedAmount: 3000);
      expect(round.isFullyFunded, isTrue);
      expect(round.isOpen, isFalse);
    });

    test('is closed when status is closed', () {
      final round = _round(raisedAmount: 50, status: RoundStatus.closed);
      expect(round.isOpen, isFalse);
    });
  });
}
