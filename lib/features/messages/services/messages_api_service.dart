import 'package:distribpay/core/api/api_client.dart';

import '../models/chat_message.dart';
import '../models/chat_thread.dart';

class MessagesApiService {
  MessagesApiService._();

  static Future<List<ChatThread>> fetchThreads() async {
    final dynamic response = await ApiClient.get('/messages/threads');

    final Map<String, dynamic> root = _asMap(response);
    final Map<String, dynamic> data = _extractData(root);

    final List<dynamic> rawItems = _asList(
      data['items'] ?? data['threads'],
    );

    final threads = rawItems
        .whereType<Map>()
        .map((item) => _mapThread(Map<String, dynamic>.from(item)))
        .toList();

    threads.sort((a, b) => b.lastAt.compareTo(a.lastAt));
    return threads;
  }

  static Future<List<ChatMessage>> fetchMessages(String threadId) async {
    final dynamic response =
        await ApiClient.get('/messages/threads/$threadId/messages');

    final Map<String, dynamic> root = _asMap(response);
    final Map<String, dynamic> data = _extractData(root);

    final List<dynamic> rawMessages = _asList(
      data['messages'] ?? data['items'],
    );

    final messages = rawMessages
        .whereType<Map>()
        .map((item) => _mapMessage(Map<String, dynamic>.from(item)))
        .where((m) => !m.isExpired)
        .toList();

    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return messages;
  }

  static Future<ChatMessage> sendSupportMessage({
    required String text,
  }) async {
    final dynamic response = await ApiClient.post(
      '/messages/support/send',
      body: {
        'text': text.trim(),
      },
    );

    final Map<String, dynamic> root = _asMap(response);
    final Map<String, dynamic> data = _extractData(root);

    final Map<String, dynamic> rawMessage = _asMap(
      data['message'] ?? data['item'],
    );

    return _mapMessage(rawMessage);
  }

  static Future<void> markThreadAsRead(String threadId) async {
    await ApiClient.post(
      '/messages/threads/$threadId/read',
      body: const {},
    );
  }

  static ChatThread _mapThread(Map<String, dynamic> json) {
    final typeRaw = _readString(
          json,
          const ['type', 'threadType', 'thread_type'],
        ) ??
        '';

    final lastMessage = _readString(
          json,
          const ['lastMessage', 'last_message', 'preview'],
        ) ??
        '';

    final lastMessageCategory = _readString(
      json,
      const [
        'lastMessageCategory',
        'last_message_category',
        'category',
      ],
    );

    final lastMessageType = _readString(
      json,
      const [
        'lastMessageType',
        'last_message_type',
        'messageType',
        'message_type',
      ],
    );

    final lastMessageCtaLabel = _readString(
      json,
      const [
        'lastMessageCtaLabel',
        'last_message_cta_label',
        'ctaLabel',
        'cta_label',
      ],
    );

    final lastMessageHasImage = _readBool(
          json,
          const [
            'lastMessageHasImage',
            'last_message_has_image',
            'hasImage',
            'has_image',
          ],
        ) ||
        _readString(
              json,
              const [
                'lastMessageImageUrl',
                'last_message_image_url',
                'imageUrl',
                'image_url',
                'lastMessageImageBase64',
                'last_message_image_base64',
                'imageBase64',
                'image_base64',
              ],
            ) !=
            null;

    final lastMessageHasLink = _readBool(
          json,
          const [
            'lastMessageHasLink',
            'last_message_has_link',
            'hasLink',
            'has_link',
          ],
        ) ||
        _readString(
              json,
              const [
                'lastMessageLinkUrl',
                'last_message_link_url',
                'linkUrl',
                'link_url',
                'href',
                'url',
              ],
            ) !=
            null;

    final lastMessageIsSystem = _readBool(
          json,
          const [
            'lastMessageIsSystem',
            'last_message_is_system',
            'isSystem',
            'is_system',
          ],
        ) ||
        (lastMessageType ?? '').trim().toUpperCase() == 'SYSTEM' ||
        (lastMessageCategory ?? '').trim().isNotEmpty;

    return ChatThread(
      id: _readString(json, const ['id']) ?? '',
      title: _readString(
            json,
            const ['title', 'name'],
          ) ??
          'Conversation',
      lastMessage: lastMessage,
      lastAt: _parseDate(
            json['lastAt'] ?? json['last_at'] ?? json['updatedAt'],
          ) ??
          DateTime.now(),
      unreadCount: _toInt(
        json['unreadCount'] ?? json['unread_count'],
      ),
      isSupport: json['isSupport'] == true ||
          typeRaw.trim().toUpperCase() == 'SUPPORT',
      isOnline: json['isOnline'] == true,
      type: _mapThreadType(typeRaw),
      lastMessageCategory: lastMessageCategory,
      lastMessageType: lastMessageType,
      lastMessageCtaLabel: lastMessageCtaLabel,
      lastMessageHasImage: lastMessageHasImage,
      lastMessageHasLink: lastMessageHasLink,
      lastMessageIsSystem: lastMessageIsSystem,
    );
  }

  static ChatMessage _mapMessage(Map<String, dynamic> json) {
    final senderType =
        (_readString(json, const ['senderType', 'sender_type']) ?? '')
            .trim()
            .toUpperCase();

    final dynamic metaRaw = json['meta'];
    final Map<String, dynamic>? meta =
        metaRaw is Map ? Map<String, dynamic>.from(metaRaw) : null;

    final String? ctaAction = _readString(
      json,
      const [
        'ctaAction',
        'cta_action',
      ],
    );

    final String? imageUrl = _readString(
      json,
      const [
        'imageUrl',
        'image_url',
        'imageBase64',
        'image_base64',
      ],
    );

    final String? linkUrl = _readString(
      json,
      const [
        'linkUrl',
        'link_url',
        'href',
        'url',
      ],
    );

    return ChatMessage(
      id: _readString(json, const ['id']) ?? '',
      threadId: _readString(
            json,
            const ['threadId', 'thread_id'],
          ) ??
          '',
      text: _readString(
            json,
            const ['text', 'message', 'body', 'content'],
          ) ??
          '',
      isMe: json['isMe'] == true || senderType == 'USER',
      createdAt: _parseDate(
            json['createdAt'] ?? json['created_at'] ?? json['sentAt'],
          ) ??
          DateTime.now(),
      isRead: json['isRead'] == true || json['read'] == true,
      isSystem: json['isSystem'] == true || senderType == 'SYSTEM',
      category: _readString(
        json,
        const ['category'],
      ),
      ctaLabel: _readString(
        json,
        const [
          'ctaLabel',
          'cta_label',
        ],
      ),
      ctaAction: ctaAction,
      imageUrl: imageUrl,
      linkUrl: linkUrl,
      expiresAt: _parseDate(
        json['expiresAt'] ?? json['expires_at'],
      ),
      meta: meta,
    );
  }

  static ChatThreadType _mapThreadType(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'ALERTS':
      case 'ANNOUNCEMENT':
      case 'ANNOUNCE':
        return ChatThreadType.alerts;
      case 'SECURITY':
        return ChatThreadType.security;
      case 'SUPPORT':
        return ChatThreadType.support;
      default:
        return ChatThreadType.regular;
    }
  }

  static Map<String, dynamic> _extractData(Map<String, dynamic> root) {
    final dynamic data = root['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return root;
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  static List<dynamic> _asList(dynamic value) {
    if (value is List<dynamic>) return value;
    if (value is List) return List<dynamic>.from(value);
    return const [];
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  static bool _readBool(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;

      if (value is bool) return value;
      if (value is num) return value != 0;

      final text = value.toString().trim().toLowerCase();
      if (text == 'true' || text == '1' || text == 'yes') return true;
      if (text == 'false' || text == '0' || text == 'no') return false;
    }
    return false;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  static String? _readString(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;

      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }
}
