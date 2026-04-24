class GroupContributionOverviewModel {
  final GroupContributionOverviewGroup group;
  final GroupContributionOverviewCycle? currentCycle;
  final GroupContributionOverviewCycle? nextCycle;
  final GroupContributionOverviewMember? myContribution;
  final GroupContributionOverviewStats stats;
  final List<GroupContributionOverviewMember> members;
  final GroupContributionOverviewActions actions;

  const GroupContributionOverviewModel({
    required this.group,
    required this.currentCycle,
    required this.nextCycle,
    required this.myContribution,
    required this.stats,
    required this.members,
    required this.actions,
  });

  factory GroupContributionOverviewModel.fromJson(Map<String, dynamic> json) {
    return GroupContributionOverviewModel(
      group: GroupContributionOverviewGroup.fromJson(
        Map<String, dynamic>.from(json['group'] ?? const {}),
      ),
      currentCycle: json['currentCycle'] == null
          ? null
          : GroupContributionOverviewCycle.fromJson(
              Map<String, dynamic>.from(json['currentCycle']),
            ),
      nextCycle: json['nextCycle'] == null
          ? null
          : GroupContributionOverviewCycle.fromJson(
              Map<String, dynamic>.from(json['nextCycle']),
            ),
      myContribution: json['myContribution'] == null
          ? null
          : GroupContributionOverviewMember.fromJson(
              Map<String, dynamic>.from(json['myContribution']),
            ),
      stats: GroupContributionOverviewStats.fromJson(
        Map<String, dynamic>.from(json['stats'] ?? const {}),
      ),
      members: (json['members'] as List? ?? const [])
          .map(
            (e) => GroupContributionOverviewMember.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      actions: GroupContributionOverviewActions.fromJson(
        Map<String, dynamic>.from(json['actions'] ?? const {}),
      ),
    );
  }
}

class GroupContributionOverviewGroup {
  final String groupId;
  final String name;
  final String type;
  final String status;
  final String myRole;
  final int contributionAmount;
  final int payoutAmountPerCycle;
  final String releaseMode;
  final bool scheduleConfigured;

  const GroupContributionOverviewGroup({
    required this.groupId,
    required this.name,
    required this.type,
    required this.status,
    required this.myRole,
    required this.contributionAmount,
    required this.payoutAmountPerCycle,
    required this.releaseMode,
    required this.scheduleConfigured,
  });

  factory GroupContributionOverviewGroup.fromJson(Map<String, dynamic> json) {
    return GroupContributionOverviewGroup(
      groupId: (json['groupId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      myRole: (json['myRole'] ?? '').toString(),
      contributionAmount: _asInt(json['contributionAmount']),
      payoutAmountPerCycle: _asInt(json['payoutAmountPerCycle']),
      releaseMode: (json['releaseMode'] ?? 'AUTO').toString(),
      scheduleConfigured: json['scheduleConfigured'] == true,
    );
  }
}

class GroupContributionOverviewCycle {
  final String cycleId;
  final int cycleNumber;
  final String status;
  final DateTime? openAt;
  final DateTime? closeAt;
  final DateTime? readyAt;
  final DateTime? releasedAt;
  final int contributionAmount;
  final int totalExpectedAmount;
  final int totalCollectedAmount;
  final int expectedParticipants;
  final String beneficiaryUserId;
  final String beneficiaryName;
  final String beneficiaryPublicId;
  final String? releaseMode;
  final DateTime? scheduledForDate;
  final String? cycleLabel;

  const GroupContributionOverviewCycle({
    required this.cycleId,
    required this.cycleNumber,
    required this.status,
    required this.openAt,
    required this.closeAt,
    required this.readyAt,
    required this.releasedAt,
    required this.contributionAmount,
    required this.totalExpectedAmount,
    required this.totalCollectedAmount,
    required this.expectedParticipants,
    required this.beneficiaryUserId,
    required this.beneficiaryName,
    required this.beneficiaryPublicId,
    required this.releaseMode,
    required this.scheduledForDate,
    required this.cycleLabel,
  });

  factory GroupContributionOverviewCycle.fromJson(Map<String, dynamic> json) {
    return GroupContributionOverviewCycle(
      cycleId: (json['cycleId'] ?? '').toString(),
      cycleNumber: _asInt(json['cycleNumber']),
      status: (json['status'] ?? '').toString(),
      openAt: _parseDate(json['openAt']),
      closeAt: _parseDate(json['closeAt']),
      readyAt: _parseDate(json['readyAt']),
      releasedAt: _parseDate(json['releasedAt']),
      contributionAmount: _asInt(json['contributionAmount']),
      totalExpectedAmount: _asInt(json['totalExpectedAmount']),
      totalCollectedAmount: _asInt(json['totalCollectedAmount']),
      expectedParticipants: _asInt(json['expectedParticipants']),
      beneficiaryUserId: (json['beneficiaryUserId'] ?? '').toString(),
      beneficiaryName: (json['beneficiaryName'] ?? '').toString(),
      beneficiaryPublicId: (json['beneficiaryPublicId'] ?? '').toString(),
      releaseMode: json['releaseMode']?.toString(),
      scheduledForDate: _parseDate(json['scheduledForDate']),
      cycleLabel: json['cycleLabel']?.toString(),
    );
  }
}

class GroupContributionOverviewContribution {
  final String contributionId;
  final int amount;
  final String currency;
  final DateTime? confirmedAt;
  final String? channel;
  final String? source;

  const GroupContributionOverviewContribution({
    required this.contributionId,
    required this.amount,
    required this.currency,
    required this.confirmedAt,
    required this.channel,
    required this.source,
  });

  factory GroupContributionOverviewContribution.fromJson(
    Map<String, dynamic> json,
  ) {
    return GroupContributionOverviewContribution(
      contributionId: (json['contributionId'] ?? '').toString(),
      amount: _asInt(json['amount']),
      currency: (json['currency'] ?? 'XOF').toString(),
      confirmedAt: _parseDate(json['confirmedAt']),
      channel: json['channel']?.toString(),
      source: json['source']?.toString(),
    );
  }
}

class GroupContributionOverviewMember {
  final String userId;
  final String role;
  final String fullName;
  final String publicId;
  final bool paid;
  final String contributionState;
  final GroupContributionOverviewContribution? contribution;

  /// ✅ nouveaux champs pour gérer le paiement partiel réel
  final int paidAmount;
  final int remainingAmount;
  final int expectedAmount;
  final DateTime? lastPaymentAt;

  const GroupContributionOverviewMember({
    required this.userId,
    required this.role,
    required this.fullName,
    required this.publicId,
    required this.paid,
    required this.contributionState,
    required this.contribution,
    required this.paidAmount,
    required this.remainingAmount,
    required this.expectedAmount,
    required this.lastPaymentAt,
  });

  factory GroupContributionOverviewMember.fromJson(Map<String, dynamic> json) {
    final contribution = json['contribution'] == null
        ? null
        : GroupContributionOverviewContribution.fromJson(
            Map<String, dynamic>.from(json['contribution']),
          );

    final paidAmount = _firstInt(
      [
        json['paidAmount'],
        json['paid_amount'],
        json['amountPaid'],
        json['amount_paid'],
        json['totalPaid'],
        json['total_paid'],
        contribution?.amount,
      ],
      fallback: 0,
    );

    final expectedAmount = _firstInt(
      [
        json['expectedAmount'],
        json['expected_amount'],
        json['contributionAmount'],
        json['contribution_amount'],
      ],
      fallback: 0,
    );

    final remainingAmount = _firstInt(
      [
        json['remainingAmount'],
        json['remaining_amount'],
        json['amountRemaining'],
        json['amount_remaining'],
      ],
      fallback: expectedAmount > paidAmount ? expectedAmount - paidAmount : 0,
    );

    final contributionStateRaw =
        (json['contributionState'] ?? json['state'] ?? '').toString();

    final computedPaid =
        json['paid'] == true || paidAmount > 0 && remainingAmount <= 0;

    return GroupContributionOverviewMember(
      userId: (json['userId'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      publicId: (json['publicId'] ?? '').toString(),
      paid: computedPaid,
      contributionState: contributionStateRaw,
      contribution: contribution,
      paidAmount: paidAmount < 0 ? 0 : paidAmount,
      remainingAmount: remainingAmount < 0 ? 0 : remainingAmount,
      expectedAmount: expectedAmount < 0 ? 0 : expectedAmount,
      lastPaymentAt: _parseDate(
        json['lastPaymentAt'] ??
            json['last_payment_at'] ??
            json['latestPaymentAt'] ??
            json['latest_payment_at'] ??
            contribution?.confirmedAt?.toIso8601String(),
      ),
    );
  }
}

class GroupContributionOverviewStats {
  final int totalMembers;
  final int paidCount;
  final int pendingCount;
  final int lateCount;

  const GroupContributionOverviewStats({
    required this.totalMembers,
    required this.paidCount,
    required this.pendingCount,
    required this.lateCount,
  });

  factory GroupContributionOverviewStats.fromJson(Map<String, dynamic> json) {
    return GroupContributionOverviewStats(
      totalMembers: _asInt(json['totalMembers']),
      paidCount: _asInt(json['paidCount']),
      pendingCount: _asInt(json['pendingCount']),
      lateCount: _asInt(json['lateCount']),
    );
  }
}

class GroupContributionOverviewActions {
  final bool canPayCurrentContribution;
  final bool canAdminConfirm;
  final bool canSeeUpcomingCycle;

  const GroupContributionOverviewActions({
    required this.canPayCurrentContribution,
    required this.canAdminConfirm,
    required this.canSeeUpcomingCycle,
  });

  factory GroupContributionOverviewActions.fromJson(Map<String, dynamic> json) {
    return GroupContributionOverviewActions(
      canPayCurrentContribution: json['canPayCurrentContribution'] == true,
      canAdminConfirm: json['canAdminConfirm'] == true,
      canSeeUpcomingCycle: json['canSeeUpcomingCycle'] == true,
    );
  }
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value.toString()) ?? fallback;
}

int _firstInt(List<dynamic> values, {int fallback = 0}) {
  for (final value in values) {
    final parsed = _asInt(value, fallback: fallback);
    if (value != null) return parsed;
  }
  return fallback;
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  final raw = value.toString().trim();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}
