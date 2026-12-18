class OwnershipCalculator {
  const OwnershipCalculator._();

  static double percent({
    required double investmentAmount,
    required double raisedAmount,
  }) {
    if (investmentAmount <= 0 || raisedAmount <= 0) return 0;
    return ((investmentAmount / raisedAmount) * 100).clamp(0, 100).toDouble();
  }

  static int basisPoints({
    required double investmentAmount,
    required double raisedAmount,
  }) {
    if (investmentAmount <= 0 || raisedAmount <= 0) return 0;
    return ((investmentAmount * 10000) / raisedAmount)
        .floor()
        .clamp(0, 10000)
        .toInt();
  }
}
