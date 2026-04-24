import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';
import 'package:distribpay/features/auth/login/login_screen.dart';
import 'package:distribpay/features/auth/user_api_service.dart';
import 'package:distribpay/features/dashboard/dashboard_actions.dart';
import 'package:distribpay/features/dashboard/widgets/dashboard_bottom_nav.dart';
import 'package:distribpay/features/funds/vault_screen.dart';
import 'package:distribpay/features/messages/screens/messages_screen.dart';
import 'package:distribpay/features/notifications/notifications_api_service.dart';
import 'package:distribpay/features/notifications/notifications_screen.dart';
import 'package:distribpay/features/profile/kyc/kyc_start_screen.dart';
import 'package:distribpay/features/profile/profile_header.dart';
import 'package:distribpay/features/profile/profile_overlay_panel.dart';
import 'package:distribpay/features/profile/profile_section.dart';
import 'package:distribpay/features/profile/security/change_pin_screen.dart';
import 'package:distribpay/features/profile/security/otp_verification_screen.dart';
import 'package:distribpay/features/profile/security/replace_card_screen.dart';
import 'package:distribpay/features/scan/scan_qr_screen.dart';
import 'package:distribpay/features/support/support_screen.dart';
import 'package:distribpay/features/transactions/history_screen.dart';
import 'package:distribpay/features/transactions/history_entry.dart';
import 'package:distribpay/features/transactions/transactions_api_service.dart';
import 'package:distribpay/features/notifications/push_notification_service.dart';
import 'package:distribpay/features/messages/messages_entry.dart';
import 'package:distribpay/features/messages/models/chat_thread.dart';
import 'package:distribpay/features/messages/services/messages_api_service.dart';
import 'package:provider/provider.dart' as provider;

import 'package:distribpay/features/referral/referral_service.dart';
import 'package:distribpay/features/referral/referral_screen.dart';

import 'ads/ads_slider.dart';
import 'balance/balance_card.dart';
import 'header/header_widget.dart';

class BalanceApiService {
  static Future<Map<String, dynamic>> fetchBalanceRaw() async {
    final data = await ApiClient.get('/account/balance/raw');
    return data;
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const Duration _liveRefreshInterval = Duration(seconds: 12);

  static const Color _bgTop = Color(0xFF0F1822);
  static const Color _bgBottom = Color(0xFF1A2631);
  static const Color _bgSolid = Color(0xFF131D27);

  int _tabIndex = 0;
  int _lastNonScannerTab = 0;

  String _userName = "Utilisateur";
  String _userId = "DP-…";
  String _accountTypeLabel = "Personnel";

  String get userName => _userName;
  String get userId => _userId;
  String get accountTypeLabel => _accountTypeLabel;

  int _mainBalance = 0;
  int _lockedBalance = 0;
  bool _balanceLoading = true;
  String? _balanceError;

  String _contact = '';
  bool _deviceRecognized = false;
  bool _notificationsEnabled = true;

  int get mainBalance => _mainBalance;
  int get lockedBalance => _lockedBalance;

  int _unreadNotificationsCount = 0;

  int _unreadMessagesCount = 0;
  List<_DashboardMessageAlert> _dashboardMessageAlerts = const [];

  bool _moreOpen = false;
  late final AnimationController _moreCtrl;

  bool _txLoading = true;
  String? _txError;
  List<Map<String, dynamic>> _recentTx = const [];

  bool _loadingKyc = true;
  KycStatus _kycStatus = KycStatus.none;

  bool _kycAlertSeen = false;
  bool _securityAlertSeen = false;

  static const String _kProfilePhotoPathKeyPrefix = 'profile_photo_path';

  String? _profilePhotoPath;
  String? _profilePhotoUrl;

  static const String _kPendingUnlockActiveKey = 'vault_pending_active';
  static const String _kPendingUnlockEndsAtKey = 'vault_pending_ends_at_ms';
  static const String _kPendingUnlockAmountKey = 'vault_pending_amount';
  static const String _kPendingUnlockPenaltyKey = 'vault_pending_penalty';
  static const String _kPendingUnlockNetKey = 'vault_pending_net';
  static const String _kKycAlertSeenKey = 'dashboard_alert_kyc_seen';
  static const String _kSecurityAlertSeenKey = 'dashboard_alert_security_seen';

  PendingUnlockUi? _pendingUnlock;
  Timer? _pendingTicker;
  Timer? _liveRefreshTimer;

  bool _liveRefreshing = false;
  bool _profileOpen = false;
  bool _dashboardBooting = false;
  bool _dashboardBootCompleted = false;
  bool _balanceHidden = false;

  MessageFilter _messagesInitialFilter = MessageFilter.all;
  String? _messagesAutoOpenThreadTitle;
  int _messagesOpenNonce = 0;

  String? _historyInitialReference;
  String? _historyInitialTransactionId;
  String _historyInitialFilter = 'ALL';
  int _historyOpenNonce = 0;

  static const List<String> _fallbackAds = [
    'assets/ads/ad1.jpg',
    'assets/ads/ad2.jpg',
    'assets/ads/ad3.jpg',
    'assets/ads/ad4.jpg',
    'assets/ads/ad5.jpg',
  ];

  List<String> _ads = List<String>.from(_fallbackAds);
  Duration _adsAutoPlayInterval = const Duration(seconds: 15);

  String get _photoPrefsKey => '${_kProfilePhotoPathKeyPrefix}_$_userId';

  String _safeId(String v) => v.replaceAll(RegExp(r'[^a-zA-Z0-9-]'), '_');

  void _toggleMore() {
    setState(() => _moreOpen = !_moreOpen);
    if (_moreOpen) {
      _moreCtrl.forward(from: 0);
    } else {
      _moreCtrl.reverse();
    }
  }

  void _closeMore() {
    if (!_moreOpen) return;
    setState(() => _moreOpen = false);
    _moreCtrl.reverse();
  }

  static const String _kBalanceVisibilityKeyPrefix = 'balance_hidden';

  String get _balanceVisibilityPrefsKey {
    final raw = _userId.trim().isNotEmpty ? _userId.trim() : _contact.trim();
    final safe = raw.isEmpty ? 'default' : _safeId(raw);
    return '${_kBalanceVisibilityKeyPrefix}_$safe';
  }

  Future<void> _loadBalanceVisibilityPreference() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _balanceHidden = prefs.getBool(_balanceVisibilityPrefsKey) ?? false;
    });
  }

  Future<void> _setBalanceHidden(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_balanceVisibilityPrefsKey, value);

    if (!mounted) return;

    setState(() {
      _balanceHidden = value;
    });
  }

  Future<void> _toggleBalanceVisibility() async {
    await _setBalanceHidden(!_balanceHidden);
  }

  void _handleMessagesEntryChanged() {
    final intent = MessagesEntry.notifier.value;
    if (intent == null || !mounted) return;

    _closeMore();
    _closeProfile();

    setState(() {
      _tabIndex = 1;
      _lastNonScannerTab = 1;
      _messagesInitialFilter = intent.filter;
      _messagesAutoOpenThreadTitle =
          intent.openThreadDirectly ? intent.threadTitle : null;
      _messagesOpenNonce = intent.nonce;
    });

    MessagesEntry.clear();
  }

  void _handleHistoryEntryChanged() {
    final intent = HistoryNavigationEntry.notifier.value;
    if (intent == null || !mounted) return;

    _closeMore();
    _closeProfile();

    setState(() {
      _tabIndex = 3;
      _lastNonScannerTab = 3;
      _historyInitialReference = intent.initialReference;
      _historyInitialTransactionId = intent.initialTransactionId;
      _historyInitialFilter = intent.initialFilter;
      _historyOpenNonce = intent.nonce;
    });

    HistoryNavigationEntry.clear();
  }

  void _openPushTestsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return SafeArea(
          top: false,
          child: DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.55,
            maxChildSize: 0.92,
            expand: false,
            builder: (sheetContext, scrollController) {
              return Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF17212B),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                      color: Colors.black.withValues(alpha: 0.32),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Tests notifications & messagerie',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sur Windows, utilise surtout les ouvertures directes pour valider le routage.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.66),
                        fontSize: 12.1,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _PushSectionTitle('Ouverture directe'),
                    const SizedBox(height: 10),
                    _PushTestButton(
                      label: 'Ouvrir inbox',
                      icon: Icons.mail_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await MessagesEntry.openInbox();
                      },
                    ),
                    const SizedBox(height: 8),
                    _PushTestButton(
                      label: 'Ouvrir alertes',
                      icon: Icons.notifications_active_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await MessagesEntry.openAlerts();
                      },
                    ),
                    const SizedBox(height: 8),
                    _PushTestButton(
                      label: 'Ouvrir support',
                      icon: Icons.support_agent_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await MessagesEntry.openSupport();
                      },
                    ),
                    const SizedBox(height: 8),
                    _PushTestButton(
                      label: 'Ouvrir thread Sécurité',
                      icon: Icons.shield_outlined,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await MessagesEntry.openThread(
                          threadTitle: 'Sécurité',
                          initialFilter: MessageFilter.alerts,
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _PushTestButton(
                      label: 'Ouvrir thread Alertes',
                      icon: Icons.campaign_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await MessagesEntry.openThread(
                          threadTitle: 'Alertes & annonces',
                          initialFilter: MessageFilter.alerts,
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    const _PushSectionTitle('Notification locale'),
                    const SizedBox(height: 10),
                    _PushTestButton(
                      label: 'Notifier inbox',
                      icon: Icons.mail_outline_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await PushNotificationService.instance
                            .showLocalNotification(
                          title: 'DistribPay',
                          body: 'Ouvrir toute la messagerie',
                          payload: 'inbox',
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _PushTestButton(
                      label: 'Notifier alertes',
                      icon: Icons.notifications_none_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await PushNotificationService.instance
                            .showLocalNotification(
                          title: 'Nouvelle alerte',
                          body: 'Ouvrir le centre d’alertes',
                          payload: 'alerts',
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _PushTestButton(
                      label: 'Notifier support',
                      icon: Icons.headset_mic_rounded,
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await PushNotificationService.instance
                            .showLocalNotification(
                          title: 'Support DistribPay',
                          body: 'Ouvrir le support',
                          payload: 'support',
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Fermer',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _loadBalance({bool silent = false}) async {
    try {
      if (mounted && !silent) {
        setState(() {
          _balanceLoading = true;
          _balanceError = null;
        });
      }

      final data = await BalanceApiService.fetchBalanceRaw();
      if (!mounted) return;

      setState(() {
        _mainBalance = (data['balance_available'] as num?)?.toInt() ?? 0;
        _lockedBalance = (data['balance_reserved'] as num?)?.toInt() ?? 0;
        _balanceLoading = false;
        _balanceError = null;
      });
    } catch (e) {
      if (!mounted) return;

      if (silent) {
        setState(() {
          _balanceError = null;
        });
        return;
      }

      setState(() {
        _balanceError = e.toString().replaceFirst('Exception: ', '');
        _balanceLoading = false;
      });
    }
  }

  Future<void> _refreshBalanceSilently() async {
    try {
      final data = await BalanceApiService.fetchBalanceRaw();
      if (!mounted) return;

      final nextMain = (data['balance_available'] as num?)?.toInt() ?? 0;
      final nextLocked = (data['balance_reserved'] as num?)?.toInt() ?? 0;

      if (_mainBalance == nextMain &&
          _lockedBalance == nextLocked &&
          _balanceError == null) {
        return;
      }

      setState(() {
        _mainBalance = nextMain;
        _lockedBalance = nextLocked;
        _balanceLoading = false;
        _balanceError = null;
      });
    } catch (_) {}
  }

  Future<void> _loadUnreadNotificationsCount() async {
    try {
      final count = await NotificationsApiService.fetchUnreadCount();
      if (!mounted) return;

      setState(() {
        _unreadNotificationsCount = count;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _unreadNotificationsCount = 0;
      });
    }
  }

  Future<void> _refreshUnreadNotificationsCountSilently() async {
    try {
      final count = await NotificationsApiService.fetchUnreadCount();
      if (!mounted) return;

      if (_unreadNotificationsCount == count) return;

      setState(() {
        _unreadNotificationsCount = count;
      });
    } catch (_) {}
  }

  MessageFilter _messageFilterFromThread(ChatThread thread) {
    if (thread.type == ChatThreadType.support || thread.isSupport) {
      return MessageFilter.support;
    }

    if (thread.type == ChatThreadType.alerts ||
        thread.type == ChatThreadType.security) {
      return MessageFilter.alerts;
    }

    return MessageFilter.all;
  }

  IconData _iconForThreadType(ChatThreadType type) {
    switch (type) {
      case ChatThreadType.alerts:
        return Icons.campaign_rounded;
      case ChatThreadType.security:
        return Icons.shield_outlined;
      case ChatThreadType.support:
        return Icons.support_agent_rounded;
      case ChatThreadType.regular:
        return Icons.notifications_none_rounded;
    }
  }

  Future<void> _loadUnreadMessagesAndAlerts() async {
    try {
      final threads = await MessagesApiService.fetchThreads();
      if (!mounted) return;

      final totalUnread =
          threads.fold<int>(0, (sum, item) => sum + item.unreadCount);

      final visibleAlerts = threads.where((thread) {
        final isAlertLike = thread.type == ChatThreadType.alerts ||
            thread.type == ChatThreadType.security ||
            thread.type == ChatThreadType.support ||
            thread.isSupport;

        return isAlertLike;
      }).toList()
        ..sort((a, b) => b.lastAt.compareTo(a.lastAt));

      final normalized = visibleAlerts.take(3).map((thread) {
        return _DashboardMessageAlert(
          title: thread.title.trim().isEmpty ? 'Messagerie' : thread.title,
          subtitle: thread.lastMessage.trim().isEmpty
              ? 'Aucun message'
              : thread.lastMessage,
          threadTitle: thread.title,
          filter: _messageFilterFromThread(thread),
          threadType: thread.type,
          isNew: thread.unreadCount > 0,
        );
      }).toList();

      setState(() {
        _unreadMessagesCount = totalUnread;
        _dashboardMessageAlerts = normalized;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _unreadMessagesCount = 0;
        _dashboardMessageAlerts = const [];
      });
    }
  }

  Future<void> _openDashboardAlertThread(_DashboardMessageAlert alert) async {
    _closeMore();
    _closeProfile();

    await MessagesEntry.openThread(
      threadTitle: alert.threadTitle,
      initialFilter: alert.filter,
    );

    if (!mounted) return;
    await _refreshLiveData();
  }

  bool _isAdCurrentlyVisible(Map<String, dynamic> item) {
    final active = item['active'] != false;
    if (!active) return false;

    final now = DateTime.now();

    final startsAtRaw = (item['startsAt'] ?? '').toString().trim();
    if (startsAtRaw.isNotEmpty) {
      try {
        final startsAt = DateTime.parse(startsAtRaw).toLocal();
        if (now.isBefore(startsAt)) return false;
      } catch (_) {}
    }

    final endsAtRaw = (item['endsAt'] ?? '').toString().trim();
    if (endsAtRaw.isNotEmpty) {
      try {
        final endsAt = DateTime.parse(endsAtRaw).toLocal();
        if (now.isAfter(endsAt)) return false;
      } catch (_) {}
    }

    return true;
  }

  String _resolveAdImageUrl(String rawImage) {
    final image = rawImage.trim();
    if (image.isEmpty) return '';

    if (image.startsWith('http://') || image.startsWith('https://')) {
      return image;
    }

    final base = ApiClient.baseUrl.endsWith('/')
        ? ApiClient.baseUrl.substring(0, ApiClient.baseUrl.length - 1)
        : ApiClient.baseUrl;

    if (image.startsWith('/')) {
      return '$base$image';
    }

    return '$base/$image';
  }

  Future<void> _loadDashboardAds() async {
    try {
      final dynamic response = await ApiClient.get(
        '/public/ads',
        auth: false,
      );

      List<dynamic> rawItems = const [];

      if (response is Map) {
        final map = Map<String, dynamic>.from(response);

        if (map['items'] is List) {
          rawItems = List<dynamic>.from(map['items']);
        } else if (map['data'] is List) {
          rawItems = List<dynamic>.from(map['data']);
        } else if (map['data'] is Map) {
          final nestedData = Map<String, dynamic>.from(map['data']);
          if (nestedData['items'] is List) {
            rawItems = List<dynamic>.from(nestedData['items']);
          }
        }
      } else if (response is List) {
        rawItems = List<dynamic>.from(response);
      }

      final normalizedItems = rawItems
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where(_isAdCurrentlyVisible)
          .toList();

      normalizedItems.sort(
        (a, b) => (a['order'] as num? ?? 0).compareTo(b['order'] as num? ?? 0),
      );

      final images = normalizedItems
          .map((item) {
            final rawImage =
                (item['image'] ?? item['imageUrl'] ?? '').toString().trim();
            return _resolveAdImageUrl(rawImage);
          })
          .where((image) => image.isNotEmpty)
          .toList();

      int? rotationMs;
      for (final item in normalizedItems) {
        final raw = item['rotationMs'];
        if (raw is num && raw.toInt() > 0) {
          rotationMs = raw.toInt();
          break;
        }
        final parsed = int.tryParse('${raw ?? ''}');
        if (parsed != null && parsed > 0) {
          rotationMs = parsed;
          break;
        }
      }

      debugPrint('ADS RESPONSE => $response');
      debugPrint('ADS IMAGES => $images');
      debugPrint('ADS ROTATION => ${rotationMs ?? 15000} ms');

      if (!mounted) return;

      setState(() {
        _ads = images.isNotEmpty ? images : List<String>.from(_fallbackAds);
        _adsAutoPlayInterval = Duration(
          milliseconds:
              rotationMs != null && rotationMs > 0 ? rotationMs : 15000,
        );
      });
    } catch (e) {
      debugPrint('ADS LOAD ERROR => $e');

      if (!mounted) return;

      setState(() {
        _ads = List<String>.from(_fallbackAds);
        _adsAutoPlayInterval = const Duration(seconds: 15);
      });
    }
  }

  Future<void> _loadRecentTransactions({bool silent = false}) async {
    if (!mounted) return;

    if (!silent) {
      setState(() {
        _txLoading = true;
        _txError = null;
      });
    }

    try {
      final items = await TransactionsApiService.fetchRecent(limit: 5);
      if (!mounted) return;

      setState(() {
        _recentTx = items;
        _txLoading = false;
        _txError = null;
      });
    } catch (e) {
      if (!mounted) return;

      if (silent) {
        setState(() {
          _txError = null;
        });
        return;
      }

      setState(() {
        _txError = e.toString().replaceFirst('Exception: ', '');
        _txLoading = false;
      });
    }
  }

  bool _sameRecentTransactions(
    List<Map<String, dynamic>> a,
    List<Map<String, dynamic>> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;

    for (int i = 0; i < a.length; i++) {
      final aRef = '${a[i]['reference'] ?? ''}';
      final bRef = '${b[i]['reference'] ?? ''}';

      final aCreated = '${a[i]['createdAt'] ?? ''}';
      final bCreated = '${b[i]['createdAt'] ?? ''}';

      final aAmount = '${a[i]['amount'] ?? ''}';
      final bAmount = '${b[i]['amount'] ?? ''}';

      final aDir = '${a[i]['direction'] ?? ''}';
      final bDir = '${b[i]['direction'] ?? ''}';

      if (aRef != bRef ||
          aCreated != bCreated ||
          aAmount != bAmount ||
          aDir != bDir) {
        return false;
      }
    }

    return true;
  }

  Future<void> _refreshRecentTransactionsSilently() async {
    try {
      final items = await TransactionsApiService.fetchRecent(limit: 5);
      if (!mounted) return;

      if (_sameRecentTransactions(_recentTx, items) && _txError == null) {
        return;
      }

      setState(() {
        _recentTx = items;
        _txLoading = false;
        _txError = null;
      });
    } catch (_) {}
  }

  Future<void> _refreshLiveData() async {
    if (!mounted || _liveRefreshing || !_dashboardBootCompleted) return;

    _liveRefreshing = true;
    try {
      await Future.wait([
        _refreshRecentTransactionsSilently(),
        _refreshBalanceSilently(),
        _refreshUnreadNotificationsCountSilently(),
        _loadUnreadMessagesAndAlerts(),
      ]);
    } finally {
      _liveRefreshing = false;
    }
  }

  void _startLiveRefreshTimer() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(_liveRefreshInterval, (_) async {
      if (!mounted) return;
      if (_tabIndex == 1 || _profileOpen) return;
      await _refreshLiveData();
    });
  }

  void _restartLiveRefreshTimer() {
    _startLiveRefreshTimer();
  }

  Future<void> _loadAlertSeenState() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _kycAlertSeen = prefs.getBool(_kKycAlertSeenKey) ?? false;
      _securityAlertSeen = prefs.getBool(_kSecurityAlertSeenKey) ?? false;
    });
  }

  Future<void> _markKycAlertSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kKycAlertSeenKey, true);

    if (!mounted) return;
    setState(() {
      _kycAlertSeen = true;
    });
  }

  Future<void> _markSecurityAlertSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSecurityAlertSeenKey, true);

    if (!mounted) return;
    setState(() {
      _securityAlertSeen = true;
    });
  }

  Future<void> _refreshAll({bool silent = false}) async {
    await Future.wait([
      _loadRecentTransactions(silent: silent),
      _loadBalance(silent: silent),
      _loadUnreadNotificationsCount(),
      _loadUnreadMessagesAndAlerts(),
    ]);
  }

  Future<void> _refreshFullDashboard({bool silent = false}) async {
    try {
      await _loadMe(forceRefresh: true);
      await _loadKycStatus();

      await Future.wait([
        _loadRecentTransactions(silent: silent),
        _loadBalance(silent: silent),
        _loadUnreadNotificationsCount(),
        _loadUnreadMessagesAndAlerts(),
        _loadDashboardAds(),
      ]);
    } catch (e) {
      debugPrint('[DASHBOARD][REFRESH_FULL][ERROR] $e');
    }
  }

  Future<void> _loadKycStatus() async {
    try {
      final verified = await AutoLoginService.isKycVerified();
      final savedStatus = await AutoLoginService.getKycStatus();

      final normalizedStatus = savedStatus.trim().toLowerCase();

      KycStatus status;
      if (verified || normalizedStatus == 'approved') {
        status = KycStatus.approved;
      } else if (normalizedStatus == 'pending') {
        status = KycStatus.pending;
      } else if (normalizedStatus == 'rejected') {
        status = KycStatus.rejected;
      } else {
        status = KycStatus.none;
      }

      if (!mounted) return;
      setState(() {
        _kycStatus = status;
        _loadingKyc = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _kycStatus = KycStatus.none;
        _loadingKyc = false;
      });
    }
  }

  Future<void> _loadProfilePhoto() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_photoPrefsKey);

    if (!mounted) return;

    if (path != null && path.trim().isNotEmpty && File(path).existsSync()) {
      setState(() => _profilePhotoPath = path.trim());
    } else {
      await prefs.remove(_photoPrefsKey);
      if (!mounted) return;
      setState(() => _profilePhotoPath = null);
    }
  }

  Future<void> _pickProfilePhoto() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;

      Uint8List? bytes = picked.bytes;
      if (bytes == null && picked.path != null) {
        bytes = await File(picked.path!).readAsBytes();
      }

      if (bytes == null || bytes.isEmpty) return;

      final lowerName = picked.name.toLowerCase();

      final ext = () {
        if (lowerName.endsWith('.jpg') || lowerName.endsWith('.jpeg')) {
          return 'jpg';
        }
        if (lowerName.endsWith('.png')) return 'png';
        if (lowerName.endsWith('.webp')) return 'webp';
        return 'png';
      }();

      final mime = () {
        switch (ext) {
          case 'jpg':
            return 'image/jpeg';
          case 'png':
            return 'image/png';
          case 'webp':
            return 'image/webp';
          default:
            return 'image/png';
        }
      }();

      final base64Image = base64Encode(bytes);
      final dataUrl = 'data:$mime;base64,$base64Image';

      final response = await ApiClient.patch(
        '/auth/me/profile-photo',
        token: await ApiClient.getAccessToken(),
        body: {
          'avatar_base64': dataUrl,
          'file_name': picked.name,
          'photo_visible_to_public': true,
        },
      );

      final avatarUrl = (response['avatar_url'] ??
              response['avatarUrl'] ??
              response['photo_url'] ??
              '')
          .toString()
          .trim();

      final dir = await getApplicationDocumentsDirectory();
      final safeUser = _safeId(_userId.trim());
      final savedPath =
          '${dir.path}${Platform.pathSeparator}profile_photo__$safeUser.$ext';

      final savedFile = File(savedPath);
      await savedFile.writeAsBytes(bytes, flush: true);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_photoPrefsKey, savedFile.path);

      if (avatarUrl.isNotEmpty) {
        await AutoLoginService.saveAvatarUrl(avatarUrl);
      }

      UserApiService.clearCache();
      await _loadProfilePhoto();
      await _loadBalanceVisibilityPreference();
      await _loadMe(forceRefresh: true);

      if (!mounted) return;

      setState(() {
        _profilePhotoPath = savedFile.path;
        if (avatarUrl.isNotEmpty) {
          _profilePhotoUrl = avatarUrl;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo de profil mise à jour avec succès.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impossible de mettre à jour la photo : ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  Future<void> _loadPendingUnlockFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final active = prefs.getBool(_kPendingUnlockActiveKey) ?? false;

    if (!active) {
      if (!mounted) return;
      setState(() => _pendingUnlock = null);
      return;
    }

    final endsAtMs = prefs.getInt(_kPendingUnlockEndsAtKey) ?? 0;
    final amount = prefs.getInt(_kPendingUnlockAmountKey) ?? 0;
    final penalty = prefs.getInt(_kPendingUnlockPenaltyKey) ?? 0;
    final net = prefs.getInt(_kPendingUnlockNetKey) ?? 0;

    final endsAt = DateTime.fromMillisecondsSinceEpoch(endsAtMs);

    if (!mounted) return;
    setState(() {
      _pendingUnlock = PendingUnlockUi(
        amount: amount,
        penaltyAmount: penalty,
        netAmount: net,
        endsAt: endsAt,
      );
    });
  }

  void _startPendingTicker() {
    _pendingTicker?.cancel();

    _pendingTicker = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      final p = _pendingUnlock;
      if (p == null) return;

      final now = DateTime.now();
      if (now.isAfter(p.endsAt)) {
        t.cancel();
        _handlePendingExpired();
      } else {
        if (mounted) setState(() {});
      }
    });
  }

  Future<void> _handlePendingExpired() async {
    await _clearPendingUnlock();

    if (!mounted) return;
    setState(() => _pendingUnlock = null);

    await _loadBalance();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Déblocage terminé.")),
    );
  }

  Future<void> _clearPendingUnlock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPendingUnlockActiveKey, false);
    await prefs.remove(_kPendingUnlockEndsAtKey);
    await prefs.remove(_kPendingUnlockAmountKey);
    await prefs.remove(_kPendingUnlockPenaltyKey);
    await prefs.remove(_kPendingUnlockNetKey);
  }

  Future<void> _cancelPendingUnlock() async {
    await _clearPendingUnlock();

    _pendingTicker?.cancel();
    _pendingTicker = null;

    if (!mounted) return;
    setState(() => _pendingUnlock = null);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Déblocage annulé.")),
    );
  }

  void _openPendingCancelSheet() {
    final p = _pendingUnlock;
    if (p == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.40),
      builder: (_) {
        return SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF17204A).withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      blurRadius: 18,
                      offset: Offset(0, 12),
                      color: Color(0x65000000),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            height: 32,
                            width: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 19,
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Déblocage en cours",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _MiniLine(
                      label: "Montant",
                      value: _fmtFcfa(p.amount),
                    ),
                    const SizedBox(height: 8),
                    _MiniLine(
                      label: "Pénalité",
                      value: _fmtFcfa(p.penaltyAmount),
                    ),
                    const SizedBox(height: 8),
                    _MiniLine(
                      label: "Net reçu",
                      value: _fmtFcfa(p.netAmount),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B6B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _cancelPendingUnlock();
                        },
                        child: const Text(
                          "Annuler le déblocage",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static String _fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return "$s FCFA";
  }

  Future<void> _prepareProfileOverlayData() async {
    await _loadKycStatus();

    try {
      await provider.Provider.of<ReferralService>(
        context,
        listen: false,
      ).loadAll();
    } catch (_) {}
  }

  Future<void> _openProfile() async {
    if (_profileOpen) return;

    _closeMore();
    await _prepareProfileOverlayData();

    if (!mounted) return;
    setState(() => _profileOpen = true);
  }

  void _closeProfile() {
    if (!_profileOpen) return;
    setState(() => _profileOpen = false);
  }

  Future<void> _openHeaderOverlay() async {
    _closeMore();
    _closeProfile();

    await _prepareProfileOverlayData();
    if (!mounted) return;

    ProfileHeaderOverlay.show(
      context,
      userName: userName,
      userId: userId,
      accountTypeLabel: accountTypeLabel,
      initials: _initialsFromName(userName, fallback: "U"),
      kycStatus: _kycStatus,
      loadingKyc: _loadingKyc,
      photoPath: _profilePhotoPath,
      photoUrl: _profilePhotoUrl,
      onTapEdit: () {
        Navigator.of(context).pop();
        _openProfile();
      },
    );
  }

  Future<String> _resolveToken() async {
    final token = await ApiClient.getAccessToken();
    return token ?? '';
  }

  Future<void> _openNotificationsPreview() async {
    _closeMore();
    _closeProfile();

    final token = await _resolveToken();

    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(token: token),
      ),
    );

    if (!mounted) return;
    await _refreshLiveData();
  }

  Future<void> _openHistoryInbox() async {
    _closeMore();
    _closeProfile();

    if (!mounted) return;

    setState(() {
      _tabIndex = 3;
      _lastNonScannerTab = 3;

      // ✅ ouverture manuelle de l’historique :
      // on efface toute ancienne intention d’auto-ouverture
      _historyInitialReference = null;
      _historyInitialTransactionId = null;
      _historyInitialFilter = 'ALL';
      _historyOpenNonce++;
    });
  }

  Future<void> _openSupportScreen() async {
    _closeMore();
    _closeProfile();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SupportScreen(),
      ),
    );

    if (!mounted) return;
    await _refreshLiveData();
  }

  Future<void> _openSecurityFlow() async {
    _closeMore();
    _closeProfile();

    await _markSecurityAlertSeen();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          nextRoute: const ChangePinScreen(),
        ),
      ),
    );

    if (!mounted) return;
    await _refreshLiveData();
  }

  String _labelFromType(String? raw) {
    final v = (raw ?? '').trim().toUpperCase();
    switch (v) {
      case 'USER':
        return 'Personnel';
      case 'VIP':
        return 'VIP';
      case 'PHARMACY':
        return 'Pharmacie';
      case 'SUPERMARKET':
        return 'Supermarché';
      case 'CLINIC':
        return 'Clinique';
      case 'HOTEL':
        return 'Hôtel';
      case 'STATION':
        return 'Station';
      case 'GOV':
        return 'Gouvernement';
      case 'SYSTEM':
        return 'Système';
      default:
        return (raw == null || raw.trim().isEmpty) ? 'Personnel' : raw.trim();
    }
  }

  Future<void> _loadMe({bool forceRefresh = false}) async {
    try {
      final data = await UserApiService.fetchMe(
        forceRefresh: forceRefresh,
      );

      final storedAvatarUrl = await AutoLoginService.getAvatarUrl();
      final deviceRecognized = await AutoLoginService.isDeviceRecognized();

      if (!mounted) return;

      final dpId = data["dp_id"]?.toString().trim();
      final displayId = data["display_id"]?.toString().trim();
      final publicId = data["public_id"]?.toString().trim();
      final mongoId = data["user_id"]?.toString().trim();

      final fullName = data["full_name"]?.toString().trim();
      final typeOrRole = data["badge_type"]?.toString() ??
          data["account_type"]?.toString() ??
          data["role"]?.toString();

      final avatarUrl = (data["avatar_url"] ??
              data["avatarUrl"] ??
              data["photo"] ??
              data["profile_image_url"])
          ?.toString()
          .trim();

      final contact = data["contact"]?.toString().trim() ?? '';

      setState(() {
        _userId = (dpId != null && dpId.isNotEmpty)
            ? dpId
            : ((displayId != null && displayId.isNotEmpty)
                ? displayId
                : ((publicId != null && publicId.isNotEmpty)
                    ? publicId
                    : ((mongoId != null && mongoId.isNotEmpty)
                        ? mongoId
                        : "DP-…")));

        _userName = (fullName != null && fullName.isNotEmpty)
            ? fullName
            : "Utilisateur";

        _accountTypeLabel = _labelFromType(typeOrRole);

        _profilePhotoUrl = (avatarUrl != null && avatarUrl.isNotEmpty)
            ? avatarUrl
            : storedAvatarUrl;

        _contact = contact;
        _deviceRecognized = deviceRecognized;
      });

      await _loadProfilePhoto();
    } catch (e) {
      debugPrint("[DASHBOARD][LOAD_ME][ERROR] $e");
    }
  }

  Future<void> _openScannerOverlay(BuildContext context) async {
    _closeMore();
    _closeProfile();

    _lastNonScannerTab = (_tabIndex == 2) ? _lastNonScannerTab : _tabIndex;

    if (mounted) {
      setState(() => _tabIndex = 2);
    }

    final refreshed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScanQrScreen(),
      ),
    );

    if (!mounted) return;

    setState(() => _tabIndex = _lastNonScannerTab);

    if (refreshed == true) {
      await _refreshAll(silent: true);
      return;
    }

    await _refreshLiveData();
  }

  Future<void> _openHomeTab() async {
    _closeMore();
    _closeProfile();

    if (mounted) {
      setState(() {
        _tabIndex = 0;
        _lastNonScannerTab = 0;
      });
    }

    await _refreshLiveData();
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Déconnexion',
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        const bg = Color(0xFF10141C);
        const cardTop = Color(0xFF162033);
        const cardBottom = Color(0xFF0D1118);
        const primary = Color(0xFF3B82F6);
        const secondary = Color(0xFF7C5CFF);
        const softText = Color(0xFFB8C2D1);

        return Material(
          type: MaterialType.transparency,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 370),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        cardTop,
                        bg,
                        cardBottom,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 32,
                        offset: const Offset(0, 18),
                        color: Colors.black.withValues(alpha: 0.42),
                      ),
                      BoxShadow(
                        blurRadius: 24,
                        offset: const Offset(0, 0),
                        color: primary.withValues(alpha: 0.10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 82,
                        width: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              primary.withValues(alpha: 0.95),
                              secondary.withValues(alpha: 0.95),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                          boxShadow: [
                            BoxShadow(
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                              color: primary.withValues(alpha: 0.25),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Quitter la session ?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Vous allez vous déconnecter de cet appareil. '
                        'Votre accès pourra être réactivé à tout moment en vous reconnectant.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: softText,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Color(0xFF2563EB),
                              Color(0xFF4F7DFF),
                              Color(0xFF7C5CFF),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                              color: primary.withValues(alpha: 0.24),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text(
                            'Se déconnecter',
                            style: TextStyle(
                              fontSize: 14.4,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            surfaceTintColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                Colors.white.withValues(alpha: 0.92),
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.02),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text(
                            'Annuler',
                            style: TextStyle(
                              fontSize: 13.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = Curves.easeOutCubic.transform(animation.value);
        return Opacity(
          opacity: curved,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - curved)),
            child: Transform.scale(
              scale: 0.96 + (0.04 * curved),
              child: child,
            ),
          ),
        );
      },
    );

    if (confirmed != true) return;

    UserApiService.clearCache();
    await AutoLoginService.logoutCurrentUser(keepPrefill: true);

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _bootstrapDashboard() async {
    if (_dashboardBooting) return;

    _dashboardBooting = true;

    try {
      await _loadMe(forceRefresh: true);
      await _loadKycStatus();
      await _loadBalanceVisibilityPreference();

      await Future.wait([
        _loadBalance(),
        _loadUnreadNotificationsCount(),
        _loadUnreadMessagesAndAlerts(),
        _loadRecentTransactions(),
        _loadDashboardAds(),
      ]);

      _dashboardBootCompleted = true;
    } catch (e) {
      debugPrint('[DASHBOARD][BOOT][ERROR] $e');
    } finally {
      _dashboardBooting = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _moreCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 170),
    );

    MessagesEntry.notifier.addListener(_handleMessagesEntryChanged);
    HistoryNavigationEntry.notifier.addListener(_handleHistoryEntryChanged);

    _loadAlertSeenState();
    _loadPendingUnlockFromPrefs().then((_) => _startPendingTicker());

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _bootstrapDashboard();
      if (mounted) {
        _startLiveRefreshTimer();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    MessagesEntry.notifier.removeListener(_handleMessagesEntryChanged);
    HistoryNavigationEntry.notifier.removeListener(_handleHistoryEntryChanged);
    _pendingTicker?.cancel();
    _liveRefreshTimer?.cancel();
    _moreCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    if (state == AppLifecycleState.resumed) {
      _restartLiveRefreshTimer();

      Future.microtask(() async {
        await _refreshLiveData();
      });

      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _liveRefreshTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    const bottomNavVisualHeight = 72.0;
    final endPadding = bottomSafe + bottomNavVisualHeight + 4;

    final initials = _initialsFromName(userName, fallback: "U");

    final Widget body;

    switch (_tabIndex) {
      case 1:
        body = MessagesScreen(
          key: ValueKey(
            'messages_${_messagesInitialFilter.name}_${_messagesAutoOpenThreadTitle ?? ''}_$_messagesOpenNonce',
          ),
          initialFilter: _messagesInitialFilter,
          autoOpenThreadTitle: _messagesAutoOpenThreadTitle,
        );
        break;

      case 3:
        body = HistoryScreen(
          key: ValueKey(
            'history_${_historyInitialFilter}_${_historyInitialReference ?? ''}_${_historyInitialTransactionId ?? ''}_$_historyOpenNonce',
          ),
          initialReference: _historyInitialReference,
          initialTransactionId: _historyInitialTransactionId,
          initialFilter: _historyInitialFilter,
        );
        break;

      default:
        body = _DashboardTab(
          endPadding: endPadding,
          moreOpen: _moreOpen,
          moreCtrl: _moreCtrl,
          onToggleMore: _toggleMore,
          onCloseMore: _closeMore,
          txLoading: _txLoading,
          txError: _txError,
          recentTx: _recentTx,
          onRefresh: () => _refreshFullDashboard(),
          onTapAvatar: _openHeaderOverlay,
          onTapNotif: _openNotificationsPreview,
          userName: userName,
          accountTypeLabel: accountTypeLabel,
          unreadCount: _unreadNotificationsCount + _unreadMessagesCount,
          pendingUnlock: _pendingUnlock,
          onTapPendingUnlock: _openPendingCancelSheet,
          photoPath: _profilePhotoPath,
          photoUrl: _profilePhotoUrl,
          ads: _ads,
          adsAutoPlayInterval: _adsAutoPlayInterval,
          mainBalance: mainBalance,
          lockedBalance: lockedBalance,
          balanceLoading: _balanceLoading,
          balanceError: _balanceError,
          onTapLocked: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const VaultScreen(),
              ),
            );

            if (!mounted) return;
            await _refreshAll(silent: true);
          },
          balanceHidden: _balanceHidden,
          onToggleVisibility: _toggleBalanceVisibility,
          onSend: () async {
            final sent = await DashboardActions.openSend(context);
            if (sent == true && mounted) {
              await _refreshAll(silent: true);
            } else if (mounted) {
              await _refreshLiveData();
            }
          },
          onReceive: () => DashboardActions.openReceive(context),
          onLock: () async {
            await DashboardActions.openLock(context);

            if (mounted) {
              await _refreshAll(silent: true);
            }
          },
          onSchedule: () => DashboardActions.openSchedule(context),
          onGroup: () => DashboardActions.openGroup(context),
          onOpenKyc: () async {
            await _markKycAlertSeen();

            _closeMore();
            _closeProfile();

            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const KycStartScreen(),
              ),
            );

            if (!mounted) return;
            await _refreshAll(silent: true);
          },
          onOpenSecurity: () async {
            await _markSecurityAlertSeen();
            await _openSecurityFlow();
          },
          onOpenSupport: _openSupportScreen,
          inboxAlerts: _dashboardMessageAlerts
              .map(
                (item) => AlertItem(
                  icon: _iconForThreadType(item.threadType),
                  title: item.title,
                  subtitle: item.subtitle,
                  isNew: item.isNew,
                  onTap: () => _openDashboardAlertThread(item),
                ),
              )
              .toList(),
          kycAlertSeen: _kycAlertSeen,
          securityAlertSeen: _securityAlertSeen,
          kycStatus: _kycStatus,
        );
        break;
    }

    return Scaffold(
      backgroundColor: _bgSolid,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _bgTop,
              _bgBottom,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              body,
              if (_profileOpen)
                Positioned.fill(
                  child: ProfileOverlayPanel(
                    userName: userName,
                    userId: userId,
                    accountTypeLabel: accountTypeLabel,
                    initials: initials,
                    kycStatus: _kycStatus,
                    loadingKyc: _loadingKyc,
                    photoPath: _profilePhotoPath,
                    photoUrl: _profilePhotoUrl,
                    contact: _contact,
                    deviceRecognized: _deviceRecognized,
                    notificationsEnabled: _notificationsEnabled,
                    onPickPhoto: _pickProfilePhoto,
                    onClose: _closeProfile,
                    onLogout: () => _logout(context),
                    onChangePin: () {
                      _closeProfile();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => OtpVerificationScreen(
                            nextRoute: const ChangePinScreen(),
                          ),
                        ),
                      );
                    },
                    onReplaceCard: () {
                      _closeProfile();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => OtpVerificationScreen(
                            nextRoute: const ReplaceCardScreen(),
                          ),
                        ),
                      );
                    },
                    onOpenKyc: () async {
                      _closeProfile();

                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const KycStartScreen(),
                        ),
                      );

                      if (!mounted) return;
                      await _refreshAll(silent: true);
                    },
                    onOpenReferral: () async {
                      final nav = Navigator.of(context);

                      await nav.push(
                        MaterialPageRoute(
                          builder: (_) => ReferralScreen(
                            userName: userName,
                            userId: userId,
                          ),
                        ),
                      );

                      if (!mounted) return;

                      _closeProfile();
                      await _refreshAll(silent: true);
                    },
                    onOpenSupport: _openSupportScreen,
                    onOpenAbout: () {
                      _closeProfile();
                      _openPushTestsSheet();
                    },
                    onOpenLanguage: () {
                      _closeProfile();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Sélecteur de langue à brancher ensuite'),
                        ),
                      );
                    },
                    onOpenTheme: () {
                      _closeProfile();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Sélecteur de thème à brancher ensuite'),
                        ),
                      );
                    },
                    onEditProfile: () {
                      _closeProfile();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Écran profil / édition à brancher ensuite'),
                        ),
                      );
                    },
                    onNotificationsChanged: (value) {
                      setState(() {
                        _notificationsEnabled = value;
                      });
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DashboardBottomNav(
        index: _tabIndex,
        onChanged: (i) async {
          _closeMore();

          if (i == 2) {
            await _openScannerOverlay(context);
            return;
          }

          if (i == 3) {
            await _openHistoryInbox();
            return;
          }

          if (i == 4) {
            setState(() => _tabIndex = 4);
            _lastNonScannerTab = 4;
            await _openProfile();
            return;
          }

          if (i == 0) {
            await _openHomeTab();
            return;
          }

          if (i == 1) {
            _closeProfile();
            setState(() {
              _tabIndex = 1;
              _lastNonScannerTab = 1;
              _messagesInitialFilter = MessageFilter.all;
              _messagesAutoOpenThreadTitle = null;
              _messagesOpenNonce++;
            });
            return;
          }

          final wasOnMessagesTab = _tabIndex == 1;

          _closeProfile();
          setState(() => _tabIndex = i);
          _lastNonScannerTab = i;

          if (wasOnMessagesTab && i != 1) {
            await _refreshLiveData();
          }
        },
        onTapScanner: () async {
          _closeMore();
          await _openScannerOverlay(context);
        },
      ),
    );
  }

  static String _initialsFromName(String name, {String fallback = "U"}) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return fallback;

    String firstRune(String s) {
      final t = s.trim();
      if (t.isEmpty) return "";
      return String.fromCharCode(t.runes.first);
    }

    final a = firstRune(parts.first).toUpperCase();
    final b = parts.length > 1 ? firstRune(parts.last).toUpperCase() : "";
    final res = (a + b).trim();
    return res.isEmpty ? fallback : res;
  }
}

class _DashboardMessageAlert {
  final String title;
  final String subtitle;
  final String threadTitle;
  final MessageFilter filter;
  final ChatThreadType threadType;
  final bool isNew;

  const _DashboardMessageAlert({
    required this.title,
    required this.subtitle,
    required this.threadTitle,
    required this.filter,
    required this.threadType,
    required this.isNew,
  });
}

class PendingUnlockUi {
  final int amount;
  final int penaltyAmount;
  final int netAmount;
  final DateTime endsAt;

  const PendingUnlockUi({
    required this.amount,
    required this.penaltyAmount,
    required this.netAmount,
    required this.endsAt,
  });

  Duration remaining() => endsAt.difference(DateTime.now());
}

class _MiniLine extends StatelessWidget {
  final String label;
  final String value;

  const _MiniLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.8,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

// ===============================
// TAB 0 : Dashboard
// ===============================
class _DashboardTab extends StatelessWidget {
  final double endPadding;

  final bool moreOpen;
  final AnimationController moreCtrl;
  final VoidCallback onToggleMore;
  final VoidCallback onCloseMore;

  final bool txLoading;
  final String? txError;
  final List<Map<String, dynamic>> recentTx;
  final Future<void> Function() onRefresh;
  final List<AlertItem> inboxAlerts;

  final VoidCallback onTapAvatar;
  final VoidCallback onTapNotif;

  final String userName;
  final String? accountTypeLabel;
  final int unreadCount;

  final PendingUnlockUi? pendingUnlock;
  final VoidCallback onTapPendingUnlock;

  final String? photoPath;
  final String? photoUrl;
  final List<String> ads;

  final int mainBalance;
  final int lockedBalance;

  final bool balanceLoading;
  final String? balanceError;

  final VoidCallback onTapLocked;
  final bool balanceHidden;
  final VoidCallback onToggleVisibility;

  final VoidCallback onSend;
  final VoidCallback onReceive;
  final VoidCallback onLock;
  final VoidCallback onSchedule;
  final VoidCallback onGroup;

  final VoidCallback onOpenKyc;
  final VoidCallback onOpenSecurity;
  final VoidCallback onOpenSupport;
  final bool kycAlertSeen;
  final bool securityAlertSeen;
  final Duration adsAutoPlayInterval;
  final KycStatus kycStatus;

  const _DashboardTab({
    required this.endPadding,
    required this.moreOpen,
    required this.moreCtrl,
    required this.onToggleMore,
    required this.onCloseMore,
    required this.txLoading,
    required this.txError,
    required this.recentTx,
    required this.onRefresh,
    required this.onTapAvatar,
    required this.onTapNotif,
    required this.userName,
    required this.accountTypeLabel,
    required this.unreadCount,
    required this.pendingUnlock,
    required this.onTapPendingUnlock,
    required this.photoPath,
    this.photoUrl,
    required this.ads,
    required this.adsAutoPlayInterval,
    required this.mainBalance,
    required this.lockedBalance,
    required this.balanceLoading,
    required this.balanceError,
    required this.onTapLocked,
    required this.balanceHidden,
    required this.onToggleVisibility,
    required this.onSend,
    required this.onReceive,
    required this.onLock,
    required this.onSchedule,
    required this.onGroup,
    required this.onOpenKyc,
    required this.kycStatus,
    required this.onOpenSecurity,
    required this.onOpenSupport,
    required this.kycAlertSeen,
    required this.securityAlertSeen,
    required this.inboxAlerts,
  });

  @override
  Widget build(BuildContext context) {
    final fallbackAlerts = <AlertItem>[
      if (kycStatus != KycStatus.approved)
        AlertItem(
          icon: Icons.verified_user_outlined,
          title: "Vérification KYC",
          subtitle: "Complète ton KYC pour augmenter tes limites",
          isNew: !kycAlertSeen,
          onTap: onOpenKyc,
        ),
      AlertItem(
        icon: Icons.security_outlined,
        title: "Sécurité",
        subtitle: "Active un PIN fort pour protéger ton compte",
        isNew: !securityAlertSeen,
        onTap: onOpenSecurity,
      ),
      AlertItem(
        icon: Icons.support_agent_rounded,
        title: "Support client",
        subtitle: "Besoin d’aide ? Contacte l’assistance DistribPay",
        onTap: onOpenSupport,
      ),
    ];

    final alerts = inboxAlerts.isNotEmpty ? inboxAlerts : fallbackAlerts;

    final double safeEndPadding =
        (endPadding - 42.0).clamp(18.0, 48.0).toDouble();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyHeaderDelegate(
              height: 74,
              child: DashboardHeader(
                userName: userName,
                accountTypeLabel: accountTypeLabel,
                photoPath: photoPath,
                photoUrl: photoUrl,
                unreadCount: unreadCount,
                onTapNotif: onTapNotif,
                onTapAvatar: onTapAvatar,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AdsSlider(
                imagePaths: ads,
                height: 96,
                autoPlayInterval: adsAutoPlayInterval,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 10)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  BalanceCard(
                    balanceFcfa: mainBalance,
                    lockedFcfa: lockedBalance,
                    onTapLocked: onTapLocked,
                    isLoading: balanceLoading,
                    isHidden: balanceHidden,
                    onToggleVisibility: onToggleVisibility,
                  ),
                  if (balanceLoading ||
                      (balanceError != null && balanceError!.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        balanceLoading
                            ? "Mise à jour du solde…"
                            : (balanceError ?? ""),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _ActionsDockRow(
                controller: moreCtrl,
                moreOpen: moreOpen,
                onSend: onSend,
                onReceive: onReceive,
                onLock: onLock,
                onMore: onToggleMore,
                onSchedule: onSchedule,
                onGroup: onGroup,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 10)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _PendingUnlockBanner(
                pending: pendingUnlock,
                onTap: onTapPendingUnlock,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SectionSurface(
                child: _RecentTransactions(
                  loading: txLoading,
                  error: txError,
                  items: recentTx,
                  onRetry: () => onRefresh(),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SectionSurface(
                child: _AlertsCenter(items: alerts),
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: safeEndPadding)),
        ],
      ),
    );
  }
}

class _SectionSurface extends StatelessWidget {
  final Widget child;

  const _SectionSurface({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF16212C).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.09),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 10),
            color: Colors.black.withValues(alpha: 0.28),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  const _StickyHeaderDelegate({
    required this.height,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF13202B),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.05),
          ),
        ),
        boxShadow: overlapsContent
            ? [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                  color: Colors.black.withValues(alpha: 0.20),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}

class _PendingUnlockBanner extends StatelessWidget {
  final PendingUnlockUi? pending;
  final VoidCallback onTap;

  const _PendingUnlockBanner({
    required this.pending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = pending;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: (p == null)
          ? const SizedBox.shrink()
          : InkWell(
              key: const ValueKey("pending_unlock_banner"),
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF20242B),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                      color: Colors.black.withValues(alpha: 0.34),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 34,
                      width: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Icon(
                        Icons.timelapse_rounded,
                        color: Colors.white.withValues(alpha: 0.94),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Déblocage en cours",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _fmtRemaining(p.remaining()),
                      style: const TextStyle(
                        color: Color(0xFF46D37A),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  static String _fmtRemaining(Duration d) {
    final s = d.inSeconds.clamp(0, 24 * 3600);
    final mm = (s ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    return "$mm:$ss";
  }
}

/// ======================================================
/// ✅ Bouton de test push / messagerie
/// ======================================================
class _PushTestButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _PushTestButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.2,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF223240),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _PushSectionTitle extends StatelessWidget {
  final String text;

  const _PushSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.84),
        fontSize: 12.6,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

/// ======================================================
/// ✅ Actions row (dock expandable) — premium render
/// ======================================================
class _ActionsDockRow extends StatelessWidget {
  final AnimationController controller;
  final bool moreOpen;

  final VoidCallback onSend;
  final VoidCallback onReceive;
  final VoidCallback onLock;
  final VoidCallback onMore;

  final VoidCallback onSchedule;
  final VoidCallback onGroup;

  const _ActionsDockRow({
    required this.controller,
    required this.moreOpen,
    required this.onSend,
    required this.onReceive,
    required this.onLock,
    required this.onMore,
    required this.onSchedule,
    required this.onGroup,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
        child: moreOpen
            ? _ActionsRowLayout(
                key: const ValueKey('more_actions_row'),
                children: [
                  _RoundActionButton(
                    icon: Icons.schedule_rounded,
                    label: "Programmer",
                    onTap: onSchedule,
                    labelFontSize: 11.0,
                  ),
                  _RoundActionButton(
                    icon: Icons.groups_rounded,
                    label: "Groupe",
                    onTap: onGroup,
                    labelFontSize: 11.0,
                  ),
                ],
              )
            : _ActionsRowLayout(
                key: const ValueKey('main_actions_row'),
                children: [
                  _RoundActionButton(
                    icon: Icons.north_east_rounded,
                    label: "Envoyer",
                    onTap: onSend,
                  ),
                  _RoundActionButton(
                    icon: Icons.south_west_rounded,
                    label: "Recevoir",
                    onTap: onReceive,
                  ),
                  _RoundActionButton(
                    icon: Icons.lock_rounded,
                    label: "Bloquer",
                    onTap: onLock,
                  ),
                  _RoundActionButton(
                    label: "Plus",
                    onTap: onMore,
                    customIcon: const _MoreGridLogo(size: 22),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ActionsRowLayout extends StatelessWidget {
  final List<Widget> children;

  const _ActionsRowLayout({
    super.key,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    if (children.length == 2) {
      return Row(
        children: [
          const Spacer(),
          Expanded(child: Center(child: children[0])),
          Expanded(child: Center(child: children[1])),
          const Spacer(),
        ],
      );
    }

    return Row(
      children: children
          .map(
            (child) => Expanded(
              child: Center(child: child),
            ),
          )
          .toList(),
    );
  }
}

class _RoundActionButton extends StatefulWidget {
  final IconData? icon;
  final Widget? customIcon;
  final String label;
  final VoidCallback onTap;
  final double labelFontSize;

  const _RoundActionButton({
    this.icon,
    this.customIcon,
    required this.label,
    required this.onTap,
    this.labelFontSize = 11.5,
  });

  @override
  State<_RoundActionButton> createState() => _RoundActionButtonState();
}

class _RoundActionButtonState extends State<_RoundActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const dark = Color(0xFF1A232D);
    const light = Color(0xFF243240);

    final scale = _pressed ? 0.94 : 1.0;
    final glow = _pressed ? 0.20 : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          Feedback.forTap(context);
          widget.onTap();
        },
        child: SizedBox(
          width: 74,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: scale,
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        light,
                        dark,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                        color: Colors.black.withValues(alpha: 0.30),
                      ),
                      if (glow > 0)
                        BoxShadow(
                          blurRadius: 18,
                          offset: const Offset(0, 0),
                          color: const Color(0xFF7A4DFF).withValues(
                            alpha: glow,
                          ),
                        ),
                    ],
                  ),
                  child: Center(
                    child: widget.customIcon ??
                        Icon(
                          widget.icon,
                          size: 23,
                          color: Colors.white.withValues(alpha: 0.98),
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.96),
                  fontSize: widget.labelFontSize,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreGridLogo extends StatelessWidget {
  final double size;

  const _MoreGridLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    final cell = (size - 4) / 2;
    const green = Color(0xFF20E3B2);

    Widget box(Color c) => Container(
          width: cell,
          height: cell,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: c, width: 2),
          ),
        );

    return SizedBox(
      width: size,
      height: size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              box(green),
              const SizedBox(width: 4),
              box(Colors.white),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              box(Colors.white),
              const SizedBox(width: 4),
              box(green),
            ],
          ),
        ],
      ),
    );
  }
}

/// ======================================================
/// ✅ Transactions (API) — compact premium mobile
/// ======================================================
class _RecentTransactions extends StatefulWidget {
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> items;
  final VoidCallback onRetry;

  const _RecentTransactions({
    required this.loading,
    required this.error,
    required this.items,
    required this.onRetry,
  });

  @override
  State<_RecentTransactions> createState() => _RecentTransactionsState();
}

class _RecentTransactionsState extends State<_RecentTransactions> {
  String? _expandedReference;

  void _toggleExpanded(_TxUi tx) {
    if (tx.reference.isEmpty) return;

    setState(() {
      _expandedReference =
          _expandedReference == tx.reference ? null : tx.reference;
    });
  }

  Future<void> _copyDetails(BuildContext context, _TxUi tx) async {
    final details = [
      'Résumé: ${tx.narrative}',
      'Libellé: ${tx.title}',
      if (tx.counterparty.isNotEmpty) 'Contact: ${tx.counterparty}',
      if (tx.subtitle.isNotEmpty) 'Description: ${tx.subtitle}',
      'Sens: ${tx.isIncoming ? 'Entrée' : 'Sortie'}',
      'Montant: ${tx.amountSigned >= 0 ? '+' : '-'}${_TxItemPremium.fmtAmount(tx.amountSigned.abs())} FCFA',
      'Statut: ${tx.metaLeft}',
      if (tx.metaRight.isNotEmpty && tx.metaRight != '—')
        'Date: ${tx.metaRight}',
      if (tx.reference.isNotEmpty) 'Référence: ${tx.reference}',
      if (tx.type.isNotEmpty) 'Type: ${tx.type}',
      if (tx.channel.isNotEmpty) 'Canal: ${tx.channel}',
      if (tx.fee > 0) 'Frais: ${_TxItemPremium.fmtAmount(tx.fee)} FCFA',
      if (tx.netAmount > 0)
        'Net: ${_TxItemPremium.fmtAmount(tx.netAmount)} FCFA',
      if (tx.balanceAfter > 0)
        'Solde après: ${_TxItemPremium.fmtAmount(tx.balanceAfter)} FCFA',
    ].join('\n');

    await Clipboard.setData(ClipboardData(text: details));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Détails copiés')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          _SectionHeader(
            title: "Récentes Transactions",
          ),
          SizedBox(height: 10),
          _TxSkeletonPremium(),
          SizedBox(height: 8),
          _TxSkeletonPremium(),
        ],
      );
    }

    if (widget.error != null && widget.error!.trim().isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: "Récentes Transactions",
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B2631),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.09),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                  color: Colors.black.withValues(alpha: 0.22),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Impossible de charger les transactions",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onRetry,
                  child: const Text("Réessayer"),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final mapped = widget.items
        .take(3)
        .map((item) => _TxUi.fromHistoryItem(item))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          title: "Récentes Transactions",
        ),
        const SizedBox(height: 10),
        if (mapped.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFF1B2631),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.09),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                  color: Colors.black.withValues(alpha: 0.22),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 34,
                  width: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 17,
                    color: Colors.white.withValues(alpha: 0.80),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    "Aucune transaction récente",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(mapped.length, (index) {
            final tx = mapped[index];
            final isExpanded =
                tx.reference.isNotEmpty && _expandedReference == tx.reference;

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == mapped.length - 1 ? 0 : 10,
              ),
              child: _TxItemPremium(
                title: tx.title,
                subtitle: tx.subtitle,
                narrative: tx.narrative,
                counterparty: tx.counterparty,
                amount: tx.amountSigned,
                metaLeft: tx.metaLeft,
                metaRight: tx.metaRight,
                badge: tx.badge,
                isIncoming: tx.isIncoming,
                isExpanded: isExpanded,
                reference: tx.reference,
                type: tx.type,
                channel: tx.channel,
                fee: tx.fee,
                netAmount: tx.netAmount,
                balanceAfter: tx.balanceAfter,
                onTap: () => _toggleExpanded(tx),
                onCopy: () => _copyDetails(context, tx),
                onClose: () {
                  setState(() {
                    _expandedReference = null;
                  });
                },
              ),
            );
          }),
      ],
    );
  }
}

class _TxUi {
  final String title;
  final String subtitle;
  final String narrative;
  final String counterparty;
  final int amountSigned;
  final String metaLeft;
  final String metaRight;
  final String badge;
  final String reference;
  final bool isIncoming;
  final String type;
  final String channel;
  final int fee;
  final int netAmount;
  final int balanceAfter;

  const _TxUi({
    required this.title,
    required this.subtitle,
    required this.narrative,
    required this.counterparty,
    required this.amountSigned,
    required this.metaLeft,
    required this.metaRight,
    required this.badge,
    required this.reference,
    required this.isIncoming,
    required this.type,
    required this.channel,
    required this.fee,
    required this.netAmount,
    required this.balanceAfter,
  });

  static _TxUi fromHistoryItem(Map<String, dynamic> item) {
    final direction = (item['direction'] ?? '').toString().toUpperCase();
    final isIncoming = direction == 'IN';

    final amountRaw = item['amount'];
    final amount = amountRaw is num ? amountRaw.toInt() : 0;
    final signed = isIncoming ? amount : -amount;

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final uiRaw = item['ui'];
    final ui =
        uiRaw is Map ? Map<String, dynamic>.from(uiRaw) : <String, dynamic>{};

    final fallbackType = (item['type'] ?? '').toString().trim();

    final displayTitle = (display['title'] ?? '').toString().trim();
    final displaySubtitle = (display['subtitle'] ?? '').toString().trim();
    final displayPrimaryParty =
        (display['primaryParty'] ?? '').toString().trim();
    final displaySecondaryLine =
        (display['secondaryLine'] ?? '').toString().trim();
    final displayCounterpartyName =
        (display['counterpartyName'] ?? '').toString().trim();
    final displayCounterpartyDpId =
        (display['counterpartyDpId'] ?? '').toString().trim();

    final itemPrimaryParty = (item['primaryParty'] ?? '').toString().trim();
    final itemSecondaryLine = (item['secondaryLine'] ?? '').toString().trim();
    final itemDescription = (item['description'] ?? '').toString().trim();
    final itemCounterpartyName =
        (item['counterpartyName'] ?? '').toString().trim();
    final itemCounterpartyDpId =
        (item['counterpartyDpId'] ?? '').toString().trim();

    final counterpartyCandidates = [
      displayCounterpartyName,
      itemCounterpartyName,
      displayPrimaryParty,
      itemPrimaryParty,
      displayCounterpartyDpId,
      itemCounterpartyDpId,
    ];

    final counterparty = counterpartyCandidates.firstWhere(
      (e) => e.trim().isNotEmpty,
      orElse: () => 'DistribPay',
    );

    final defaultTitle =
        isIncoming ? 'Reçu de $counterparty' : 'Envoyé à $counterparty';

    final title = displayTitle.isNotEmpty ? displayTitle : defaultTitle;

    final subtitleCandidates = [
      displaySecondaryLine,
      itemSecondaryLine,
      displaySubtitle,
      itemDescription,
      if (counterparty != 'DistribPay') counterparty,
      'DistribPay',
    ];

    final subtitle = subtitleCandidates.firstWhere(
      (e) => e.trim().isNotEmpty,
      orElse: () => 'DistribPay',
    );

    final reference = (item['reference'] ?? '').toString().trim();
    final createdAt = (item['createdAt'] ?? '').toString().trim();

    final badge =
        (ui['badge'] ?? ui['label'] ?? '').toString().trim().isNotEmpty
            ? (ui['badge'] ?? ui['label']).toString().trim()
            : (isIncoming ? 'REÇU' : 'ENVOYÉ');

    final feeRaw = item['fee'];
    final fee = feeRaw is num ? feeRaw.toInt() : 0;

    final netAmountRaw = item['netAmount'];
    final netAmount = netAmountRaw is num ? netAmountRaw.toInt() : 0;

    final balanceAfterRaw = item['balanceAfter'];
    final balanceAfter = balanceAfterRaw is num ? balanceAfterRaw.toInt() : 0;

    final narrative = _buildNarrative(
      isIncoming: isIncoming,
      amount: amount,
      counterparty: counterparty,
      createdAtIso: createdAt,
    );

    return _TxUi(
      title: title,
      subtitle: subtitle,
      narrative: narrative,
      counterparty: counterparty,
      amountSigned: signed,
      metaLeft: badge,
      metaRight: _relativeWhen(createdAt),
      badge: reference.isEmpty ? '' : _shortRef(reference),
      reference: reference,
      isIncoming: isIncoming,
      type: fallbackType,
      channel: (item['channel'] ?? '').toString().trim(),
      fee: fee,
      netAmount: netAmount,
      balanceAfter: balanceAfter,
    );
  }

  static String _buildNarrative({
    required bool isIncoming,
    required int amount,
    required String counterparty,
    required String createdAtIso,
  }) {
    final amountStr = '${_TxItemPremium.fmtAmount(amount.abs())} FCFA';
    final dateStr = _fullDateTime(createdAtIso);

    if (counterparty.trim().isEmpty || counterparty == 'DistribPay') {
      return isIncoming
          ? 'Vous avez reçu $amountStr le $dateStr'
          : 'Vous avez envoyé $amountStr le $dateStr';
    }

    return isIncoming
        ? 'Vous avez reçu $amountStr de $counterparty le $dateStr'
        : 'Vous avez envoyé $amountStr à $counterparty le $dateStr';
  }

  static String _shortRef(String ref) {
    if (ref.length <= 18) return ref;
    return '${ref.substring(0, 10)}…${ref.substring(ref.length - 6)}';
  }

  static String _relativeWhen(String iso) {
    if (iso.isEmpty) return '—';

    try {
      final dt = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inMinutes < 1) return "À l’instant";
      if (diff.inMinutes < 60) return "Il y a ${diff.inMinutes} min";
      if (diff.inHours < 24) return "Il y a ${diff.inHours} h";
      if (diff.inDays == 1) return "Hier";
      if (diff.inDays < 7) return "Il y a ${diff.inDays} j";

      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      return '$dd/$mm';
    } catch (_) {
      return '—';
    }
  }

  static String _fullDateTime(String iso) {
    if (iso.isEmpty) return '—';

    try {
      final dt = DateTime.parse(iso).toLocal();
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final yyyy = dt.year.toString();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mn = dt.minute.toString().padLeft(2, '0');
      final ss = dt.second.toString().padLeft(2, '0');
      return '$dd/$mm/$yyyy à $hh:$mn:$ss';
    } catch (_) {
      return '—';
    }
  }
}

class _TxSkeletonPremium extends StatelessWidget {
  const _TxSkeletonPremium();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: const Color(0xFF1B2631),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.09),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.20),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 9,
                    width: 110,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    height: 7,
                    width: 138,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 9,
              width: 74,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TxItemPremium extends StatefulWidget {
  final String title;
  final String subtitle;
  final String narrative;
  final String counterparty;
  final int amount;
  final String metaLeft;
  final String metaRight;
  final String badge;
  final bool isIncoming;
  final bool isExpanded;
  final String reference;
  final String type;
  final String channel;
  final int fee;
  final int netAmount;
  final int balanceAfter;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onClose;

  const _TxItemPremium({
    required this.title,
    required this.subtitle,
    required this.narrative,
    required this.counterparty,
    required this.amount,
    required this.metaLeft,
    required this.metaRight,
    required this.badge,
    required this.isIncoming,
    required this.isExpanded,
    required this.reference,
    required this.type,
    required this.channel,
    required this.fee,
    required this.netAmount,
    required this.balanceAfter,
    required this.onTap,
    required this.onCopy,
    required this.onClose,
  });

  static String fmtAmount(int v) {
    return v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  @override
  State<_TxItemPremium> createState() => _TxItemPremiumState();
}

class _TxItemPremiumState extends State<_TxItemPremium> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const card = Color(0xFF1B2631);

    final amountColor =
        widget.isIncoming ? const Color(0xFF59EA87) : const Color(0xFFFF7D7D);

    final iconBg =
        widget.isIncoming ? const Color(0xFF153522) : const Color(0xFF3B1D22);

    final iconColor =
        widget.isIncoming ? const Color(0xFF83F5A6) : const Color(0xFFFF9898);

    final sign = widget.amount >= 0 ? '+' : '-';

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        scale: _pressed ? 0.99 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _pressed
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.09),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: _pressed ? 14 : 10,
                offset: Offset(0, _pressed ? 7 : 5),
                color: Colors.black.withValues(alpha: _pressed ? 0.26 : 0.20),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: widget.onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 38,
                          width: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: iconBg,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: Icon(
                            widget.isIncoming
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            color: iconColor,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.9,
                                        fontWeight: FontWeight.w700,
                                        height: 1.12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 128),
                                    child: Text(
                                      '$sign${_TxItemPremium.fmtAmount(widget.amount.abs())} FCFA',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        color: amountColor,
                                        fontSize: 12.8,
                                        fontWeight: FontWeight.w800,
                                        height: 1.08,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.narrative,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.80),
                                  fontSize: 11.3,
                                  fontWeight: FontWeight.w500,
                                  height: 1.22,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _TxMetaPill(
                                    text: widget.metaLeft,
                                    accent: widget.isIncoming
                                        ? const Color(0xFF4BE37C)
                                        : const Color(0xFFFF7D7D),
                                  ),
                                  if (widget.badge.isNotEmpty)
                                    _TxMetaPill(
                                      text: widget.badge,
                                      icon: Icons.tag_rounded,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFF243240),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.09),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Détails',
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.94),
                                        fontSize: 11.6,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: widget.onClose,
                                    child: Container(
                                      height: 28,
                                      width: 28,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white
                                            .withValues(alpha: 0.08),
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _TxInlineDetailLine(
                                label: 'Résumé',
                                value: widget.narrative,
                              ),
                              if (widget.counterparty.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Contact',
                                  value: widget.counterparty,
                                ),
                              ],
                              const SizedBox(height: 6),
                              _TxInlineDetailLine(
                                label: 'Référence',
                                value: widget.reference.isEmpty
                                    ? '—'
                                    : widget.reference,
                              ),
                              if (widget.type.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Type',
                                  value: widget.type,
                                ),
                              ],
                              if (widget.metaRight.isNotEmpty &&
                                  widget.metaRight != '—') ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Date',
                                  value: widget.metaRight,
                                ),
                              ],
                              if (widget.channel.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Canal',
                                  value: widget.channel,
                                ),
                              ],
                              if (widget.fee > 0) ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Frais',
                                  value:
                                      '${_TxItemPremium.fmtAmount(widget.fee)} FCFA',
                                ),
                              ],
                              if (widget.netAmount > 0) ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Net',
                                  value:
                                      '${_TxItemPremium.fmtAmount(widget.netAmount)} FCFA',
                                ),
                              ],
                              if (widget.balanceAfter > 0) ...[
                                const SizedBox(height: 6),
                                _TxInlineDetailLine(
                                  label: 'Solde après',
                                  value:
                                      '${_TxItemPremium.fmtAmount(widget.balanceAfter)} FCFA',
                                ),
                              ],
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton.icon(
                                  onPressed: widget.onCopy,
                                  icon:
                                      const Icon(Icons.copy_rounded, size: 16),
                                  label: const Text('Copier'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      crossFadeState: widget.isExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 180),
                      sizeCurve: Curves.easeOut,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TxInlineDetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _TxInlineDetailLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 10.8,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _TxMetaPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? accent;

  const _TxMetaPill({
    required this.text,
    this.icon,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAccent = accent ?? Colors.white.withValues(alpha: 0.82);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent != null
            ? resolvedAccent.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent != null
              ? resolvedAccent.withValues(alpha: 0.28)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 11,
              color: Colors.white.withValues(alpha: 0.68),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: accent != null
                  ? resolvedAccent
                  : Colors.white.withValues(alpha: 0.82),
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// ======================================================
/// ✅ Centre d’alertes — compact premium mobile
/// ======================================================
class AlertItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isNew;
  final VoidCallback onTap;

  const AlertItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isNew = false,
  });
}

class _AlertsCenter extends StatelessWidget {
  final List<AlertItem> items;

  const _AlertsCenter({
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final unreadCount = items.where((e) => e.isNew).length;
    final visible = items.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                "Centre d’alertes",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (unreadCount > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF4DA3FF).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF4DA3FF).withValues(alpha: 0.30),
                  ),
                ),
                child: Text(
                  "$unreadCount nouveau${unreadCount > 1 ? "x" : ""}",
                  style: const TextStyle(
                    color: Color(0xFF9ACAFF),
                    fontWeight: FontWeight.w700,
                    fontSize: 10.8,
                    height: 1.0,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ...List.generate(visible.length, (index) {
          final item = visible[index];
          return Padding(
            padding:
                EdgeInsets.only(bottom: index == visible.length - 1 ? 0 : 10),
            child: _AlertCardPremium(
              item: item,
            ),
          );
        }),
      ],
    );
  }
}

class _AlertCardPremium extends StatelessWidget {
  final AlertItem item;

  const _AlertCardPremium({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    const card = Color(0xFF1B2631);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.10),
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 6),
              color: Colors.black.withValues(alpha: 0.22),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.11),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              child: Icon(
                item.icon,
                color: Colors.white.withValues(alpha: 0.95),
                size: 18,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.1,
                            height: 1.0,
                          ),
                        ),
                      ),
                      if (item.isNew) ...[
                        const SizedBox(width: 8),
                        Container(
                          height: 8,
                          width: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF4DA3FF),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w500,
                      fontSize: 11.4,
                      height: 1.18,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.52),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
