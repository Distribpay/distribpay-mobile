class PenaltyResult {
  final double rate;
  final int penaltyAmount;
  final int netAmount;
  final bool valid;

  PenaltyResult({
    required this.rate,
    required this.penaltyAmount,
    required this.netAmount,
    required this.valid,
  });
}

class PenaltyCalculator {
  static PenaltyResult calculate(int amount) {
    // ❌ INTERDIT : moins de 1000
    if (amount < 1000) {
      return PenaltyResult(
        rate: 0,
        penaltyAmount: 0,
        netAmount: amount,
        valid: false,
      );
    }

    double rate;

    if (amount <= 5000) {
      rate = 0.05;
    } else if (amount <= 30000) {
      rate = 0.04;
    } else if (amount <= 80000) {
      rate = 0.035;
    } else if (amount <= 110000) {
      rate = 0.03;
    } else {
      rate = 0.025;
    }

    final penalty = (amount * rate).round();
    final net = amount - penalty;

    return PenaltyResult(
      rate: rate,
      penaltyAmount: penalty,
      netAmount: net,
      valid: true,
    );
  }
}
