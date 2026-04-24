class GroupContributionModel {
  final String contributionId;
  final String groupId;
  final String cycleId;
  final String cycleLabel;
  final DateTime? dueDate;
  final int amount;
  final String currency;
  final String memberName;
  final String memberUserId;
  final String status;
  final DateTime? paidAt;
  final String? reference;
  final bool isMine;

  final String? channel;
  final String? source;
  final DateTime? createdAt;
  final DateTime? confirmedAt;
  final String? confirmedByUserId;
  final String? confirmedByRole;
  final String? confirmedByName;
  final String? rejectedReason;
  final String? memberPublicId;

  const GroupContributionModel({
    required this.contributionId,
    required this.groupId,
    required this.cycleId,
    required this.cycleLabel,
    required this.dueDate,
    required this.amount,
    required this.currency,
    required this.memberName,
    required this.memberUserId,
    required this.status,
    required this.paidAt,
    required this.reference,
    required this.isMine,
    this.channel,
    this.source,
    this.createdAt,
    this.confirmedAt,
    this.confirmedByUserId,
    this.confirmedByRole,
    this.confirmedByName,
    this.rejectedReason,
    this.memberPublicId,
  });

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final lowered = text.toLowerCase();
    if (lowered == 'null' || lowered == 'undefined') {
      return null;
    }

    return text;
  }

  static String _text(dynamic value, {String fallback = ''}) {
    return _nullableText(value) ?? fallback;
  }

  static int _intValue(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static bool _boolValue(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;

    final raw = value?.toString().trim().toLowerCase();
    if (raw == null || raw.isEmpty) return fallback;

    if (raw == 'true' || raw == '1' || raw == 'yes' || raw == 'oui') {
      return true;
    }

    if (raw == 'false' || raw == '0' || raw == 'no' || raw == 'non') {
      return false;
    }

    return fallback;
  }

  static DateTime? _dateValue(dynamic value) {
    final raw = _nullableText(value);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  factory GroupContributionModel.fromJson(Map<String, dynamic> json) {
    final contributionId = _text(
      json['contributionId'] ?? json['id'],
    );

    final groupId = _text(
      json['groupId'] ?? json['group_id'],
    );

    final cycleId = _text(
      json['cycleId'] ?? json['cycle_id'],
    );

    final memberUserId = _text(
      json['memberUserId'] ??
          json['member_user_id'] ??
          json['userId'] ??
          json['user_id'],
    );

    final status = _text(
      json['status'],
      fallback: 'PENDING',
    ).toUpperCase();

    final confirmedAt = _dateValue(json['confirmedAt']);
    final paidAt = _dateValue(
      json['paidAt'] ?? json['paid_at'] ?? json['confirmedAt'],
    );

    final cycleLabel = _text(
      json['cycleLabel'] ??
          json['cycle_label'] ??
          json['label'] ??
          json['title'],
      fallback: cycleId.isEmpty ? 'Cotisation' : cycleId,
    );

    return GroupContributionModel(
      contributionId: contributionId,
      groupId: groupId,
      cycleId: cycleId,
      cycleLabel: cycleLabel,
      dueDate: _dateValue(
        json['dueDate'] ??
            json['due_date'] ??
            json['closeAt'] ??
            json['close_at'],
      ),
      amount: _intValue(json['amount']),
      currency: _text(json['currency'], fallback: 'XOF'),
      memberName: _text(
        json['memberName'] ??
            json['member_name'] ??
            json['fullName'] ??
            json['full_name'] ??
            json['name'],
        fallback: 'Utilisateur DistribPay',
      ),
      memberUserId: memberUserId,
      status: status,
      paidAt: paidAt,
      reference: _nullableText(
        json['reference'] ??
            json['transactionReference'] ??
            json['transaction_reference'],
      ),
      isMine: _boolValue(
        json['isMine'] ?? json['is_mine'],
        fallback: false,
      ),
      channel: _nullableText(json['channel']),
      source: _nullableText(json['source']),
      createdAt: _dateValue(json['createdAt']),
      confirmedAt: confirmedAt,
      confirmedByUserId: _nullableText(json['confirmedByUserId']),
      confirmedByRole: _nullableText(json['confirmedByRole']),
      confirmedByName: _nullableText(json['confirmedByName']),
      rejectedReason: _nullableText(json['rejectedReason']),
      memberPublicId: _nullableText(
        json['memberPublicId'] ?? json['publicId'] ?? json['dpId'],
      ),
    );
  }

  bool get isPaid {
    return status == 'CONFIRMED' || status == 'PAID';
  }

  bool get isPending {
    return status == 'PENDING';
  }

  bool get isRejected {
    return status == 'REJECTED' || status == 'CANCELLED';
  }

  GroupContributionModel copyWith({
    String? contributionId,
    String? groupId,
    String? cycleId,
    String? cycleLabel,
    DateTime? dueDate,
    int? amount,
    String? currency,
    String? memberName,
    String? memberUserId,
    String? status,
    DateTime? paidAt,
    String? reference,
    bool? isMine,
    String? channel,
    String? source,
    DateTime? createdAt,
    DateTime? confirmedAt,
    String? confirmedByUserId,
    String? confirmedByRole,
    String? confirmedByName,
    String? rejectedReason,
    String? memberPublicId,
  }) {
    return GroupContributionModel(
      contributionId: contributionId ?? this.contributionId,
      groupId: groupId ?? this.groupId,
      cycleId: cycleId ?? this.cycleId,
      cycleLabel: cycleLabel ?? this.cycleLabel,
      dueDate: dueDate ?? this.dueDate,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      memberName: memberName ?? this.memberName,
      memberUserId: memberUserId ?? this.memberUserId,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      reference: reference ?? this.reference,
      isMine: isMine ?? this.isMine,
      channel: channel ?? this.channel,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      confirmedByUserId: confirmedByUserId ?? this.confirmedByUserId,
      confirmedByRole: confirmedByRole ?? this.confirmedByRole,
      confirmedByName: confirmedByName ?? this.confirmedByName,
      rejectedReason: rejectedReason ?? this.rejectedReason,
      memberPublicId: memberPublicId ?? this.memberPublicId,
    );
  }
}
