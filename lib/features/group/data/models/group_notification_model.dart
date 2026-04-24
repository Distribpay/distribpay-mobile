class GroupNotificationModel {
  final String id;
  final String type;
  final String source;
  final String title;
  final String message;
  final bool read;
  final DateTime? createdAt;

  final String? groupId;
  final String? cycleId;
  final String? advanceId;
  final String? groupName;

  final String? action;
  final String? category;
  final String? priority;
  final String? icon;

  const GroupNotificationModel({
    required this.id,
    required this.type,
    required this.source,
    required this.title,
    required this.message,
    required this.read,
    required this.createdAt,
    this.groupId,
    this.cycleId,
    this.advanceId,
    this.groupName,
    this.action,
    this.category,
    this.priority,
    this.icon,
  });

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    if (text.toLowerCase() == 'null' || text.toLowerCase() == 'undefined') {
      return null;
    }
    return text;
  }

  static String _text(dynamic value, {String fallback = ''}) {
    return _nullableText(value) ?? fallback;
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

  factory GroupNotificationModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final data = rawData is Map<String, dynamic>
        ? rawData
        : Map<String, dynamic>.from(rawData is Map ? rawData : {});

    final rawUi = data['ui'];
    final ui = rawUi is Map<String, dynamic>
        ? rawUi
        : Map<String, dynamic>.from(rawUi is Map ? rawUi : {});

    return GroupNotificationModel(
      id: _text(json['id']),
      type: _text(json['type']),
      source: _text(json['source']),
      title: _text(json['title'], fallback: 'Notification'),
      message: _text(json['message']),
      read: _boolValue(json['read']),
      createdAt: _dateValue(json['createdAt']),
      groupId: _nullableText(data['group_id'] ?? data['groupId']),
      cycleId: _nullableText(data['cycle_id'] ?? data['cycleId']),
      advanceId: _nullableText(data['advance_id'] ?? data['advanceId']),
      groupName: _nullableText(data['group_name'] ?? data['groupName']),
      action: _nullableText(ui['action']),
      category: _nullableText(ui['category']),
      priority: _nullableText(ui['priority']),
      icon: _nullableText(ui['icon']),
    );
  }

  GroupNotificationModel copyWith({
    String? id,
    String? type,
    String? source,
    String? title,
    String? message,
    bool? read,
    DateTime? createdAt,
    String? groupId,
    String? cycleId,
    String? advanceId,
    String? groupName,
    String? action,
    String? category,
    String? priority,
    String? icon,
  }) {
    return GroupNotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      source: source ?? this.source,
      title: title ?? this.title,
      message: message ?? this.message,
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
      groupId: groupId ?? this.groupId,
      cycleId: cycleId ?? this.cycleId,
      advanceId: advanceId ?? this.advanceId,
      groupName: groupName ?? this.groupName,
      action: action ?? this.action,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      icon: icon ?? this.icon,
    );
  }

  String get normalizedType => type.trim().toUpperCase();
  String get normalizedAction => (action ?? '').trim().toUpperCase();

  bool get hasGroupTarget => (groupId ?? '').trim().isNotEmpty;
  bool get canOpenGroup => normalizedAction == 'OPEN_GROUP' && hasGroupTarget;
}
