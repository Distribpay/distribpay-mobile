class GroupFinancialEventModel {
  final String financialEventId;
  final String groupId;
  final String? cycleId;
  final String type;
  final String direction;
  final int amount;
  final int balanceBefore;
  final int balanceAfter;
  final String currency;

  final String? actorUserId;
  final Map<String, dynamic>? actorSnapshot;

  final String? beneficiaryUserId;
  final Map<String, dynamic>? beneficiarySnapshot;

  final String? reference;
  final String label;
  final String description;
  final String runningBalanceLabel;

  final Map<String, dynamic> meta;

  final DateTime? eventAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const GroupFinancialEventModel({
    required this.financialEventId,
    required this.groupId,
    required this.cycleId,
    required this.type,
    required this.direction,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.currency,
    required this.actorUserId,
    required this.actorSnapshot,
    required this.beneficiaryUserId,
    required this.beneficiarySnapshot,
    required this.reference,
    required this.label,
    required this.description,
    required this.runningBalanceLabel,
    required this.meta,
    required this.eventAt,
    required this.createdAt,
    required this.updatedAt,
  });

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') {
      return null;
    }

    return text;
  }

  static String _text(dynamic value, {String fallback = ''}) {
    return _nullableText(value) ?? fallback;
  }

  static int _intValue(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final parsed = int.tryParse('${value ?? ''}');
    return parsed ?? fallback;
  }

  static DateTime? _dateValue(dynamic value) {
    final raw = _nullableText(value);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  static Map<String, dynamic> _mapValue(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  factory GroupFinancialEventModel.fromJson(Map<String, dynamic> json) {
    final actorSnapshotMap = _mapValue(json['actorSnapshot']);
    final beneficiarySnapshotMap = _mapValue(json['beneficiarySnapshot']);
    final metaMap = _mapValue(json['meta'] ?? json['metadata']);

    return GroupFinancialEventModel(
      financialEventId: _text(json['financialEventId']),
      groupId: _text(json['groupId']),
      cycleId: _nullableText(json['cycleId']),
      type: _text(json['type']),
      direction: _text(json['direction']),
      amount: _intValue(json['amount']),
      balanceBefore: _intValue(json['balanceBefore']),
      balanceAfter: _intValue(json['balanceAfter']),
      currency: _text(json['currency'], fallback: 'XOF'),
      actorUserId: _nullableText(json['actorUserId']),
      actorSnapshot: actorSnapshotMap.isEmpty ? null : actorSnapshotMap,
      beneficiaryUserId: _nullableText(json['beneficiaryUserId']),
      beneficiarySnapshot:
          beneficiarySnapshotMap.isEmpty ? null : beneficiarySnapshotMap,
      reference: _nullableText(json['reference']),
      label: _text(json['label'], fallback: 'Mouvement'),
      description: _text(json['description']),
      runningBalanceLabel: _text(json['runningBalanceLabel']),
      meta: metaMap,
      eventAt: _dateValue(json['eventAt']),
      createdAt: _dateValue(json['createdAt']),
      updatedAt: _dateValue(json['updatedAt']),
    );
  }
}
