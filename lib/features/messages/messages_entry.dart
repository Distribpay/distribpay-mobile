import 'package:flutter/foundation.dart';
import 'package:distribpay/features/messages/screens/messages_screen.dart';

export 'package:distribpay/features/messages/screens/messages_screen.dart'
    show MessageFilter;

class MessagesEntryIntent {
  final MessageFilter filter;
  final String? threadTitle;
  final bool openThreadDirectly;
  final int nonce;

  const MessagesEntryIntent({
    required this.filter,
    this.threadTitle,
    this.openThreadDirectly = false,
    required this.nonce,
  });
}

class MessagesEntry {
  MessagesEntry._();

  static final ValueNotifier<MessagesEntryIntent?> notifier =
      ValueNotifier<MessagesEntryIntent?>(null);

  static int _nonce = 0;

  static int _nextNonce() {
    _nonce++;
    return _nonce;
  }

  static void clear() {
    notifier.value = null;
  }

  static Future<void> openInbox() async {
    notifier.value = MessagesEntryIntent(
      filter: MessageFilter.all,
      nonce: _nextNonce(),
    );
  }

  static Future<void> openAlerts() async {
    notifier.value = MessagesEntryIntent(
      filter: MessageFilter.alerts,
      nonce: _nextNonce(),
    );
  }

  static Future<void> openSupport() async {
    notifier.value = MessagesEntryIntent(
      filter: MessageFilter.support,
      nonce: _nextNonce(),
    );
  }

  static Future<void> openThread({
    required String threadTitle,
    MessageFilter initialFilter = MessageFilter.all,
  }) async {
    notifier.value = MessagesEntryIntent(
      filter: initialFilter,
      threadTitle: threadTitle,
      openThreadDirectly: true,
      nonce: _nextNonce(),
    );
  }
}
