import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/features/investments/domain/ownership_calculator.dart';

void main() {
  group('OwnershipCalculator.percent', () {
    test('calculates share of raised funds', () {
      expect(
        OwnershipCalculator.percent(
          investmentAmount: 1000,
          raisedAmount: 3000,
        ),
        closeTo(33.333333, 0.000001),
      );
    });

    test('sole investor owns the full raised amount', () {
      expect(
        OwnershipCalculator.percent(
          investmentAmount: 10,
          raisedAmount: 10,
        ),
        100,
      );
    });

    test('returns zero when raised amount is zero', () {
      expect(
        OwnershipCalculator.percent(
          investmentAmount: 10,
          raisedAmount: 0,
        ),
        0,
      );
    });

    test('clamps investment above raised amount to 100 percent', () {
      expect(
        OwnershipCalculator.percent(
          investmentAmount: 20,
          raisedAmount: 10,
        ),
        100,
      );
    });
  });

  group('OwnershipCalculator.basisPoints', () {
    test('floors fractional basis points', () {
      expect(
        OwnershipCalculator.basisPoints(
          investmentAmount: 1000,
          raisedAmount: 3000,
        ),
        3333,
      );
    });

    test('returns full basis points for sole investor', () {
      expect(
        OwnershipCalculator.basisPoints(
          investmentAmount: 10,
          raisedAmount: 10,
        ),
        10000,
      );
    });

    test('returns zero when raised amount is zero', () {
      expect(
        OwnershipCalculator.basisPoints(
          investmentAmount: 10,
          raisedAmount: 0,
        ),
        0,
      );
    });
  });
}
