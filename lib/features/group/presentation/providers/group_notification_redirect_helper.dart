import 'package:flutter/material.dart';

import '../../data/models/group_notification_model.dart';
import '../../domain/services/group_notification_redirect_resolver.dart';
import '../pages/group_notification_redirect_page.dart';

class GroupNotificationRedirectHelper {
  const GroupNotificationRedirectHelper._();

  static Future<void> openFromNotification({
    required BuildContext context,
    required String token,
    required GroupNotificationModel notification,
  }) async {
    final target =
        GroupNotificationRedirectResolver.fromNotification(notification);

    if (target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification invalide : groupe introuvable.'),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GroupNotificationRedirectPage(
          args: GroupNotificationRedirectArgs(
            token: token,
            target: target,
          ),
        ),
      ),
    );
  }
}
