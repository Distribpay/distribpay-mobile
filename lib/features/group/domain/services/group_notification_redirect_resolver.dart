import '../../data/models/group_notification_model.dart';

enum GroupNotificationDestination {
  details,
  history,
  contributionsOverview,
  cycles,
  advances,
}

class GroupNotificationRedirectTarget {
  final String groupId;
  final GroupNotificationDestination destination;
  final String? cycleId;
  final String? advanceId;
  final String? title;
  final String? message;

  const GroupNotificationRedirectTarget({
    required this.groupId,
    required this.destination,
    this.cycleId,
    this.advanceId,
    this.title,
    this.message,
  });
}

class GroupNotificationRedirectResolver {
  const GroupNotificationRedirectResolver._();

  static String _safe(String? value) => (value ?? '').trim();

  static GroupNotificationRedirectTarget? fromNotification(
    GroupNotificationModel item,
  ) {
    final groupId = _safe(item.groupId).toUpperCase();
    if (groupId.isEmpty) return null;

    final type = _safe(item.type).toUpperCase();
    final action = _safe(item.action).toUpperCase();

    final destination = _resolveDestination(
      type: type,
      action: action,
    );

    final cycleId = _safe(item.cycleId);
    final advanceId = _safe(item.advanceId);
    final title = _safe(item.title);
    final message = _safe(item.message);

    return GroupNotificationRedirectTarget(
      groupId: groupId,
      destination: destination,
      cycleId: cycleId.isEmpty ? null : cycleId,
      advanceId: advanceId.isEmpty ? null : advanceId,
      title: title.isEmpty ? null : title,
      message: message.isEmpty ? null : message,
    );
  }

  static GroupNotificationDestination _resolveDestination({
    required String type,
    required String action,
  }) {
    if (action == 'OPEN_GROUP_HISTORY' ||
        action == 'GROUP_HISTORY' ||
        action == '/GROUP_HISTORY') {
      return GroupNotificationDestination.history;
    }

    if (action == 'OPEN_GROUP_DETAILS' ||
        action == 'GROUP_DETAILS' ||
        action == '/GROUP_DETAILS' ||
        action == 'OPEN_GROUP') {
      switch (type) {
        case 'GROUP_CONTRIBUTION_DECLARED':
        case 'GROUP_CONTRIBUTION_CONFIRMED':
        case 'GROUP_CONTRIBUTION_REJECTED':
        case 'GROUP_CONTRIBUTION_RECEIVED':
        case 'GROUP_MEMBER_CONTRIBUTION_RECEIVED':
        case 'GROUP_CONTRIBUTION_PARTIAL_RECEIVED':
          return GroupNotificationDestination.contributionsOverview;

        case 'GROUP_CYCLE_READY':
        case 'GROUP_CYCLE_RELEASED_BENEFICIARY':
        case 'GROUP_CYCLE_RELEASED_ADMIN':
          return GroupNotificationDestination.cycles;

        case 'GROUP_ADVANCE_RELEASED':
        case 'GROUP_WITHDRAWAL_CODE_SENT':
        case 'GROUP_WITHDRAWAL_REJECTED':
          return GroupNotificationDestination.advances;

        default:
          return GroupNotificationDestination.history;
      }
    }

    return GroupNotificationDestination.history;
  }
}
