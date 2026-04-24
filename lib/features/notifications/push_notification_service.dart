import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:distribpay/features/messages/messages_entry.dart';

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String _channelId = 'distribpay_general';
  static const String _channelName = 'DistribPay Notifications';
  static const String _channelDescription =
      'Notifications liées aux activités du compte';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    await _initializeLocalNotifications();
    _initialized = true;

    if (kDebugMode) {
      debugPrint('[PUSH] Local notifications initialisées');
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const darwinSettings = DarwinInitializationSettings();

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(channel);
  }

  Future<void> _onNotificationTapped(NotificationResponse response) async {
    final payload = response.payload?.trim() ?? '';

    if (kDebugMode) {
      debugPrint('[PUSH][PAYLOAD] $payload');
    }

    await _openFromPayload(payload);
  }

  String _normalizePayload(String payload) {
    return payload.trim().toLowerCase();
  }

  Future<void> _openFromPayload(String payload) async {
    final raw = payload.trim();
    final normalized = _normalizePayload(raw);

    if (raw.isEmpty || normalized == 'inbox' || normalized == 'messages') {
      await MessagesEntry.openInbox();
      return;
    }

    if (normalized == 'alerts' ||
        normalized == 'alertes' ||
        normalized == 'announcements' ||
        normalized == 'annonces' ||
        normalized == 'alerts_announcements') {
      await MessagesEntry.openAlerts();
      return;
    }

    if (normalized == 'support') {
      await MessagesEntry.openSupport();
      return;
    }

    if (normalized == 'security' || normalized == 'securite') {
      await MessagesEntry.openThread(
        threadTitle: 'Sécurité',
        initialFilter: MessageFilter.alerts,
      );
      return;
    }

    if (normalized == 'alerts_thread' ||
        normalized == 'alerts_announcements_thread' ||
        normalized == 'annonces_alertes_thread') {
      await MessagesEntry.openThread(
        threadTitle: 'Alertes & annonces',
        initialFilter: MessageFilter.alerts,
      );
      return;
    }

    if (normalized == 'support_thread') {
      await MessagesEntry.openThread(
        threadTitle: 'Support DistribPay',
        initialFilter: MessageFilter.support,
      );
      return;
    }

    if (normalized.startsWith('thread:')) {
      final threadTitle = raw.substring('thread:'.length).trim();

      if (threadTitle.isEmpty) {
        await MessagesEntry.openInbox();
        return;
      }

      MessageFilter filter = MessageFilter.all;
      final title = threadTitle.toLowerCase();

      if (title.contains('alerte') ||
          title.contains('annonce') ||
          title.contains('sécurité') ||
          title.contains('security') ||
          title.contains('kyc')) {
        filter = MessageFilter.alerts;
      } else if (title.contains('support')) {
        filter = MessageFilter.support;
      }

      await MessagesEntry.openThread(
        threadTitle: threadTitle,
        initialFilter: filter,
      );
      return;
    }

    await MessagesEntry.openInbox();
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    final safePayload = payload?.trim() ?? '';

    if (!_initialized) {
      await initialize();
    }

    if (kDebugMode) {
      debugPrint(
        '[PUSH][SHOW] title=$title body=$body payload=$safePayload',
      );
    }

    if (!kIsWeb && Platform.isWindows) {
      if (kDebugMode) {
        debugPrint('[PUSH][WINDOWS_FALLBACK] ouverture directe');
      }

      await _openFromPayload(safePayload);
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: safePayload,
    );

    if (kDebugMode) {
      debugPrint('[PUSH][SHOW][DONE]');
    }
  }
}
