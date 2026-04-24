class GroupMemberContributionProgress {
  final String userId;
  final String fullName;
  final String publicId;
  final String role;

  final int expectedAmount;
  final int paidAmount;
  final int remainingAmount;

  /// UNPAID / PARTIAL / PAID / LATE / NO_ACTIVE_CYCLE
  final String contributionState;

  final DateTime? lastPaymentAt;

  const GroupMemberContributionProgress({
    required this.userId,
    required this.fullName,
    required this.publicId,
    required this.role,
    required this.expectedAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.contributionState,
    required this.lastPaymentAt,
  });

  bool get isPaid => contributionState == 'PAID';
  bool get isPartial => contributionState == 'PARTIAL';
  bool get isUnpaid => contributionState == 'UNPAID';
}
