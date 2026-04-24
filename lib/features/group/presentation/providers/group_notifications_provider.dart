import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_model.dart';
import '../../data/models/group_notification_model.dart';
import '../../data/services/group_notification_api_service.dart';
import 'group_notifications_state.dart';

class GroupNotificationsParams {
  final String token;
  final GroupModel group;

  const GroupNotificationsParams({
    required this.token,
    required this.group,
  });

  @override
  bool operator ==(Object other) {
    return other is GroupNotificationsParams &&
        other.token == token &&
        other.group.groupId == group.groupId;
  }

  @override
  int get hashCode => Object.hash(token, group.groupId);
}

final groupNotificationsProvider = StateNotifierProvider.autoDispose.family<
    GroupNotificationsNotifier,
    GroupNotificationsState,
    GroupNotificationsParams>(
  (ref, params) => GroupNotificationsNotifier(
    token: params.token,
    group: params.group,
    api: GroupNotificationApiService(),
  )..load(),
);

class GroupNotificationsNotifier
    extends StateNotifier<GroupNotificationsState> {
  final String token;
  final GroupModel group;
  final GroupNotificationApiService api;

  GroupNotificationsNotifier({
    required this.token,
    required this.group,
    required this.api,
  }) : super(const GroupNotificationsState());

  String cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      switch (code) {
        case 'UNAUTHENTICATED':
        case 'SESSION_EXPIRED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';
        case 'FORBIDDEN':
          return 'Vous n’avez pas accès au journal de ce groupe.';
        case 'GROUP_NOT_FOUND':
          return 'Groupe introuvable.';
        case 'NOTIFICATIONS_NOT_FOUND':
          return 'Aucun événement disponible pour ce groupe.';
      }

      if (message.isNotEmpty) {
        return message;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final upper = raw.toUpperCase();

    if (upper == 'SESSION_EXPIRED' || upper == 'UNAUTHENTICATED') {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    }

    if (upper == 'FORBIDDEN') {
      return 'Vous n’avez pas accès au journal de ce groupe.';
    }

    if (upper == 'GROUP_NOT_FOUND') {
      return 'Groupe introuvable.';
    }

    return raw.isEmpty
        ? 'Impossible de charger le journal du groupe.'
        : raw;
  }

  List<GroupNotificationModel> _sortItems(
    List<GroupNotificationModel> items,
  ) {
    final sorted = [...items];

    sorted.sort((a, b) {
      final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;

      if (aTime != bTime) {
        return bTime.compareTo(aTime);
      }

      return b.id.compareTo(a.id);
    });

    return sorted;
  }

  List<GroupNotificationModel> _normalizeItems(
    List<GroupNotificationModel> items,
  ) {
    return items
        .where((item) => item.id.trim().isNotEmpty)
        .toList(growable: false);
  }

  void setOnlyUnread(bool value) {
    if (state.onlyUnread == value) return;

    state = state.copyWith(
      onlyUnread: value,
      clearError: true,
    );

    load();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(
        loading: true,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        clearError: true,
      );
    }

    try {
      final items = await api.getGroupNotifications(
        token: token,
        groupId: group.groupId,
        onlyUnread: state.onlyUnread,
      );

      final normalized = _normalizeItems(items);
      final sortedItems = _sortItems(normalized);

      final unread = state.onlyUnread
          ? sortedItems.length
          : sortedItems.where((e) => !e.read).length;

      state = state.copyWith(
        loading: false,
        items: sortedItems,
        unreadCount: unread,
        lastUpdatedAt: DateTime.now(),
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: cleanError(e),
      );
    }
  }

  Future<void> refresh() async {
    await load(silent: false);
  }

  Future<void> markAsRead(String notificationId) async {
    final id = notificationId.trim();
    if (id.isEmpty) return;

    final alreadyRead = state.items.any(
      (item) => item.id == id && item.read,
    );

    if (alreadyRead) return;

    try {
      await api.markAsRead(
        token: token,
        notificationId: id,
      );
    } catch (_) {}

    final updatedItems = state.items.map((item) {
      if (item.id == id) {
        return item.copyWith(read: true);
      }
      return item;
    }).toList();

    final unread = updatedItems.where((e) => !e.read).length;

    state = state.copyWith(
      items: _sortItems(updatedItems),
      unreadCount: unread,
      lastUpdatedAt: DateTime.now(),
    );
  }

  Future<void> markAllAsRead() async {
    if (state.markingAll) return;

    final unreadIds = state.items
        .where((item) => !item.read)
        .map((item) => item.id.trim())
        .where((id) => id.isNotEmpty)
        .toList(growable: false);

    if (unreadIds.isEmpty) return;

    state = state.copyWith(
      markingAll: true,
      clearError: true,
    );

    try {
      await api.markAllVisibleAsRead(
        token: token,
        notificationIds: unreadIds,
      );

      final updatedItems =
          state.items.map((item) => item.copyWith(read: true)).toList();

      state = state.copyWith(
        markingAll: false,
        items: _sortItems(updatedItems),
        unreadCount: 0,
        lastUpdatedAt: DateTime.now(),
      );
    } catch (e) {
      state = state.copyWith(
        markingAll: false,
        error: cleanError(e),
      );
    }
  }

  void clearError() {
    if (state.error == null) return;

    state = state.copyWith(clearError: true);
  }
}