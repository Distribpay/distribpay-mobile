class GroupJournalEventModel {
  final String eventId;
  final String groupId;
  final String? cycleId;
  final String type;
  final String scope;
  final String kind;
  final String visibility;

  final String? actorUserId;
  final Map<String, dynamic>? actorSnapshot;

  final String? targetUserId;
  final Map<String, dynamic>? targetSnapshot;

  final String? beneficiaryUserId;
  final Map<String, dynamic>? beneficiarySnapshot;

  final Map<String, dynamic> cycleSnapshot;
  final Map<String, dynamic> financialSnapshot;

  final String messageTitle;
  final String messageBody;
  final Map<String, dynamic> meta;

  final DateTime? eventAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const GroupJournalEventModel({
    required this.eventId,
    required this.groupId,
    required this.cycleId,
    required this.type,
    required this.scope,
    required this.kind,
    required this.visibility,
    required this.actorUserId,
    required this.actorSnapshot,
    required this.targetUserId,
    required this.targetSnapshot,
    required this.beneficiaryUserId,
    required this.beneficiarySnapshot,
    required this.cycleSnapshot,
    required this.financialSnapshot,
    required this.messageTitle,
    required this.messageBody,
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

  factory GroupJournalEventModel.fromJson(Map<String, dynamic> json) {
    final actorSnapshotMap = _mapValue(json['actorSnapshot']);
    final targetSnapshotMap = _mapValue(json['targetSnapshot']);
    final beneficiarySnapshotMap = _mapValue(json['beneficiarySnapshot']);
    final cycleSnapshotMap = _mapValue(json['cycleSnapshot']);
    final financialSnapshotMap = _mapValue(json['financialSnapshot']);
    final metaMap = _mapValue(json['meta'] ?? json['metadata']);

    return GroupJournalEventModel(
      eventId: _text(json['eventId']),
      groupId: _text(json['groupId']),
      cycleId: _nullableText(json['cycleId']),
      type: _text(json['type']),
      scope: _text(json['scope'], fallback: 'GROUP'),
      kind: _text(json['kind'], fallback: 'BUSINESS'),
      visibility: _text(json['visibility'], fallback: 'MEMBERS'),
      actorUserId: _nullableText(json['actorUserId']),
      actorSnapshot: actorSnapshotMap.isEmpty ? null : actorSnapshotMap,
      targetUserId: _nullableText(json['targetUserId']),
      targetSnapshot: targetSnapshotMap.isEmpty ? null : targetSnapshotMap,
      beneficiaryUserId: _nullableText(json['beneficiaryUserId']),
      beneficiarySnapshot:
          beneficiarySnapshotMap.isEmpty ? null : beneficiarySnapshotMap,
      cycleSnapshot: cycleSnapshotMap,
      financialSnapshot: financialSnapshotMap,
      messageTitle: _text(json['messageTitle'], fallback: 'Événement'),
      messageBody: _text(json['messageBody']),
      meta: metaMap,
      eventAt: _dateValue(json['eventAt']),
      createdAt: _dateValue(json['createdAt']),
      updatedAt: _dateValue(json['updatedAt']),
    );
  }
}
