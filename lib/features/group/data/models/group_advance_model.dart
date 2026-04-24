class GroupAdvanceModel {
  final String advanceId;
  final String groupId;
  final String? cycleId;

  final String requestType;
  final String targetType;
  final String status;

  final int amount;
  final String currency;

  final String releaseMethod;
  final String? releaseTarget;

  final int requiredSignatures;
  final int approvedSignatures;

  final String? requesterRole;
  final String? beneficiaryName;
  final String? beneficiaryDpId;
  final String? beneficiaryMobileNumber;

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? releasedAt;

  final List<GroupAdvanceSignatureModel> signatures;

  const GroupAdvanceModel({
    required this.advanceId,
    required this.groupId,
    required this.cycleId,
    required this.requestType,
    required this.targetType,
    required this.status,
    required this.amount,
    required this.currency,
    required this.releaseMethod,
    required this.releaseTarget,
    required this.requiredSignatures,
    required this.approvedSignatures,
    required this.requesterRole,
    required this.beneficiaryName,
    required this.beneficiaryDpId,
    required this.beneficiaryMobileNumber,
    required this.createdAt,
    required this.updatedAt,
    required this.releasedAt,
    required this.signatures,
  });

  static const Object _unset = Object();

  static dynamic _pick(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }
    return null;
  }

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return null;

    return text;
  }

  static String _text(dynamic value, {String fallback = ''}) {
    return _nullableText(value) ?? fallback;
  }

  static int _intValue(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();

    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return fallback;

    return int.tryParse(raw) ?? fallback;
  }

  static DateTime? _dateValue(dynamic value) {
    final raw = _nullableText(value);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  static List<GroupAdvanceSignatureModel> _parseSignatures(dynamic raw) {
    if (raw is! List) return const <GroupAdvanceSignatureModel>[];

    return raw
        .whereType<Map>()
        .map(
          (item) => GroupAdvanceSignatureModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  factory GroupAdvanceModel.fromJson(Map<String, dynamic> json) {
    final signatures = _parseSignatures(
      _pick(json, ['signatures']),
    );

    final approvedCountFromList = signatures
        .where((s) => s.status.trim().toUpperCase() == 'APPROVED')
        .length;

    final beneficiarySnapshotRaw = _pick(
      json,
      ['beneficiarySnapshot', 'beneficiary_snapshot'],
    );

    final beneficiarySnapshot = beneficiarySnapshotRaw is Map
        ? Map<String, dynamic>.from(beneficiarySnapshotRaw)
        : <String, dynamic>{};

    final releaseResultRaw = _pick(
      json,
      ['releaseResult', 'release_result'],
    );

    final releaseResult = releaseResultRaw is Map
        ? Map<String, dynamic>.from(releaseResultRaw)
        : <String, dynamic>{};

    final approvedSignatures = _intValue(
      _pick(json, ['approvedSignatures', 'approved_signatures']),
      fallback: approvedCountFromList,
    );

    return GroupAdvanceModel(
      advanceId: _text(
        _pick(json, ['advanceId', 'advance_id']),
      ),
      groupId: _text(
        _pick(json, ['groupId', 'group_id']),
      ),
      cycleId: _nullableText(
        _pick(json, ['cycleId', 'cycle_id']),
      ),
      requestType: _text(
        _pick(json, ['requestType', 'request_type']),
        fallback: 'GROUP_WITHDRAWAL',
      ),
      targetType: _text(
        _pick(json, ['targetType', 'target_type']),
      ),
      status: _text(
        _pick(json, ['status']),
      ),
      amount: _intValue(
        _pick(json, ['amount']),
      ),
      currency: _text(
        _pick(json, ['currency']),
        fallback: 'XOF',
      ),
      releaseMethod: _text(
        _pick(json, ['releaseMethod', 'release_method']),
      ),
      releaseTarget: _nullableText(
        _pick(json, ['releaseTarget', 'release_target']),
      ),
      requiredSignatures: _intValue(
        _pick(json, ['requiredSignatures', 'required_signatures']),
      ),
      approvedSignatures: approvedSignatures,
      requesterRole: _nullableText(
        _pick(json, ['requesterRole', 'requester_role']),
      ),
      beneficiaryName: _nullableText(
        _pick(json, ['beneficiaryName', 'beneficiary_name']) ??
            _pick(beneficiarySnapshot, ['fullName', 'full_name']),
      ),
      beneficiaryDpId: _nullableText(
        _pick(json, ['beneficiaryDpId', 'beneficiary_dp_id']) ??
            _pick(beneficiarySnapshot, ['dpId', 'dp_id']),
      ),
      beneficiaryMobileNumber: _nullableText(
        _pick(json, [
              'beneficiaryMobileNumber',
              'beneficiary_mobile_number',
            ]) ??
            _pick(beneficiarySnapshot, ['mobileNumber', 'mobile_number']),
      ),
      createdAt: _dateValue(
        _pick(json, ['createdAt', 'created_at']),
      ),
      updatedAt: _dateValue(
        _pick(json, ['updatedAt', 'updated_at']),
      ),
      releasedAt: _dateValue(
        _pick(json, ['releasedAt', 'released_at']) ??
            _pick(releaseResult, ['releasedAt', 'released_at']),
      ),
      signatures: signatures,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'advanceId': advanceId,
      'groupId': groupId,
      'cycleId': cycleId,
      'requestType': requestType,
      'targetType': targetType,
      'status': status,
      'amount': amount,
      'currency': currency,
      'releaseMethod': releaseMethod,
      'releaseTarget': releaseTarget,
      'requiredSignatures': requiredSignatures,
      'approvedSignatures': approvedSignatures,
      'requesterRole': requesterRole,
      'beneficiaryName': beneficiaryName,
      'beneficiaryDpId': beneficiaryDpId,
      'beneficiaryMobileNumber': beneficiaryMobileNumber,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'releasedAt': releasedAt?.toIso8601String(),
      'signatures': signatures.map((e) => e.toJson()).toList(),
    };
  }

  GroupAdvanceModel copyWith({
    String? advanceId,
    String? groupId,
    Object? cycleId = _unset,
    String? requestType,
    String? targetType,
    String? status,
    int? amount,
    String? currency,
    String? releaseMethod,
    Object? releaseTarget = _unset,
    int? requiredSignatures,
    int? approvedSignatures,
    Object? requesterRole = _unset,
    Object? beneficiaryName = _unset,
    Object? beneficiaryDpId = _unset,
    Object? beneficiaryMobileNumber = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
    Object? releasedAt = _unset,
    List<GroupAdvanceSignatureModel>? signatures,
  }) {
    return GroupAdvanceModel(
      advanceId: advanceId ?? this.advanceId,
      groupId: groupId ?? this.groupId,
      cycleId: identical(cycleId, _unset) ? this.cycleId : cycleId as String?,
      requestType: requestType ?? this.requestType,
      targetType: targetType ?? this.targetType,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      releaseMethod: releaseMethod ?? this.releaseMethod,
      releaseTarget: identical(releaseTarget, _unset)
          ? this.releaseTarget
          : releaseTarget as String?,
      requiredSignatures: requiredSignatures ?? this.requiredSignatures,
      approvedSignatures: approvedSignatures ?? this.approvedSignatures,
      requesterRole: identical(requesterRole, _unset)
          ? this.requesterRole
          : requesterRole as String?,
      beneficiaryName: identical(beneficiaryName, _unset)
          ? this.beneficiaryName
          : beneficiaryName as String?,
      beneficiaryDpId: identical(beneficiaryDpId, _unset)
          ? this.beneficiaryDpId
          : beneficiaryDpId as String?,
      beneficiaryMobileNumber: identical(beneficiaryMobileNumber, _unset)
          ? this.beneficiaryMobileNumber
          : beneficiaryMobileNumber as String?,
      createdAt: identical(createdAt, _unset)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _unset)
          ? this.updatedAt
          : updatedAt as DateTime?,
      releasedAt: identical(releasedAt, _unset)
          ? this.releasedAt
          : releasedAt as DateTime?,
      signatures: signatures ?? this.signatures,
    );
  }
}

class GroupAdvanceSignatureModel {
  final String? userId;
  final String role;
  final String status;
  final int attempts;
  final DateTime? codeSentAt;
  final DateTime? codeExpiresAt;
  final DateTime? signedAt;
  final DateTime? replacedAt;
  final bool replacedBySystem;
  final String? replacementReason;

  const GroupAdvanceSignatureModel({
    required this.userId,
    required this.role,
    required this.status,
    required this.attempts,
    required this.codeSentAt,
    required this.codeExpiresAt,
    required this.signedAt,
    required this.replacedAt,
    required this.replacedBySystem,
    required this.replacementReason,
  });

  static dynamic _pick(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }
    return null;
  }

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return null;

    return text;
  }

  static String _text(dynamic value, {String fallback = ''}) {
    return _nullableText(value) ?? fallback;
  }

  static int _intValue(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();

    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return fallback;

    return int.tryParse(raw) ?? fallback;
  }

  static DateTime? _dateValue(dynamic value) {
    final raw = _nullableText(value);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  factory GroupAdvanceSignatureModel.fromJson(Map<String, dynamic> json) {
    return GroupAdvanceSignatureModel(
      userId: _nullableText(
        _pick(json, ['userId', 'user_id']),
      ),
      role: _text(
        _pick(json, ['role']),
      ),
      status: _text(
        _pick(json, ['status']),
      ),
      attempts: _intValue(
        _pick(json, ['attempts']),
      ),
      codeSentAt: _dateValue(
        _pick(json, ['codeSentAt', 'code_sent_at']),
      ),
      codeExpiresAt: _dateValue(
        _pick(json, ['codeExpiresAt', 'code_expires_at']),
      ),
      signedAt: _dateValue(
        _pick(json, ['signedAt', 'signed_at']),
      ),
      replacedAt: _dateValue(
        _pick(json, ['replacedAt', 'replaced_at']),
      ),
      replacedBySystem:
          _pick(json, ['replacedBySystem', 'replaced_by_system']) == true,
      replacementReason: _nullableText(
        _pick(json, ['replacementReason', 'replacement_reason']),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'role': role,
      'status': status,
      'attempts': attempts,
      'codeSentAt': codeSentAt?.toIso8601String(),
      'codeExpiresAt': codeExpiresAt?.toIso8601String(),
      'signedAt': signedAt?.toIso8601String(),
      'replacedAt': replacedAt?.toIso8601String(),
      'replacedBySystem': replacedBySystem,
      'replacementReason': replacementReason,
    };
  }
}
