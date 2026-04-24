import '../../../../core/api/api_client.dart';
import '../../../../core/config/app_endpoints.dart';
import '../models/group_financial_event_model.dart';
import '../models/group_journal_event_model.dart';

class GroupJournalPageResult<T> {
  final List<T> items;
  final DateTime? nextCursor;
  final bool hasMore;

  const GroupJournalPageResult({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });
}

class GroupJournalApiService {
  GroupJournalApiService();

  static String _safeText(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return '';
    if (text.toLowerCase() == 'null' || text.toLowerCase() == 'undefined') {
      return '';
    }
    return text;
  }

  static List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      final items = data['items'];
      if (items is List) return items;
    }

    if (data is Map) {
      final items = data['items'];
      if (items is List) return items;
    }

    return const <dynamic>[];
  }

  static DateTime? _extractNextCursor(dynamic data) {
    if (data is! Map) return null;

    final pagination = data['pagination'];

    if (pagination is Map<String, dynamic>) {
      final raw = _safeText(pagination['nextCursor']);
      if (raw.isEmpty) return null;
      return DateTime.tryParse(raw);
    }

    if (pagination is Map) {
      final raw = _safeText(pagination['nextCursor']);
      if (raw.isEmpty) return null;
      return DateTime.tryParse(raw);
    }

    return null;
  }

  static bool _extractHasMore(dynamic data) {
    if (data is! Map) return false;

    final pagination = data['pagination'];

    if (pagination is Map<String, dynamic>) {
      final value = pagination['hasMore'];
      if (value is bool) return value;
    }

    if (pagination is Map) {
      final value = pagination['hasMore'];
      if (value is bool) return value;
    }

    return false;
  }

  Future<List<GroupJournalEventModel>> getPreview({
    required String token,
    required String groupId,
    int limit = 5,
  }) async {
    final normalizedGroupId = groupId.trim().toUpperCase();

    final data = await ApiClient.get(
      '${AppEndpoints.groupsBase}/$normalizedGroupId/journal/preview?limit=$limit',
      token: token,
    );

    return _extractItems(data)
        .whereType<Map>()
        .map((item) => GroupJournalEventModel.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList(growable: false);
  }

  /// Alias de compatibilité pour les providers/pages
  /// qui appellent encore getJournalPreview(...)
  Future<List<GroupJournalEventModel>> getJournalPreview({
    required String token,
    required String groupId,
    int limit = 5,
  }) {
    return getPreview(
      token: token,
      groupId: groupId,
      limit: limit,
    );
  }

  Future<GroupJournalPageResult<GroupJournalEventModel>> getJournalPage({
    required String token,
    required String groupId,
    int limit = 20,
    DateTime? before,
    String? cycleId,
    String? type,
  }) async {
    final normalizedGroupId = groupId.trim().toUpperCase();

    final query = <String>[
      'limit=$limit',
      if (before != null)
        'before=${Uri.encodeQueryComponent(before.toUtc().toIso8601String())}',
      if ((cycleId ?? '').trim().isNotEmpty)
        'cycleId=${Uri.encodeQueryComponent(cycleId!.trim().toUpperCase())}',
      if ((type ?? '').trim().isNotEmpty)
        'type=${Uri.encodeQueryComponent(type!.trim().toUpperCase())}',
    ].join('&');

    final data = await ApiClient.get(
      '${AppEndpoints.groupsBase}/$normalizedGroupId/journal?$query',
      token: token,
    );

    final items = _extractItems(data)
        .whereType<Map>()
        .map((item) => GroupJournalEventModel.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList(growable: false);

    return GroupJournalPageResult<GroupJournalEventModel>(
      items: items,
      nextCursor: _extractNextCursor(data),
      hasMore: _extractHasMore(data),
    );
  }

  Future<GroupJournalPageResult<GroupFinancialEventModel>>
      getFinancialJournalPage({
    required String token,
    required String groupId,
    int limit = 20,
    DateTime? before,
    String? cycleId,
    String? type,
  }) async {
    final normalizedGroupId = groupId.trim().toUpperCase();

    final query = <String>[
      'limit=$limit',
      if (before != null)
        'before=${Uri.encodeQueryComponent(before.toUtc().toIso8601String())}',
      if ((cycleId ?? '').trim().isNotEmpty)
        'cycleId=${Uri.encodeQueryComponent(cycleId!.trim().toUpperCase())}',
      if ((type ?? '').trim().isNotEmpty)
        'type=${Uri.encodeQueryComponent(type!.trim().toUpperCase())}',
    ].join('&');

    final data = await ApiClient.get(
      '${AppEndpoints.groupsBase}/$normalizedGroupId/journal/financial?$query',
      token: token,
    );

    final items = _extractItems(data)
        .whereType<Map>()
        .map((item) => GroupFinancialEventModel.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList(growable: false);

    return GroupJournalPageResult<GroupFinancialEventModel>(
      items: items,
      nextCursor: _extractNextCursor(data),
      hasMore: _extractHasMore(data),
    );
  }
}
