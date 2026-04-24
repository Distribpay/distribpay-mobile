import '../../data/models/group_notification_model.dart';

class GroupNotificationsState {
  final bool loading;
  final bool markingAll;
  final String? error;
  final List<GroupNotificationModel> items;
  final int unreadCount;
  final bool onlyUnread;
  final DateTime? lastUpdatedAt;

  const GroupNotificationsState({
    this.loading = true,
    this.markingAll = false,
    this.error,
    this.items = const <GroupNotificationModel>[],
    this.unreadCount = 0,
    this.onlyUnread = false,
    this.lastUpdatedAt,
  });

  GroupNotificationsState copyWith({
    bool? loading,
    bool? markingAll,
    String? error,
    bool clearError = false,
    List<GroupNotificationModel>? items,
    int? unreadCount,
    bool? onlyUnread,
    DateTime? lastUpdatedAt,
    bool clearLastUpdatedAt = false,
  }) {
    return GroupNotificationsState(
      loading: loading ?? this.loading,
      markingAll: markingAll ?? this.markingAll,
      error: clearError ? null : (error ?? this.error),
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      onlyUnread: onlyUnread ?? this.onlyUnread,
      lastUpdatedAt:
          clearLastUpdatedAt ? null : (lastUpdatedAt ?? this.lastUpdatedAt),
    );
  }
}
