import '../../data/models/group_contribution_overview_model.dart';
import '../models/group_member_contribution_progress.dart';

class GroupContributionProgressResolver {
  const GroupContributionProgressResolver._();

  static List<GroupMemberContributionProgress> resolve({
    required List<GroupContributionOverviewMember> members,
    required int expectedAmount,
  }) {
    return members.map((member) {
      final safeExpected = _resolveExpectedAmount(
        member: member,
        fallbackExpectedAmount: expectedAmount,
      );

      final paidAmount = _resolvePaidAmount(member);
      final remainingAmount = _resolveRemainingAmount(
        member: member,
        expectedAmount: safeExpected,
        paidAmount: paidAmount,
      );

      final backendState = member.contributionState.trim().toUpperCase();

      final resolvedState = _resolveState(
        backendState: backendState,
        paidAmount: paidAmount,
        remainingAmount: remainingAmount,
      );

      return GroupMemberContributionProgress(
        userId: member.userId,
        fullName: member.fullName,
        publicId: member.publicId,
        role: member.role,
        expectedAmount: safeExpected,
        paidAmount: paidAmount,
        remainingAmount: remainingAmount,
        contributionState: resolvedState,
        lastPaymentAt: member.lastPaymentAt ?? member.contribution?.confirmedAt,
      );
    }).toList();
  }

  static int _resolveExpectedAmount({
    required GroupContributionOverviewMember member,
    required int fallbackExpectedAmount,
  }) {
    final candidate = member.expectedAmount;
    if (candidate > 0) return candidate;
    return fallbackExpectedAmount < 0 ? 0 : fallbackExpectedAmount;
  }

  static int _resolvePaidAmount(GroupContributionOverviewMember member) {
    final explicitPaid = member.paidAmount;
    if (explicitPaid > 0) return explicitPaid;

    final contributionAmount = member.contribution?.amount ?? 0;
    if (contributionAmount > 0) return contributionAmount;

    return 0;
  }

  static int _resolveRemainingAmount({
    required GroupContributionOverviewMember member,
    required int expectedAmount,
    required int paidAmount,
  }) {
    if (member.remainingAmount > 0) return member.remainingAmount;
    if (member.remainingAmount == 0 && paidAmount >= expectedAmount) return 0;

    final remaining = expectedAmount - paidAmount;
    return remaining < 0 ? 0 : remaining;
  }

  static String _resolveState({
    required String backendState,
    required int paidAmount,
    required int remainingAmount,
  }) {
    if (backendState == 'NO_ACTIVE_CYCLE') {
      return 'NO_ACTIVE_CYCLE';
    }

    if (backendState == 'PARTIAL') {
      return 'PARTIAL';
    }

    if (backendState == 'PARTIALLY_PAID') {
      return 'PARTIAL';
    }

    if (backendState == 'PARTIAL_PAYMENT') {
      return 'PARTIAL';
    }

    if (backendState == 'LATE' && paidAmount <= 0) {
      return 'LATE';
    }

    if (paidAmount <= 0) {
      return backendState == 'LATE' ? 'LATE' : 'UNPAID';
    }

    if (remainingAmount <= 0) {
      return 'PAID';
    }

    return 'PARTIAL';
  }
}
