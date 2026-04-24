import 'package:flutter/material.dart';

import 'package:distribpay/features/dashboard/widgets/dashboard_action_overlays.dart';
import 'package:distribpay/features/dashboard/widgets/dashboard_overlay_shared.dart';
import 'package:distribpay/features/funds/unlock_flexible_screen.dart';
import 'package:distribpay/features/group/presentation/pages/group_home_page.dart';
import 'package:distribpay/features/messages/screens/messages_screen.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfers_screen.dart';
import 'package:distribpay/features/transactions/history_screen.dart';

class DashboardActions {
  DashboardActions._();

  static Future<void> openVaultUnlockSheet(
    BuildContext context, {
    int strictFcfa = 0,
    int flexibleFcfa = 0,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return DashboardActionOverlayShell(
          child: UnlockFlexibleScreen(
            strictFcfa: strictFcfa,
            flexibleFcfa: flexibleFcfa,
            asSheet: true,
          ),
        );
      },
    );
  }

  static Future<bool?> openSend(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return const DashboardActionOverlayShell(
          child: SendActionOverlay(),
        );
      },
    );
  }

  static Future<void> openReceive(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return const DashboardActionOverlayShell(
          child: ReceiveActionOverlay(),
        );
      },
    );
  }

  static Future<bool?> openLock(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return const DashboardActionOverlayShell(
          maxWidth: 360,
          child: LockActionOverlay(),
        );
      },
    );
  }

  static Future<void> openSchedule(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ScheduledTransfersScreen(),
      ),
    );
  }

  static Future<void> openGroup(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const GroupHomePage(),
      ),
    );
  }

  static void openMore(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Plus — overlay à brancher ensuite'),
      ),
    );
  }

  static Future<void> openAlertsCenter(
    BuildContext context, {
    String? autoOpenThreadTitle,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MessagesScreen(
          initialFilter: MessageFilter.alerts,
          autoOpenThreadTitle: autoOpenThreadTitle,
        ),
      ),
    );
  }

  static Future<void> openSupportInbox(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MessagesScreen(
          initialFilter: MessageFilter.support,
        ),
      ),
    );
  }

  static Future<void> openInbox(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MessagesScreen(
          initialFilter: MessageFilter.all,
        ),
      ),
    );
  }

  static Future<void> openHistory(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const HistoryScreen(),
      ),
    );
  }
}
