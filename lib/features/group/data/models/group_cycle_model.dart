class GroupCycleModel {
  final String cycleId;
  final int cycleNumber;
  final String status;

  final int contributionAmount;
  final int expectedParticipants;
  final int totalExpectedAmount;
  final int totalCollectedAmount;
  final int netBeneficiaryAmount;

  final String? beneficiaryUserId;
  final String? beneficiaryName;
  final String? beneficiaryPublicId;

  final String? currency;

  final DateTime? openAt;
  final DateTime? closeAt;
  final DateTime? scheduledForDate;
  final DateTime? readyAt;
  final DateTime? releasedAt;
  final DateTime? failedAt;
  final DateTime? cancelledAt;
  final DateTime? lastReminderAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? releaseMode;
  final String? reminderStage;
  final String? scheduledByUserId;
  final String? cycleLabel;
  final String? groupAccountId;
  final String? ledgerGroupId;
  final String? releasedBy;
  final String? notes;
  final String? lastError;

  final GroupCyclePayoutModel? payout;
  final GroupCycleFeesSnapshotModel? feesSnapshot;

  const GroupCycleModel({
    required this.cycleId,
    required this.cycleNumber,
    required this.status,
    required this.contributionAmount,
    required this.expectedParticipants,
    required this.totalExpectedAmount,
    required this.totalCollectedAmount,
    required this.netBeneficiaryAmount,
    this.beneficiaryUserId,
    this.beneficiaryName,
    this.beneficiaryPublicId,
    this.currency,
    this.openAt,
    this.closeAt,
    this.scheduledForDate,
    this.readyAt,
    this.releasedAt,
    this.failedAt,
    this.cancelledAt,
    this.lastReminderAt,
    this.createdAt,
    this.updatedAt,
    this.releaseMode,
    this.reminderStage,
    this.scheduledByUserId,
    this.cycleLabel,
    this.groupAccountId,
    this.ledgerGroupId,
    this.releasedBy,
    this.notes,
    this.lastError,
    this.payout,
    this.feesSnapshot,
  });

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.round();

    final raw = value.toString().trim();
    if (raw.isEmpty) return fallback;

    return int.tryParse(raw) ?? fallback;
  }

  static double _asDouble(dynamic value, {double fallback = 0}) {
    if (value == null) return fallback;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();

    final raw = value.toString().trim();
    if (raw.isEmpty) return fallback;

    return double.tryParse(raw) ?? fallback;
  }

  static String? _asNullableString(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return null;

    return text;
  }

  static String _asString(dynamic value, {String fallback = ''}) {
    return _asNullableString(value) ?? fallback;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) return value;

    final raw = value.toString().trim();
    if (raw.isEmpty) return null;

    final lower = raw.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return null;

    return DateTime.tryParse(raw);
  }

  static dynamic _pick(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }
    return null;
  }

  static Map<String, dynamic>? _pickMap(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    final raw = _pick(json, keys);

    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);

    return null;
  }

  factory GroupCycleModel.fromJson(Map<String, dynamic> json) {
    final payoutMap = _pickMap(json, ['payout']);
    final feesMap = _pickMap(json, ['feesSnapshot', 'fees_snapshot']);
    final beneficiarySnapshot = _pickMap(
      json,
      ['beneficiarySnapshot', 'beneficiary_snapshot'],
    );

    return GroupCycleModel(
      cycleId: _asString(
        _pick(json, ['cycleId', 'cycle_id']),
      ),
      cycleNumber: _asInt(
        _pick(json, ['cycleNumber', 'cycle_number']),
      ),
      status: _asString(
        _pick(json, ['status']),
      ),
      contributionAmount: _asInt(
        _pick(json, ['contributionAmount', 'contribution_amount']) ??
            payoutMap?['contributionAmount'] ??
            payoutMap?['contribution_amount'],
      ),
      expectedParticipants: _asInt(
        _pick(json, ['expectedParticipants', 'expected_participants']),
      ),
      totalExpectedAmount: _asInt(
        _pick(json, ['totalExpectedAmount', 'total_expected_amount']) ??
            payoutMap?['grossAmount'] ??
            payoutMap?['gross_amount'],
      ),
      totalCollectedAmount: _asInt(
        _pick(json, ['totalCollectedAmount', 'total_collected_amount']),
      ),
      netBeneficiaryAmount: _asInt(
        _pick(json, ['netBeneficiaryAmount', 'net_beneficiary_amount']) ??
            payoutMap?['netBeneficiaryAmount'] ??
            payoutMap?['net_beneficiary_amount'],
      ),
      beneficiaryUserId: _asNullableString(
        _pick(json, ['beneficiaryUserId', 'beneficiary_user_id']),
      ),
      beneficiaryName: _asNullableString(
        _pick(json, ['beneficiaryName', 'beneficiary_name']) ??
            beneficiarySnapshot?['fullName'] ??
            beneficiarySnapshot?['full_name'] ??
            beneficiarySnapshot?['name'],
      ),
      beneficiaryPublicId: _asNullableString(
        _pick(json, ['beneficiaryPublicId', 'beneficiary_public_id']) ??
            beneficiarySnapshot?['dpId'] ??
            beneficiarySnapshot?['dp_id'] ??
            beneficiarySnapshot?['publicId'] ??
            beneficiarySnapshot?['public_id'],
      ),
      currency: _asNullableString(
        _pick(json, ['currency']),
      ),
      openAt: _parseDate(
        _pick(json, ['openAt', 'open_at']),
      ),
      closeAt: _parseDate(
        _pick(json, ['closeAt', 'close_at']),
      ),
      scheduledForDate: _parseDate(
        _pick(json, ['scheduledForDate', 'scheduled_for_date']),
      ),
      readyAt: _parseDate(
        _pick(json, ['readyAt', 'ready_at']),
      ),
      releasedAt: _parseDate(
        _pick(json, ['releasedAt', 'released_at']),
      ),
      failedAt: _parseDate(
        _pick(json, ['failedAt', 'failed_at']),
      ),
      cancelledAt: _parseDate(
        _pick(json, ['cancelledAt', 'cancelled_at']),
      ),
      lastReminderAt: _parseDate(
        _pick(json, ['lastReminderAt', 'last_reminder_at']),
      ),
      createdAt: _parseDate(
        _pick(json, ['createdAt', 'created_at']),
      ),
      updatedAt: _parseDate(
        _pick(json, ['updatedAt', 'updated_at']),
      ),
      releaseMode: _asNullableString(
        _pick(json, ['releaseMode', 'release_mode']),
      ),
      reminderStage: _asNullableString(
        _pick(json, ['reminderStage', 'reminder_stage']),
      ),
      scheduledByUserId: _asNullableString(
        _pick(json, ['scheduledByUserId', 'scheduled_by_user_id']),
      ),
      cycleLabel: _asNullableString(
        _pick(json, ['cycleLabel', 'cycle_label']),
      ),
      groupAccountId: _asNullableString(
        _pick(json, ['groupAccountId', 'group_account_id']),
      ),
      ledgerGroupId: _asNullableString(
        _pick(json, ['ledgerGroupId', 'ledger_group_id']),
      ),
      releasedBy: _asNullableString(
        _pick(json, ['releasedBy', 'released_by']),
      ),
      notes: _asNullableString(
        _pick(json, ['notes']),
      ),
      lastError: _asNullableString(
        _pick(json, ['lastError', 'last_error']),
      ),
      payout:
          payoutMap == null ? null : GroupCyclePayoutModel.fromJson(payoutMap),
      feesSnapshot: feesMap == null
          ? null
          : GroupCycleFeesSnapshotModel.fromJson(feesMap),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cycleId': cycleId,
      'cycleNumber': cycleNumber,
      'status': status,
      'contributionAmount': contributionAmount,
      'expectedParticipants': expectedParticipants,
      'totalExpectedAmount': totalExpectedAmount,
      'totalCollectedAmount': totalCollectedAmount,
      'netBeneficiaryAmount': netBeneficiaryAmount,
      'beneficiaryUserId': beneficiaryUserId,
      'beneficiaryName': beneficiaryName,
      'beneficiaryPublicId': beneficiaryPublicId,
      'currency': currency,
      'openAt': openAt?.toIso8601String(),
      'closeAt': closeAt?.toIso8601String(),
      'scheduledForDate': scheduledForDate?.toIso8601String(),
      'readyAt': readyAt?.toIso8601String(),
      'releasedAt': releasedAt?.toIso8601String(),
      'failedAt': failedAt?.toIso8601String(),
      'cancelledAt': cancelledAt?.toIso8601String(),
      'lastReminderAt': lastReminderAt?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'releaseMode': releaseMode,
      'reminderStage': reminderStage,
      'scheduledByUserId': scheduledByUserId,
      'cycleLabel': cycleLabel,
      'groupAccountId': groupAccountId,
      'ledgerGroupId': ledgerGroupId,
      'releasedBy': releasedBy,
      'notes': notes,
      'lastError': lastError,
      'payout': payout?.toJson(),
      'feesSnapshot': feesSnapshot?.toJson(),
    };
  }

  GroupCycleModel copyWith({
    String? cycleId,
    int? cycleNumber,
    String? status,
    int? contributionAmount,
    int? expectedParticipants,
    int? totalExpectedAmount,
    int? totalCollectedAmount,
    int? netBeneficiaryAmount,
    String? beneficiaryUserId,
    String? beneficiaryName,
    String? beneficiaryPublicId,
    String? currency,
    DateTime? openAt,
    DateTime? closeAt,
    DateTime? scheduledForDate,
    DateTime? readyAt,
    DateTime? releasedAt,
    DateTime? failedAt,
    DateTime? cancelledAt,
    DateTime? lastReminderAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? releaseMode,
    String? reminderStage,
    String? scheduledByUserId,
    String? cycleLabel,
    String? groupAccountId,
    String? ledgerGroupId,
    String? releasedBy,
    String? notes,
    String? lastError,
    GroupCyclePayoutModel? payout,
    GroupCycleFeesSnapshotModel? feesSnapshot,
  }) {
    return GroupCycleModel(
      cycleId: cycleId ?? this.cycleId,
      cycleNumber: cycleNumber ?? this.cycleNumber,
      status: status ?? this.status,
      contributionAmount: contributionAmount ?? this.contributionAmount,
      expectedParticipants: expectedParticipants ?? this.expectedParticipants,
      totalExpectedAmount: totalExpectedAmount ?? this.totalExpectedAmount,
      totalCollectedAmount: totalCollectedAmount ?? this.totalCollectedAmount,
      netBeneficiaryAmount: netBeneficiaryAmount ?? this.netBeneficiaryAmount,
      beneficiaryUserId: beneficiaryUserId ?? this.beneficiaryUserId,
      beneficiaryName: beneficiaryName ?? this.beneficiaryName,
      beneficiaryPublicId: beneficiaryPublicId ?? this.beneficiaryPublicId,
      currency: currency ?? this.currency,
      openAt: openAt ?? this.openAt,
      closeAt: closeAt ?? this.closeAt,
      scheduledForDate: scheduledForDate ?? this.scheduledForDate,
      readyAt: readyAt ?? this.readyAt,
      releasedAt: releasedAt ?? this.releasedAt,
      failedAt: failedAt ?? this.failedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      lastReminderAt: lastReminderAt ?? this.lastReminderAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      releaseMode: releaseMode ?? this.releaseMode,
      reminderStage: reminderStage ?? this.reminderStage,
      scheduledByUserId: scheduledByUserId ?? this.scheduledByUserId,
      cycleLabel: cycleLabel ?? this.cycleLabel,
      groupAccountId: groupAccountId ?? this.groupAccountId,
      ledgerGroupId: ledgerGroupId ?? this.ledgerGroupId,
      releasedBy: releasedBy ?? this.releasedBy,
      notes: notes ?? this.notes,
      lastError: lastError ?? this.lastError,
      payout: payout ?? this.payout,
      feesSnapshot: feesSnapshot ?? this.feesSnapshot,
    );
  }
}

class GroupCyclePayoutModel {
  final int grossAmount;
  final int netBeneficiaryAmount;

  const GroupCyclePayoutModel({
    required this.grossAmount,
    required this.netBeneficiaryAmount,
  });

  factory GroupCyclePayoutModel.fromJson(Map<String, dynamic> json) {
    return GroupCyclePayoutModel(
      grossAmount: GroupCycleModel._asInt(
        GroupCycleModel._pick(json, ['grossAmount', 'gross_amount']),
      ),
      netBeneficiaryAmount: GroupCycleModel._asInt(
        GroupCycleModel._pick(
          json,
          ['netBeneficiaryAmount', 'net_beneficiary_amount'],
        ),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'grossAmount': grossAmount,
      'netBeneficiaryAmount': netBeneficiaryAmount,
    };
  }
}

class GroupCycleFeesSnapshotModel {
  final int adminFeePerCycle;
  final int distribPayFeePerCycle;
  final int totalFees;
  final String? adminCommissionType;
  final int adminCommissionValue;
  final double distribPayFeePercent;
  final String? feePolicyCode;

  const GroupCycleFeesSnapshotModel({
    required this.adminFeePerCycle,
    required this.distribPayFeePerCycle,
    required this.totalFees,
    required this.adminCommissionType,
    required this.adminCommissionValue,
    required this.distribPayFeePercent,
    required this.feePolicyCode,
  });

  factory GroupCycleFeesSnapshotModel.fromJson(Map<String, dynamic> json) {
    return GroupCycleFeesSnapshotModel(
      adminFeePerCycle: GroupCycleModel._asInt(
        GroupCycleModel._pick(
            json, ['adminFeePerCycle', 'admin_fee_per_cycle']),
      ),
      distribPayFeePerCycle: GroupCycleModel._asInt(
        GroupCycleModel._pick(
          json,
          ['distribPayFeePerCycle', 'distrib_pay_fee_per_cycle'],
        ),
      ),
      totalFees: GroupCycleModel._asInt(
        GroupCycleModel._pick(json, ['totalFees', 'total_fees']),
      ),
      adminCommissionType: GroupCycleModel._asNullableString(
        GroupCycleModel._pick(
          json,
          ['adminCommissionType', 'admin_commission_type'],
        ),
      ),
      adminCommissionValue: GroupCycleModel._asInt(
        GroupCycleModel._pick(
          json,
          ['adminCommissionValue', 'admin_commission_value'],
        ),
      ),
      distribPayFeePercent: GroupCycleModel._asDouble(
        GroupCycleModel._pick(
          json,
          ['distribPayFeePercent', 'distrib_pay_fee_percent'],
        ),
      ),
      feePolicyCode: GroupCycleModel._asNullableString(
        GroupCycleModel._pick(json, ['feePolicyCode', 'fee_policy_code']),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'adminFeePerCycle': adminFeePerCycle,
      'distribPayFeePerCycle': distribPayFeePerCycle,
      'totalFees': totalFees,
      'adminCommissionType': adminCommissionType,
      'adminCommissionValue': adminCommissionValue,
      'distribPayFeePercent': distribPayFeePercent,
      'feePolicyCode': feePolicyCode,
    };
  }
}
