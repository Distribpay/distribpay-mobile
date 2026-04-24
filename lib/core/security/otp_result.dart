class OtpResult {
  final bool valid;
  final bool isBlocked;
  final int? retryInSeconds;
  final int? attemptsLeft;

  const OtpResult({
    required this.valid,
    this.isBlocked = false,
    this.retryInSeconds,
    this.attemptsLeft,
  });
}
