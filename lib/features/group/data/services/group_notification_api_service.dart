import '../../../../core/api/api_client.dart';
import '../../../../core/config/app_endpoints.dart';
import '../models/group_notification_model.dart';

class GroupNotificationApiService {
  GroupNotificationApiService();

  List<dynamic> _extractList(dynamic data, List<String> keys) {
    if (data is List) return data;

    if (data is Map) {
      for (final key in keys) {
        final value = data[key];
        if (value is List) return value;
      }

      final nestedData = data['data'];
      if (nestedData is Map) {
        for (final key in keys) {
          final value = nestedData[key];
          if (value is List) return value;
        }
      }
    }

    return const <dynamic>[];
  }

  int _sortByCreatedAtDesc(
    GroupNotificationModel a,
    GroupNotificationModel b,
  ) {
    final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
    final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
    return bTime.compareTo(aTime);
  }

  Future<List<GroupNotificationModel>> getGroupNotifications({
    required String token,
    required String groupId,
    bool onlyUnread = false,
    int limit = 100,
  }) async {
    final normalizedGroupId = groupId.trim().toUpperCase();

    final endpoint = '${AppEndpoints.notificationsBase}'
        '?limit=$limit'
        '&onlyUnread=$onlyUnread'
        '&source=GROUP'
        '&groupId=$normalizedGroupId';

    final data = await ApiClient.get(
      endpoint,
      token: token,
    );

    final items = _extractList(
      data,
      const ['items', 'notifications', 'results', 'rows'],
    );

    final parsed = items
        .whereType<Map<String, dynamic>>()
        .map(GroupNotificationModel.fromJson)
        .toList()
      ..sort(_sortByCreatedAtDesc);

    return parsed;
  }

  Future<int> getUnreadCount({
    required String token,
    required String groupId,
  }) async {
    final normalizedGroupId = groupId.trim().toUpperCase();

    final endpoint = '${AppEndpoints.notificationsBase}/unread-count'
        '?source=GROUP'
        '&groupId=$normalizedGroupId';

    final data = await ApiClient.get(
      endpoint,
      token: token,
    );

    final unread = data['unread'];

    if (unread is int) return unread;
    if (unread is num) return unread.toInt();

    return int.tryParse('$unread') ?? 0;
  }

  Future<void> markAsRead({
    required String token,
    required String notificationId,
  }) async {
    await ApiClient.patch(
      '${AppEndpoints.notificationsBase}/${notificationId.trim()}/read',
      token: token,
      body: const {},
    );
  }

  Future<void> markAllVisibleAsRead({
    required String token,
    required List<String> notificationIds,
  }) async {
    final ids = notificationIds
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    for (final id in ids) {
      try {
        await markAsRead(
          token: token,
          notificationId: id,
        );
      } catch (_) {}
    }
  }
}
