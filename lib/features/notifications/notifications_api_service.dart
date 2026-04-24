import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NotificationsApiService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const bool _debug = true;
  static const String _notificationsEndpoint = '/notifications';

  static Future<String> _requireToken([String? token]) async {
    final directToken = token?.trim() ?? '';
    if (directToken.isNotEmpty) {
      return directToken;
    }

    final storedToken = await _storage.read(key: 'access_token');

    if (storedToken == null || storedToken.trim().isEmpty) {
      throw Exception('UNAUTHENTICATED');
    }

    return storedToken.trim();
  }

  static Exception _mapApiError(Object e, {required String context}) {
    if (e is ApiException) {
      final code = e.code?.trim() ?? '';
      return Exception(code.isNotEmpty ? code : '${context}_FAILED');
    }

    final msg = e.toString();

    if (msg.contains('NO_INTERNET')) {
      return Exception('NO_INTERNET');
    }

    if (msg.contains('REQUEST_TIMEOUT')) {
      return Exception('REQUEST_TIMEOUT');
    }

    if (msg.contains('UNAUTHENTICATED')) {
      return Exception('UNAUTHENTICATED');
    }

    if (msg.contains('SESSION_EXPIRED')) {
      return Exception('SESSION_EXPIRED');
    }

    if (msg.contains('TOO_MANY_REQUESTS')) {
      return Exception('TOO_MANY_REQUESTS');
    }

    return Exception('${context}_FAILED');
  }

  static String _buildUri(
    String path, {
    Map<String, String>? queryParameters,
  }) {
    return Uri(
      path: path,
      queryParameters: queryParameters == null || queryParameters.isEmpty
          ? null
          : queryParameters,
    ).toString();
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

  static Map<String, dynamic> _extractData(dynamic response) {
    final root = _asMap(response);
    final data = root['data'];

    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);

    return root;
  }

  static Future<List<Map<String, dynamic>>> fetchNotifications({
    String? token,
    int limit = 20,
    bool onlyUnread = false,
    String? source,
    String? groupId,
  }) async {
    try {
      final resolvedToken = await _requireToken(token);

      final query = <String, String>{
        'limit': limit.toString(),
        'onlyUnread': onlyUnread.toString(),
      };

      final normalizedSource = source?.trim() ?? '';
      if (normalizedSource.isNotEmpty) {
        query['source'] = normalizedSource.toUpperCase();
      }

      final normalizedGroupId = groupId?.trim() ?? '';
      if (normalizedGroupId.isNotEmpty) {
        query['groupId'] = normalizedGroupId.toUpperCase();
      }

      final endpoint = _buildUri(
        _notificationsEndpoint,
        queryParameters: query,
      );

      if (_debug) {
        debugPrint('[NOTIFS] GET $endpoint');
      }

      final response = await ApiClient.get(
        endpoint,
        token: resolvedToken,
      );

      if (_debug) {
        debugPrint('[NOTIFS] RESPONSE = $response');
      }

      final data = _extractData(response);
      final items = _asList(data['items']);

      return items
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      throw _mapApiError(e, context: 'NOTIFS_LIST');
    }
  }

  static Future<Map<String, dynamic>> refreshNotifications({
    String? token,
    required String sinceCreatedAt,
    required String sinceId,
    String? source,
    String? groupId,
  }) async {
    try {
      final resolvedToken = await _requireToken(token);

      final query = <String, String>{
        'sinceCreatedAt': sinceCreatedAt,
        'sinceId': sinceId,
      };

      final normalizedSource = source?.trim() ?? '';
      if (normalizedSource.isNotEmpty) {
        query['source'] = normalizedSource.toUpperCase();
      }

      final normalizedGroupId = groupId?.trim() ?? '';
      if (normalizedGroupId.isNotEmpty) {
        query['groupId'] = normalizedGroupId.toUpperCase();
      }

      final endpoint = _buildUri(
        '$_notificationsEndpoint/refresh',
        queryParameters: query,
      );

      if (_debug) {
        debugPrint('[NOTIFS_REFRESH] GET $endpoint');
      }

      final response = await ApiClient.get(
        endpoint,
        token: resolvedToken,
      );

      if (_debug) {
        debugPrint('[NOTIFS_REFRESH] RESPONSE = $response');
      }

      return _extractData(response);
    } catch (e) {
      throw _mapApiError(e, context: 'NOTIFS_REFRESH');
    }
  }

  static Future<int> fetchUnreadCount({
    String? token,
    String? source,
    String? groupId,
  }) async {
    try {
      final resolvedToken = await _requireToken(token);

      final query = <String, String>{};

      final normalizedSource = source?.trim() ?? '';
      if (normalizedSource.isNotEmpty) {
        query['source'] = normalizedSource.toUpperCase();
      }

      final normalizedGroupId = groupId?.trim() ?? '';
      if (normalizedGroupId.isNotEmpty) {
        query['groupId'] = normalizedGroupId.toUpperCase();
      }

      final endpoint = _buildUri(
        '$_notificationsEndpoint/unread-count',
        queryParameters: query,
      );

      if (_debug) {
        debugPrint('[NOTIFS_COUNT] GET $endpoint');
      }

      final response = await ApiClient.get(
        endpoint,
        token: resolvedToken,
      );

      if (_debug) {
        debugPrint('[NOTIFS_COUNT] RESPONSE = $response');
      }

      final data = _extractData(response);
      final unread = data['unread'] ?? data['count'] ?? data['unreadCount'];

      if (unread is int) return unread;
      if (unread is num) return unread.toInt();

      return int.tryParse('${unread ?? ''}') ?? 0;
    } catch (e) {
      throw _mapApiError(e, context: 'NOTIFS_COUNT');
    }
  }

  static Future<void> markAsRead(
    String id, {
    String? token,
  }) async {
    try {
      final resolvedToken = await _requireToken(token);
      final resolvedId = id.trim();

      if (resolvedId.isEmpty) {
        throw Exception('INVALID_NOTIFICATION_ID');
      }

      if (_debug) {
        debugPrint('[NOTIFS_READ] PUT /notifications/$resolvedId/read');
      }

      await ApiClient.put(
        '$_notificationsEndpoint/$resolvedId/read',
        token: resolvedToken,
        body: const <String, dynamic>{},
      );
    } catch (e) {
      throw _mapApiError(e, context: 'NOTIFS_READ');
    }
  }

  static Future<void> markAllAsRead({
    String? token,
    String? source,
    String? groupId,
  }) async {
    try {
      final resolvedToken = await _requireToken(token);

      final query = <String, String>{};

      final normalizedSource = source?.trim() ?? '';
      if (normalizedSource.isNotEmpty) {
        query['source'] = normalizedSource.toUpperCase();
      }

      final normalizedGroupId = groupId?.trim() ?? '';
      if (normalizedGroupId.isNotEmpty) {
        query['groupId'] = normalizedGroupId.toUpperCase();
      }

      final endpoint = _buildUri(
        '$_notificationsEndpoint/read-all',
        queryParameters: query,
      );

      if (_debug) {
        debugPrint('[NOTIFS_READ_ALL] PUT $endpoint');
      }

      await ApiClient.put(
        endpoint,
        token: resolvedToken,
        body: const <String, dynamic>{},
      );
    } catch (e) {
      throw _mapApiError(e, context: 'NOTIFS_READ_ALL');
    }
  }

  static String getErrorMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    switch (raw) {
      case 'UNAUTHENTICATED':
      case 'SESSION_EXPIRED':
        return 'Session expirée. Reconnecte-toi.';
      case 'NO_INTERNET':
        return 'Pas de connexion Internet.';
      case 'REQUEST_TIMEOUT':
        return 'Le serveur met trop de temps à répondre.';
      case 'TOO_MANY_REQUESTS':
        return 'Trop de requêtes en peu de temps. Réessaie dans quelques secondes.';
      case 'INVALID_NOTIFICATION_ID':
        return 'Notification invalide.';
      default:
        return 'Impossible de charger les notifications.';
    }
  }
}
