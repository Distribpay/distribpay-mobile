class UnlockResult {
  final int amount;
  final double penaltyPercent;
  final int availableInHours;
  final bool pending;

  UnlockResult({
    required this.amount,
    required this.penaltyPercent,
    required this.availableInHours,
    required this.pending,
  });

  factory UnlockResult.pending({
    required int amount,
    required double penaltyPercent,
    required int availableInHours,
  }) {
    return UnlockResult(
      amount: amount,
      penaltyPercent: penaltyPercent,
      availableInHours: availableInHours,
      pending: true,
    );
  }
}
