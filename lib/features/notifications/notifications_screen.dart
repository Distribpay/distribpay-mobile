import 'dart:async';
import 'dart:convert';

import 'package:distribpay/features/funds/vault_screen.dart';
import 'package:distribpay/features/group/data/models/group_notification_model.dart';
import 'package:distribpay/features/group/presentation/pages/group_notification_redirect_page.dart';
import 'package:distribpay/features/group/domain/services/group_notification_redirect_resolver.dart';
import 'package:distribpay/features/messages/messages_entry.dart';
import 'package:distribpay/features/notifications/deposit_request_details_page.dart';
import 'package:distribpay/features/notifications/notifications_api_service.dart';
import 'package:distribpay/features/transactions/history_entry.dart';
import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  final String token;

  const NotificationsScreen({
    super.key,
    required this.token,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with WidgetsBindingObserver {
  static const Duration _liveRefreshInterval = Duration(seconds: 25);
  static const Duration _minGapBetweenRefreshes = Duration(seconds: 8);
  static const Duration _retryAfterTooManyRequests = Duration(seconds: 45);

  static const Color _bgTop = Color(0xFF0F1822);
  static const Color _bgBottom = Color(0xFF1A2631);
  static const Color _bgSolid = Color(0xFF131D27);

  bool _loading = true;
  bool _markingAll = false;
  bool _refreshingTop = false;
  bool _silentRefreshing = false;
  String? _error;

  final List<Map<String, dynamic>> _items = [];
  Timer? _liveRefreshTimer;

  DateTime? _lastRefreshAttemptAt;
  DateTime? _pauseRefreshUntil;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startLiveRefreshTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _liveRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    if (state == AppLifecycleState.resumed) {
      _restartLiveRefreshTimer();
      _refreshLatest();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _liveRefreshTimer?.cancel();
    }
  }

  void _startLiveRefreshTimer() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(_liveRefreshInterval, (_) async {
      await _refreshLatest();
    });
  }

  void _restartLiveRefreshTimer() {
    _startLiveRefreshTimer();
  }

  bool _canAttemptRefresh() {
    final now = DateTime.now();

    if (_pauseRefreshUntil != null && now.isBefore(_pauseRefreshUntil!)) {
      return false;
    }

    if (_lastRefreshAttemptAt != null &&
        now.difference(_lastRefreshAttemptAt!) < _minGapBetweenRefreshes) {
      return false;
    }

    return true;
  }

  bool _isTooManyRequestsError(Object error) {
    final raw = error.toString().toUpperCase();
    return raw.contains('TOO_MANY_REQUESTS') || raw.contains('429');
  }

  void _registerRefreshAttempt() {
    _lastRefreshAttemptAt = DateTime.now();
  }

  String _notificationUniqueKey(Map<String, dynamic> item) {
    final id = _cleanText(item['id']);
    if (id.isNotEmpty) return 'id:$id';

    final createdAt = _cleanText(item['createdAt']);
    final title = _cleanText(item['title']);
    final message = _cleanText(item['message']);

    return 'fallback:$createdAt|$title|$message';
  }

  void _dedupeInPlace() {
    final seen = <String>{};
    final deduped = <Map<String, dynamic>>[];

    for (final item in _items) {
      final key = _notificationUniqueKey(item);
      if (seen.contains(key)) continue;
      seen.add(key);
      deduped.add(item);
    }

    _items
      ..clear()
      ..addAll(deduped);
  }

  void _sortItemsDesc() {
    _items.sort((a, b) {
      final aCreated = _cleanText(a['createdAt']);
      final bCreated = _cleanText(b['createdAt']);

      final cmp = bCreated.compareTo(aCreated);
      if (cmp != 0) return cmp;

      final aId = _cleanText(a['id']);
      final bId = _cleanText(b['id']);
      return bId.compareTo(aId);
    });
  }

  Map<String, String>? _topCursorFromCurrentItems() {
    if (_items.isEmpty) return null;

    final first = _items.first;
    final createdAt = _cleanText(first['createdAt']);
    final id = _cleanText(first['id']);

    if (createdAt.isEmpty || id.isEmpty) return null;

    return {'createdAt': createdAt, 'id': id};
  }

  String _cleanText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    if (text.isEmpty) return '';
    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return '';
    return text;
  }

  String _safeText(dynamic value) {
    return _cleanText(value);
  }

  Map<String, dynamic> _itemData(Map<String, dynamic> item) {
    final dataRaw = item['data'];

    if (dataRaw is Map<String, dynamic>) {
      return dataRaw;
    }

    if (dataRaw is Map) {
      return Map<String, dynamic>.from(dataRaw);
    }

    if (dataRaw is String) {
      final raw = dataRaw.trim();
      if (raw.isEmpty) return <String, dynamic>{};

      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    return <String, dynamic>{};
  }

  String _resolvedCtaAction(Map<String, dynamic> item) {
    final data = _itemData(item);

    return _safeText(
      data['cta_action'] ?? data['ctaAction'],
    ).toUpperCase();
  }

  bool _hasTransferReceiptAction(Map<String, dynamic> item) {
    final ctaAction = _resolvedCtaAction(item);
    return ctaAction == 'OPEN_TRANSFER_RECEIPT';
  }

  bool _hasVaultAction(Map<String, dynamic> item) {
    final ctaAction = _resolvedCtaAction(item);
    return ctaAction == 'OPEN_VAULT' ||
        ctaAction == '/VAULT' ||
        ctaAction == 'VAULT' ||
        ctaAction == '/COFFRE' ||
        ctaAction == 'COFFRE' ||
        ctaAction == '/COFFRE-FORT' ||
        ctaAction == 'COFFRE-FORT';
  }

  bool _hasGroupAction(Map<String, dynamic> item) {
    final ctaAction = _resolvedCtaAction(item);
    return ctaAction == 'OPEN_GROUP' ||
        ctaAction == 'OPEN_GROUP_HISTORY' ||
        ctaAction == '/GROUP' ||
        ctaAction == 'GROUP' ||
        ctaAction == '/GROUP_DETAILS' ||
        ctaAction == 'GROUP_DETAILS' ||
        ctaAction == '/GROUP_HISTORY' ||
        ctaAction == 'GROUP_HISTORY';
  }

  bool _isTransferNotification(Map<String, dynamic> item) {
    final type = _safeText(item['type']).toUpperCase();

    if (_hasTransferReceiptAction(item)) {
      return true;
    }

    return type == 'TRANSFER_SENT' ||
        type == 'TRANSFER_RECEIVED' ||
        type == 'TP_CREATED' ||
        type == 'TP_RECTIFIED' ||
        type == 'TP_EXECUTED' ||
        type == 'TP_FAILED';
  }

  bool _isVaultNotification(Map<String, dynamic> item) {
    final type = _safeText(item['type']).toUpperCase();
    final title = _safeText(item['title']).toLowerCase();
    final message = _safeText(item['message']).toLowerCase();
    final data = _itemData(item);

    final threadCode = _safeText(data['thread_code']).toLowerCase();
    final category = _safeText(data['category']).toUpperCase();

    if (_hasVaultAction(item)) {
      return true;
    }

    if (threadCode == 'vault' || category == 'VAULT') {
      return true;
    }

    if (type.contains('VAULT') ||
        type.contains('LOCK') ||
        type.contains('UNLOCK')) {
      return true;
    }

    if (title.contains('blocage') ||
        title.contains('déblocage') ||
        title.contains('deblocage') ||
        title.contains('coffre')) {
      return true;
    }

    if (message.contains('blocage') ||
        message.contains('déblocage') ||
        message.contains('deblocage') ||
        message.contains('coffre')) {
      return true;
    }

    return false;
  }

  bool _isGroupNotification(Map<String, dynamic> item) {
    final type = _safeText(item['type']).toUpperCase();
    final source = _safeText(item['source']).toUpperCase();
    final title = _safeText(item['title']).toLowerCase();
    final message = _safeText(item['message']).toLowerCase();
    final data = _itemData(item);

    final category = _safeText(data['category']).toUpperCase();
    final groupId = _safeText(data['group_id'] ?? data['groupId']);
    final cycleId = _safeText(data['cycle_id'] ?? data['cycleId']);

    if (_hasGroupAction(item)) {
      return true;
    }

    if (source == 'GROUP') {
      return true;
    }

    if (groupId.isNotEmpty || cycleId.isNotEmpty) {
      return true;
    }

    if (category == 'GROUP') {
      return true;
    }

    if (type.startsWith('GROUP_')) {
      return true;
    }

    if (title.contains('groupe') ||
        title.contains('cotisation') ||
        title.contains('cycle')) {
      return true;
    }

    if (message.contains('groupe') ||
        message.contains('cotisation') ||
        message.contains('cycle')) {
      return true;
    }

    return false;
  }

  bool _isDepositRequestNotification(Map<String, dynamic> item) {
    final type = _safeText(item['type']).toUpperCase();
    final title = _safeText(item['title']).toLowerCase();
    final message = _safeText(item['message']).toLowerCase();
    final data = _itemData(item);

    final category = _safeText(data['category']).toUpperCase();
    final ctaAction = _resolvedCtaAction(item);
    final threadCode = _safeText(data['thread_code']).toLowerCase();

    if (ctaAction == 'OPEN_DEPOSIT_REQUEST' ||
        ctaAction == 'OPEN_QR_REQUEST' ||
        ctaAction == 'OPEN_QR_DEPOSIT') {
      return true;
    }

    if (category == 'DEPOSIT_REQUEST' || threadCode == 'deposit_request') {
      return true;
    }

    if (type.contains('DEPOSIT_REQUEST') ||
        type.contains('QR_DEPOSIT') ||
        type.contains('QR_REQUEST')) {
      return true;
    }

    if (title.contains('demande de dépôt') ||
        title.contains('demande de depot') ||
        title.contains('qr généré') ||
        title.contains('qr genere')) {
      return true;
    }

    if (message.contains('qr généré') ||
        message.contains('qr genere') ||
        message.contains('demande de dépôt') ||
        message.contains('demande de depot')) {
      return true;
    }

    return false;
  }

  bool _isFundsReleasedNotification(Map<String, dynamic> item) {
    final type = _safeText(item['type']).toUpperCase();
    final title = _safeText(item['title']).toLowerCase();
    final message = _safeText(item['message']).toLowerCase();
    final data = _itemData(item);

    final ctaAction = _resolvedCtaAction(item);
    final category = _safeText(data['category']).toUpperCase();
    final threadCode = _safeText(data['thread_code']).toLowerCase();

    if (ctaAction == 'OPEN_RELEASE_HISTORY' ||
        ctaAction == 'OPEN_UNLOCK_HISTORY') {
      return true;
    }

    if (category == 'VAULT_RELEASE' || threadCode == 'vault_release') {
      return true;
    }

    if (type.contains('FUNDS_RELEASED') ||
        type.contains('UNLOCKED') ||
        type.contains('VAULT_RELEASED')) {
      return true;
    }

    if (title.contains('fonds débloqués') ||
        title.contains('fonds debloques') ||
        title.contains('déblocage') ||
        title.contains('deblocage')) {
      return true;
    }

    if (message.contains('fonds ont été débloqués') ||
        message.contains('fonds ont ete debloques') ||
        message.contains('montant reçu') ||
        message.contains('montant recu')) {
      return true;
    }

    return false;
  }

  Future<void> _openVaultFromNotification(Map<String, dynamic> item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const VaultScreen(),
      ),
    );
  }

  Future<void> _openTransferFromNotification(Map<String, dynamic> item) async {
    final data = _itemData(item);

    final reference = _safeText(data['reference']);
    final transferId = _safeText(data['transfer_id']);
    final direction = _safeText(data['direction']).toUpperCase();

    await HistoryNavigationEntry.open(
      initialReference: reference.isNotEmpty ? reference : null,
      initialTransactionId: transferId.isNotEmpty ? transferId : null,
      initialFilter: direction == 'IN'
          ? 'IN'
          : direction == 'OUT'
              ? 'OUT'
              : 'ALL',
    );

    if (!mounted) return;

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openGroupFromNotification(Map<String, dynamic> item) async {
    final data = _itemData(item);

    final model = GroupNotificationModel.fromJson({
      'id': _safeText(item['id']),
      'type': _safeText(item['type']),
      'source': _safeText(item['source']),
      'title': _safeText(item['title']),
      'message': _safeText(item['message']),
      'read': item['read'] == true,
      'createdAt': _safeText(item['createdAt']),
      'data': data,
    });

    final target = GroupNotificationRedirectResolver.fromNotification(model);

    if (target == null || target.groupId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Groupe introuvable dans cette notification'),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GroupNotificationRedirectPage(
          args: GroupNotificationRedirectArgs(
            token: widget.token,
            target: target,
          ),
        ),
      ),
    );
  }

  Future<void> _openDepositRequestNotification(
    Map<String, dynamic> item,
  ) async {
    final data = _itemData(item);

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DepositRequestDetailsPage(
          title: _safeText(item['title']),
          message: _safeText(item['message']),
          requestId: _safeText(data['request_id']),
          shortId: _safeText(data['short_id']),
          qrText: _safeText(data['qr_text']),
          requesterName: _safeText(data['requester_name']),
          requesterDpId: _safeText(data['requester_dp_id']),
          reason: _safeText(data['reason']),
          expiresAtIso: _safeText(data['expires_at']),
          amount: int.tryParse(_safeText(data['amount'])) ?? 0,
          status: _safeText(data['status']),
        ),
      ),
    );
  }

  Future<void> _openFundsReleasedNotification(
    Map<String, dynamic> item,
  ) async {
    final data = _itemData(item);

    final reference = _safeText(data['reference']);
    final transactionId = _safeText(
      _safeText(data['transaction_id']).isNotEmpty
          ? data['transaction_id']
          : data['transfer_id'],
    );

    if (reference.isNotEmpty || transactionId.isNotEmpty) {
      await HistoryNavigationEntry.open(
        initialReference: reference.isNotEmpty ? reference : null,
        initialTransactionId: transactionId.isNotEmpty ? transactionId : null,
        initialFilter: 'IN',
      );

      if (!mounted) return;

      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      return;
    }

    await _openVaultFromNotification(item);
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
      _items.clear();
    });

    _registerRefreshAttempt();

    try {
      final data = await NotificationsApiService.fetchNotifications(
        token: widget.token,
        limit: 50,
      );

      if (!mounted) return;

      setState(() {
        _items.addAll(data);
        _dedupeInPlace();
        _sortItemsDesc();
        _loading = false;
        _pauseRefreshUntil = null;
      });
    } catch (e) {
      if (_isTooManyRequestsError(e)) {
        _pauseRefreshUntil = DateTime.now().add(_retryAfterTooManyRequests);
      }

      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = NotificationsApiService.getErrorMessage(e);
      });
    }
  }

  Future<void> _refreshLatest() async {
    if (!mounted) return;
    if (_loading ||
        _markingAll ||
        _refreshingTop ||
        _silentRefreshing ||
        _items.isEmpty) {
      return;
    }

    if (!_canAttemptRefresh()) return;

    final cursor = _topCursorFromCurrentItems();
    if (cursor == null) return;

    _silentRefreshing = true;
    _registerRefreshAttempt();

    try {
      final data = await NotificationsApiService.refreshNotifications(
        token: widget.token,
        sinceCreatedAt: cursor['createdAt']!,
        sinceId: cursor['id']!,
      );

      final rawItems = data['items'];
      if (rawItems is! List) return;

      final fresh = rawItems
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (!mounted) return;
      if (fresh.isEmpty) return;

      setState(() {
        _items.insertAll(0, fresh);
        _dedupeInPlace();
        _sortItemsDesc();
        _pauseRefreshUntil = null;
      });
    } catch (e) {
      if (_isTooManyRequestsError(e)) {
        _pauseRefreshUntil = DateTime.now().add(_retryAfterTooManyRequests);
      }
    } finally {
      _silentRefreshing = false;
    }
  }

  Future<void> _markAllAsRead() async {
    if (_markingAll) return;

    setState(() => _markingAll = true);

    try {
      await NotificationsApiService.markAllAsRead(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        for (final item in _items) {
          item['read'] = true;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Toutes les notifications sont marquées comme lues'),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de marquer toutes les notifications'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _markingAll = false);
      }
    }
  }

  Future<void> _openNotification(Map<String, dynamic> item) async {
    final read = item['read'] == true;
    final id = '${item['id'] ?? ''}'.trim();

    if (!read && id.isNotEmpty) {
      try {
        await NotificationsApiService.markAsRead(
          id,
          token: widget.token,
        );

        if (mounted) {
          setState(() {
            item['read'] = true;
          });
        }
      } catch (_) {}
    }

    if (!mounted) return;

    if (_isGroupNotification(item)) {
      await _openGroupFromNotification(item);
      return;
    }

    if (_isDepositRequestNotification(item)) {
      await _openDepositRequestNotification(item);
      return;
    }

    if (_isFundsReleasedNotification(item)) {
      await _openFundsReleasedNotification(item);
      return;
    }

    if (_hasTransferReceiptAction(item)) {
      await _openTransferFromNotification(item);
      return;
    }

    if (_hasVaultAction(item)) {
      await _openVaultFromNotification(item);
      return;
    }

    if (_isTransferNotification(item)) {
      await _openTransferFromNotification(item);
      return;
    }

    if (_isVaultNotification(item)) {
      await _openVaultFromNotification(item);
      return;
    }

    await _navigateFromNotification(item);
  }

  Future<void> _navigateFromNotification(Map<String, dynamic> item) async {
    final type = _cleanText(item['type']).toUpperCase();
    final title = _cleanText(item['title']).toLowerCase();
    final message = _cleanText(item['message']).toLowerCase();
    final data = _itemData(item);

    final threadCode = _cleanText(data['thread_code']).toLowerCase();
    final direction = _cleanText(data['direction']).toUpperCase();
    final category = _cleanText(data['category']).toUpperCase();
    final ctaAction = _resolvedCtaAction(item);

    if (_isGroupNotification(item)) {
      await _openGroupFromNotification(item);
      return;
    }

    if (ctaAction == 'OPEN_TRANSFER_RECEIPT') {
      await _openTransferFromNotification(item);
      return;
    }

    if (ctaAction == 'OPEN_VAULT' ||
        ctaAction == '/VAULT' ||
        ctaAction == 'VAULT' ||
        ctaAction == '/COFFRE' ||
        ctaAction == 'COFFRE' ||
        ctaAction == '/COFFRE-FORT' ||
        ctaAction == 'COFFRE-FORT') {
      await _openVaultFromNotification(item);
      return;
    }

    if (threadCode == 'vault' ||
        category == 'VAULT' ||
        type.contains('VAULT') ||
        type.contains('LOCK') ||
        type.contains('UNLOCK') ||
        title.contains('blocage') ||
        title.contains('déblocage') ||
        title.contains('deblocage') ||
        title.contains('coffre') ||
        message.contains('blocage') ||
        message.contains('déblocage') ||
        message.contains('deblocage') ||
        message.contains('coffre')) {
      await _openVaultFromNotification(item);
      return;
    }

    if (threadCode == 'security' ||
        type == 'SECURITY_ALERT' ||
        ctaAction == 'OPEN_SECURITY') {
      await MessagesEntry.openThread(
        threadTitle: 'Sécurité',
        initialFilter: MessageFilter.alerts,
      );
      return;
    }

    if (threadCode == 'alerts' || type == 'SYSTEM_MESSAGE') {
      await MessagesEntry.openThread(
        threadTitle: 'Alertes & annonces',
        initialFilter: MessageFilter.alerts,
      );
      return;
    }

    if (type == 'TRANSFER_SENT' ||
        type == 'TRANSFER_RECEIVED' ||
        type == 'TP_CREATED' ||
        type == 'TP_RECTIFIED' ||
        type == 'TP_EXECUTED' ||
        type == 'TP_FAILED') {
      await _openTransferFromNotification(item);
      return;
    }

    if (direction == 'IN' || direction == 'OUT') {
      await _openTransferFromNotification(item);
      return;
    }

    await MessagesEntry.openInbox();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _items.where((e) => e['read'] != true).length;

    return Scaffold(
      backgroundColor: _bgSolid,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SizedBox(
                  height: 68,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            }
                          },
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.06),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                  color: Colors.black.withValues(alpha: 0.18),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white.withValues(alpha: 0.92),
                              size: 21,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 72),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Notifications',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 22,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                unreadCount > 0
                                    ? '$unreadCount non lue${unreadCount > 1 ? 's' : ''}'
                                    : 'Toutes les notifications',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white60,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_items.isNotEmpty)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _markingAll ? null : _markAllAsRead,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              _markingAll ? '...' : 'Tout lire',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: _loading
                      ? ListView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                          children: const [
                            _NotificationSkeleton(),
                            SizedBox(height: 10),
                            _NotificationSkeleton(),
                            SizedBox(height: 10),
                            _NotificationSkeleton(),
                            SizedBox(height: 10),
                            _NotificationSkeleton(),
                          ],
                        )
                      : _error != null
                          ? ListView(
                              padding: const EdgeInsets.all(24),
                              children: [
                                const SizedBox(height: 120),
                                const Icon(
                                  Icons.notifications_off_rounded,
                                  color: Colors.white54,
                                  size: 42,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Center(
                                  child: ElevatedButton(
                                    onPressed: _load,
                                    child: const Text('Réessayer'),
                                  ),
                                ),
                              ],
                            )
                          : _items.isEmpty
                              ? ListView(
                                  padding: const EdgeInsets.all(24),
                                  children: const [
                                    SizedBox(height: 120),
                                    Icon(
                                      Icons.notifications_none_rounded,
                                      color: Colors.white54,
                                      size: 42,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Aucune notification',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    14,
                                    16,
                                    110,
                                  ),
                                  itemCount: _items.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final item = _items[index];
                                    return _NotificationCard(
                                      item: item,
                                      onTap: () => _openNotification(item),
                                    );
                                  },
                                ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  const _NotificationCard({required this.item, required this.onTap});

  String _cleanText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    if (text.isEmpty) return '';
    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return '';
    return text;
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final hh = dt.hour.toString().padLeft(2, '0');
      final mn = dt.minute.toString().padLeft(2, '0');
      return '$dd/$mm • $hh:$mn';
    } catch (_) {
      return '--/-- • --:--';
    }
  }

  bool _looksLikeDpId(String value) {
    return RegExp(
      r'^(DP|SYS|GRP)-[A-Z0-9]{4,12}$',
    ).hasMatch(value.trim().toUpperCase());
  }

  String _cleanCounterpartyName(String rawName, String dpId) {
    final name = rawName.trim();
    final id = dpId.trim().toUpperCase();

    if (name.isEmpty) return '';
    if (_looksLikeDpId(name)) return '';
    if (id.isNotEmpty && name.toUpperCase() == id) return '';

    return name;
  }

  String _shortReference(String value) {
    final ref = value.trim();
    if (ref.isEmpty) return '';
    if (ref.length <= 22) return ref;
    return '${ref.substring(0, 8)}…${ref.substring(ref.length - 6)}';
  }

  String _compactMessage({
    required String message,
    required int amount,
    required String counterparty,
    required String type,
    required String threadCode,
    required String source,
    required String groupName,
  }) {
    if (source == 'GROUP' || type.startsWith('GROUP_')) {
      if (message.isNotEmpty) return message;
      if (groupName.isNotEmpty) return '$groupName • Notification groupe';
      return 'Notification groupe';
    }

    if (threadCode == 'alerts' || type == 'SYSTEM_MESSAGE') {
      return message.isNotEmpty ? message : 'Nouvelle annonce disponible';
    }

    if (threadCode == 'security' || type == 'SECURITY_ALERT') {
      return message.isNotEmpty
          ? message
          : 'Nouvelle alerte de sécurité disponible';
    }

    if (amount > 0 && counterparty.isNotEmpty) {
      return '$counterparty • ${_formatAmount(amount)} FCFA';
    }

    return message.isNotEmpty ? message : 'Notification';
  }

  _NotifVisual _resolveVisual({
    required String type,
    required String direction,
    required String threadCode,
    required String category,
    required String source,
  }) {
    if (source == 'GROUP' || category == 'GROUP' || type.startsWith('GROUP_')) {
      if (type == 'GROUP_CONTRIBUTION_REJECTED' ||
          type == 'GROUP_WITHDRAWAL_REJECTED') {
        return const _NotifVisual(
          icon: Icons.group_off_rounded,
          bgColor: Color(0xFF3A1C23),
          iconColor: Color(0xFFFF8A8A),
        );
      }

      if (type == 'GROUP_CONTRIBUTION_CONFIRMED' ||
          type == 'GROUP_CONTRIBUTION_RECEIVED' ||
          type == 'GROUP_MEMBER_CONTRIBUTION_RECEIVED' ||
          type == 'GROUP_CYCLE_RELEASED_BENEFICIARY' ||
          type == 'GROUP_CYCLE_RELEASED_ADMIN' ||
          type == 'GROUP_ADVANCE_RELEASED' ||
          type == 'GROUP_CONTRIBUTION_PARTIAL_RECEIVED') {
        return const _NotifVisual(
          icon: Icons.groups_rounded,
          bgColor: Color(0xFF143223),
          iconColor: Color(0xFF56E784),
        );
      }

      return const _NotifVisual(
        icon: Icons.groups_2_rounded,
        bgColor: Color(0xFF1D2940),
        iconColor: Color(0xFF6FB1FF),
      );
    }

    if (type == 'SECURITY_ALERT' ||
        threadCode == 'security' ||
        category == 'SECURITY') {
      return const _NotifVisual(
        icon: Icons.shield_outlined,
        bgColor: Color(0xFF173325),
        iconColor: Color(0xFF56E784),
      );
    }

    if (type == 'SYSTEM_MESSAGE' ||
        threadCode == 'alerts' ||
        category == 'ANNOUNCE' ||
        category == 'ANNOUNCEMENT' ||
        category == 'INFO' ||
        category == 'PROMO' ||
        category == 'UPDATE') {
      return const _NotifVisual(
        icon: Icons.campaign_rounded,
        bgColor: Color(0xFF3A2A14),
        iconColor: Color(0xFFFFB84D),
      );
    }

    if (type == 'TP_CREATED') {
      return const _NotifVisual(
        icon: Icons.schedule_rounded,
        bgColor: Color(0xFF251D3D),
        iconColor: Color(0xFFB18CFF),
      );
    }

    if (type == 'TP_EXECUTED') {
      return const _NotifVisual(
        icon: Icons.check_circle_outline_rounded,
        bgColor: Color(0xFF143223),
        iconColor: Color(0xFF56E784),
      );
    }

    if (type == 'TP_FAILED') {
      return const _NotifVisual(
        icon: Icons.error_outline_rounded,
        bgColor: Color(0xFF3A1C23),
        iconColor: Color(0xFFFF8A8A),
      );
    }

    if (type == 'TP_RECTIFIED') {
      return const _NotifVisual(
        icon: Icons.edit_calendar_rounded,
        bgColor: Color(0xFF1D2940),
        iconColor: Color(0xFF6FB1FF),
      );
    }

    if (direction == 'IN') {
      return const _NotifVisual(
        icon: Icons.south_west_rounded,
        bgColor: Color(0xFF133222),
        iconColor: Color(0xFF56E784),
      );
    }

    return const _NotifVisual(
      icon: Icons.notifications_active_rounded,
      bgColor: Color(0xFF1D2940),
      iconColor: Color(0xFF6FB1FF),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _cleanText(item['title']).isEmpty
        ? 'Notification'
        : _cleanText(item['title']);
    final message = _cleanText(item['message']);
    final createdAt = _cleanText(item['createdAt']);
    final isRead = item['read'] == true;
    final type = _cleanText(item['type']).toUpperCase();
    final source = _cleanText(item['source']).toUpperCase();

    Map<String, dynamic> data = <String, dynamic>{};
    final dataRaw = item['data'];

    if (dataRaw is Map<String, dynamic>) {
      data = dataRaw;
    } else if (dataRaw is Map) {
      data = Map<String, dynamic>.from(dataRaw);
    } else if (dataRaw is String) {
      final raw = dataRaw.trim();
      if (raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            data = decoded;
          } else if (decoded is Map) {
            data = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      }
    }

    final direction = _cleanText(data['direction']).toUpperCase();
    final threadCode = _cleanText(data['thread_code']).toLowerCase();
    final category = _cleanText(data['category']).toUpperCase();
    final rawCounterparty = _cleanText(data['counterparty_name']);
    final counterpartyDpId = _cleanText(data['counterparty_dp_id']);
    final groupName = _cleanText(data['group_name'] ?? data['groupName']);
    final groupId = _cleanText(data['group_id'] ?? data['groupId']);

    final counterparty = _cleanCounterpartyName(
      rawCounterparty,
      counterpartyDpId,
    );

    final amount = (data['amount'] is num)
        ? (data['amount'] as num).toInt()
        : int.tryParse(_cleanText(data['amount'])) ?? 0;

    final fullReference = _cleanText(data['reference']);
    final referenceShortRaw = _cleanText(data['reference_short']);
    final reference = referenceShortRaw.isNotEmpty
        ? referenceShortRaw
        : _shortReference(fullReference);

    final visual = _resolveVisual(
      type: type,
      direction: direction,
      threadCode: threadCode,
      category: category,
      source: source,
    );

    final subtitle = _compactMessage(
      message: message,
      amount: amount,
      counterparty: counterparty,
      type: type,
      threadCode: threadCode,
      source: source,
      groupName: groupName,
    );

    final metaLabel = groupName.isNotEmpty
        ? groupName
        : counterparty.isNotEmpty
            ? counterparty
            : groupId.isNotEmpty
                ? groupId
                : reference.isNotEmpty
                    ? reference
                    : threadCode == 'alerts'
                        ? 'Annonce'
                        : threadCode == 'security'
                            ? 'Sécurité'
                            : '';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isRead ? const Color(0xFF1B2732) : const Color(0xFF223240),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isRead
                ? Colors.white.withValues(alpha: 0.06)
                : visual.iconColor.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: visual.bgColor,
              ),
              child: Icon(visual.icon, color: visual.iconColor, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(
                              alpha: isRead ? 0.88 : 1,
                            ),
                            fontWeight:
                                isRead ? FontWeight.w700 : FontWeight.w800,
                            fontSize: 13.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatDate(createdAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.50),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.70),
                      fontSize: 11.4,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (metaLabel.isNotEmpty || !isRead) ...[
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        if (metaLabel.isNotEmpty)
                          Flexible(
                            child: Text(
                              metaLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.52),
                                fontSize: 10.6,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (!isRead) ...[
                          const SizedBox(width: 8),
                          const _UnreadDot(),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF4DA3FF),
        boxShadow: [
          BoxShadow(
            blurRadius: 8,
            color: const Color(0xFF4DA3FF).withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _NotifVisual {
  final IconData icon;
  final Color bgColor;
  final Color iconColor;

  const _NotifVisual({
    required this.icon,
    required this.bgColor,
    required this.iconColor,
  });
}

class _NotificationSkeleton extends StatefulWidget {
  const _NotificationSkeleton();

  @override
  State<_NotificationSkeleton> createState() => _NotificationSkeletonState();
}

class _NotificationSkeletonState extends State<_NotificationSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Container(
          height: 78,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.0 + (_controller.value * 2), 0),
              end: Alignment(1.0 + (_controller.value * 2), 0),
              colors: const [
                Color(0xFF223240),
                Color(0xFF2A3A48),
                Color(0xFF223240),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
        );
      },
    );
  }
}
