import 'package:flutter/foundation.dart';

class HistoryNavigationIntent {
  final String? initialReference;
  final String? initialTransactionId;
  final String initialFilter;
  final int nonce;

  const HistoryNavigationIntent({
    required this.initialReference,
    required this.initialTransactionId,
    required this.initialFilter,
    required this.nonce,
  });
}

class HistoryNavigationEntry {
  HistoryNavigationEntry._();

  static final ValueNotifier<HistoryNavigationIntent?> notifier =
      ValueNotifier<HistoryNavigationIntent?>(null);

  static int _nonce = 0;

  static Future<void> open({
    String? initialReference,
    String? initialTransactionId,
    String initialFilter = 'ALL',
  }) async {
    _nonce += 1;

    notifier.value = HistoryNavigationIntent(
      initialReference: initialReference,
      initialTransactionId: initialTransactionId,
      initialFilter: initialFilter,
      nonce: _nonce,
    );
  }

  static void clear() {
    notifier.value = null;
  }
}
