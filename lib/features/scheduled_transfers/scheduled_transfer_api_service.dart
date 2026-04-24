import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ScheduledTransferItem {
  final String id;
  final String reference;
  final String destinationType;
  final String beneficiaryName;
  final String? toDpId;
  final String? toMobileNumber;
  final int amount;
  final int fee;
  final int netAmount;
  final String currency;
  final String description;
  final String frequency;
  final DateTime executeAt;
  final DateTime? nextExecutionAt;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? rectifiableUntil;
  final bool rectificationChanged;
  final DateTime? rectifiedAt;
  final String? previousDpId;
  final String? previousMobileNumber;
  final DateTime? previousExecuteAt;
  final String? previousDescription;

  const ScheduledTransferItem({
    required this.id,
    required this.reference,
    required this.destinationType,
    required this.beneficiaryName,
    required this.toDpId,
    required this.toMobileNumber,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.currency,
    required this.description,
    required this.frequency,
    required this.executeAt,
    required this.nextExecutionAt,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.rectifiableUntil,
    required this.rectificationChanged,
    required this.rectifiedAt,
    required this.previousDpId,
    required this.previousMobileNumber,
    required this.previousExecuteAt,
    required this.previousDescription,
  });

  factory ScheduledTransferItem.fromMap(Map<String, dynamic> map) {
    final rectification = map['rectification'] is Map
        ? Map<String, dynamic>.from(map['rectification'] as Map)
        : <String, dynamic>{};

    DateTime? parseDate(dynamic value) {
      final raw = value?.toString().trim() ?? '';
      if (raw.isEmpty) return null;
      try {
        return DateTime.parse(raw).toLocal();
      } catch (_) {
        return null;
      }
    }

    int parseInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse('${value ?? 0}') ?? 0;
    }

    String pickString(List<dynamic> candidates) {
      for (final candidate in candidates) {
        final value = (candidate ?? '').toString().trim();
        if (value.isNotEmpty) return value;
      }
      return '';
    }

    final destinationType = pickString([
      map['destinationType'],
    ]).toUpperCase();

    final resolvedToDpId = pickString([
      map['toDpId'],
      map['dpId'],
    ]);

    final resolvedToMobileNumber = pickString([
      map['toMobileNumber'],
      map['mobileNumber'],
      map['phone'],
    ]);

    final resolvedBeneficiaryName = pickString([
      map['beneficiaryName'],
      map['counterpartyName'],
      map['recipientName'],
      destinationType == 'DISTRIBPAY' ? resolvedToDpId : resolvedToMobileNumber,
    ]);

    final resolvedPreviousDpId = pickString([
      map['previousDpId'],
      rectification['previousDpId'],
    ]);

    final resolvedPreviousMobileNumber = pickString([
      map['previousMobileNumber'],
      rectification['previousMobileNumber'],
    ]);

    final resolvedPreviousDescription = pickString([
      map['previousDescription'],
      rectification['previousDescription'],
    ]);

    return ScheduledTransferItem(
      id: pickString([
        map['id'],
        map['_id'],
      ]),
      reference: pickString([
        map['reference'],
      ]),
      destinationType: destinationType,
      beneficiaryName: resolvedBeneficiaryName.isEmpty
          ? 'Destinataire'
          : resolvedBeneficiaryName,
      toDpId: resolvedToDpId.isEmpty ? null : resolvedToDpId,
      toMobileNumber:
          resolvedToMobileNumber.isEmpty ? null : resolvedToMobileNumber,
      amount: parseInt(map['amount']),
      fee: parseInt(map['fee']),
      netAmount: parseInt(map['netAmount']),
      currency: pickString([
        map['currency'],
        'XOF',
      ]),
      description: pickString([
        map['description'],
      ]),
      frequency: pickString([
        map['frequency'],
        'ONE_TIME',
      ]),
      executeAt: parseDate(map['executeAt']) ?? DateTime.now(),
      nextExecutionAt: parseDate(map['nextExecutionAt']),
      status: pickString([
        map['status'],
      ]),
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
      rectifiableUntil: parseDate(
        map['rectifiableUntil'] ?? rectification['allowedUntil'],
      ),
      rectificationChanged: rectification['changed'] == true,
      rectifiedAt: parseDate(
        map['rectifiedAt'] ?? rectification['changedAt'],
      ),
      previousDpId: resolvedPreviousDpId.isEmpty ? null : resolvedPreviousDpId,
      previousMobileNumber: resolvedPreviousMobileNumber.isEmpty
          ? null
          : resolvedPreviousMobileNumber,
      previousExecuteAt: parseDate(
        map['previousExecuteAt'] ?? rectification['previousExecuteAt'],
      ),
      previousDescription: resolvedPreviousDescription.isEmpty
          ? null
          : resolvedPreviousDescription,
    );
  }
}

/// =======================================================
/// ScheduledTransferApiService
/// =======================================================
class ScheduledTransferApiService {
  ScheduledTransferApiService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _basePath = '/wallet/transfer/schedule';

  static String get _baseUrl {
    const env = String.fromEnvironment('API_BASE_URL');

    if (env.trim().isNotEmpty) {
      return env.trim();
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:3000';
    }

    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3000';
    }

    if (Platform.isIOS ||
        Platform.isMacOS ||
        Platform.isWindows ||
        Platform.isLinux) {
      return 'http://127.0.0.1:3000';
    }

    return 'http://127.0.0.1:3000';
  }

  static Future<String?> _getToken() async {
    const keys = <String>[
      'access_token',
      'token',
      'auth_token',
      'jwt',
    ];

    for (final key in keys) {
      final value = await _storage.read(key: key);
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    return null;
  }

  static Uri _uri(String path, [Map<String, dynamic>? query]) {
    final cleanBase = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;

    final cleanPath = path.startsWith('/') ? path : '/$path';

    final uri = Uri.parse('$cleanBase$cleanPath');

    if (query == null || query.isEmpty) return uri;

    final normalizedQuery = <String, String>{};

    query.forEach((key, value) {
      if (value == null) return;
      final asString = value.toString().trim();
      if (asString.isEmpty) return;
      normalizedQuery[key] = asString;
    });

    return uri.replace(
      queryParameters: normalizedQuery.isEmpty ? null : normalizedQuery,
    );
  }

  static Future<Map<String, String>> _headers({bool requireAuth = true}) async {
    final token = await _getToken();

    if (requireAuth && (token == null || token.isEmpty)) {
      throw Exception('TOKEN_MISSING');
    }

    return <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decodeBody(http.Response response) {
    final raw = response.body.trim();

    if (raw.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return <String, dynamic>{'raw': decoded};
    } catch (_) {
      return <String, dynamic>{'raw': raw};
    }
  }

  static String _pickString(List<dynamic> candidates) {
    for (final c in candidates) {
      final v = (c ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  static Exception _asApiException(
    http.Response response,
    Map<String, dynamic> body,
  ) {
    final nestedData =
        body['data'] is Map ? Map<String, dynamic>.from(body['data']) : null;

    final code = _pickString([
      body['code'],
      body['error'],
      nestedData?['code'],
      nestedData?['error'],
    ]);

    final message = _pickString([
      body['message'],
      nestedData?['message'],
    ]);

    if (response.statusCode == 401 || response.statusCode == 403) {
      return Exception(code.isNotEmpty ? code : 'UNAUTHORIZED');
    }

    if (response.statusCode == 404) {
      return Exception(code.isNotEmpty ? code : 'NOT_FOUND');
    }

    if (code.isNotEmpty && message.isNotEmpty) {
      return Exception('$code|$message');
    }

    if (code.isNotEmpty) {
      return Exception(code);
    }

    if (message.isNotEmpty) {
      return Exception(message);
    }

    return Exception('HTTP_${response.statusCode}');
  }

  static Future<http.Response> _safeGet({
    required Uri uri,
    required Map<String, String> headers,
  }) async {
    try {
      return await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 20));
    } on SocketException {
      throw Exception('NO_INTERNET');
    } on TimeoutException {
      throw Exception('REQUEST_TIMEOUT');
    }
  }

  static Future<http.Response> _safePost({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, dynamic> payload,
  }) async {
    try {
      return await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));
    } on SocketException {
      throw Exception('NO_INTERNET');
    } on TimeoutException {
      throw Exception('REQUEST_TIMEOUT');
    }
  }

  static Future<http.Response> _safePatch({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, dynamic> payload,
  }) async {
    try {
      return await http
          .patch(
            uri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));
    } on SocketException {
      throw Exception('NO_INTERNET');
    } on TimeoutException {
      throw Exception('REQUEST_TIMEOUT');
    }
  }

  static String _normalizeDestinationType(String value) {
    return value.trim().toUpperCase();
  }

  static String _normalizeFrequency(String value) {
    return value.trim().toUpperCase();
  }

  static bool _isUserDpId(String value) {
    return RegExp(r'^DP-[A-Z0-9]{7}$').hasMatch(value.trim().toUpperCase());
  }

  static bool _isGroupDpId(String value) {
    return RegExp(r'^GRP-[A-Z0-9]{8}$').hasMatch(value.trim().toUpperCase());
  }

  static String _normalizeRecipientId(String? value) {
    final raw = (value ?? '').trim().toUpperCase().replaceAll(' ', '');

    if (raw.isEmpty) return '';

    if (_isUserDpId(raw) || _isGroupDpId(raw)) {
      return raw;
    }

    if (RegExp(r'^[A-Z0-9]{7}$').hasMatch(raw)) {
      return 'DP-$raw';
    }

    if (RegExp(r'^[A-Z0-9]{8}$').hasMatch(raw)) {
      return 'GRP-$raw';
    }

    return raw;
  }

  static String _normalizeMobile(String? value) {
    return (value ?? '').replaceAll(RegExp(r'[^\d+]'), '').trim();
  }

  static String _normalizeDescription(String? value) {
    return (value ?? '').trim();
  }

  static List<ScheduledTransferItem> _extractItems(Map<String, dynamic> body) {
    dynamic source = body['items'];

    if (source is! List) {
      final data = body['data'];

      if (data is List) {
        source = data;
      } else if (data is Map<String, dynamic>) {
        if (data['items'] is List) {
          source = data['items'];
        } else if (data['transfers'] is List) {
          source = data['transfers'];
        }
      } else if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        if (map['items'] is List) {
          source = map['items'];
        } else if (map['transfers'] is List) {
          source = map['transfers'];
        }
      }
    }

    if (source is! List) return const [];

    return source
        .whereType<Map>()
        .map(
          (e) => ScheduledTransferItem.fromMap(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  static ScheduledTransferItem _extractOne(Map<String, dynamic> body) {
    dynamic candidate = body['item'] ?? body['transfer'];

    if (candidate == null) {
      final data = body['data'];

      if (data is Map<String, dynamic>) {
        candidate = data['item'] ?? data['transfer'] ?? data;
      } else if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        candidate = map['item'] ?? map['transfer'] ?? map;
      }
    }

    candidate ??= body;

    if (candidate is Map<String, dynamic>) {
      return ScheduledTransferItem.fromMap(candidate);
    }

    if (candidate is Map) {
      return ScheduledTransferItem.fromMap(
        Map<String, dynamic>.from(candidate),
      );
    }

    throw Exception('INVALID_RESPONSE');
  }

  /// =======================================================
  /// CREATE
  /// =======================================================
  static Future<Map<String, dynamic>> createScheduledTransfer({
    required String destinationType,
    String? toDpId,
    String? toMobileNumber,
    required int amount,
    required DateTime executeAt,
    String description = '',
    String frequency = 'ONE_TIME',
    String? pin,
  }) async {
    final normalizedDestinationType =
        _normalizeDestinationType(destinationType);
    final normalizedFrequency = _normalizeFrequency(frequency);
    final normalizedRecipientId = _normalizeRecipientId(toDpId);
    final normalizedMobile = _normalizeMobile(toMobileNumber);
    final normalizedDescription = _normalizeDescription(description);
    final normalizedPin = (pin ?? '').trim();

    if (amount <= 0) {
      throw Exception('INVALID_AMOUNT');
    }

    if (normalizedPin.length != 5) {
      throw Exception('INVALID_PIN');
    }

    if (executeAt.isBefore(DateTime.now())) {
      throw Exception('EXECUTION_DATE_PAST');
    }

    if (normalizedDestinationType == 'DISTRIBPAY' &&
        normalizedRecipientId.isEmpty) {
      throw Exception('INVALID_RECEIVER');
    }

    if (normalizedDestinationType == 'MOBILE_MONEY' &&
        normalizedMobile.isEmpty) {
      throw Exception('INVALID_MOBILE_NUMBER');
    }

    final payload = <String, dynamic>{
      'destinationType': normalizedDestinationType,
      'amount': amount,
      'executeAt': executeAt.toUtc().toIso8601String(),
      'description': normalizedDescription,
      'frequency': normalizedFrequency,
      if (normalizedDestinationType == 'DISTRIBPAY')
        'toDpId': normalizedRecipientId,
      if (normalizedDestinationType == 'MOBILE_MONEY')
        'toMobileNumber': normalizedMobile,
      if (normalizedPin.isNotEmpty) 'pin': normalizedPin,
    };

    final response = await _safePost(
      uri: _uri(_basePath),
      headers: await _headers(),
      payload: payload,
    );

    final body = _decodeBody(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    throw _asApiException(response, body);
  }

  /// =======================================================
  /// LIST
  /// =======================================================
  static Future<List<ScheduledTransferItem>> listScheduledTransfers({
    String? status,
    int limit = 50,
  }) async {
    final response = await _safeGet(
      uri: _uri(_basePath, <String, dynamic>{
        if (status != null && status.trim().isNotEmpty)
          'status': status.trim().toUpperCase(),
        'limit': limit,
      }),
      headers: await _headers(),
    );

    final body = _decodeBody(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _extractItems(body);
    }

    throw _asApiException(response, body);
  }

  /// =======================================================
  /// DETAIL
  /// =======================================================
  static Future<ScheduledTransferItem> getScheduledTransfer(
    String transferId,
  ) async {
    final id = transferId.trim();

    if (id.isEmpty) {
      throw Exception('INVALID_TRANSFER_ID');
    }

    final response = await _safeGet(
      uri: _uri('$_basePath/$id'),
      headers: await _headers(),
    );

    final body = _decodeBody(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _extractOne(body);
    }

    throw _asApiException(response, body);
  }

  /// =======================================================
  /// EDIT / RECTIFY
  /// =======================================================
  static Future<Map<String, dynamic>> editScheduledTransfer({
    required String transferId,
    String? newDestinationType,
    String? newToDpId,
    String? newToMobileNumber,
    DateTime? newExecuteAt,
    String? newDescription,
  }) async {
    final id = transferId.trim();

    if (id.isEmpty) {
      throw Exception('INVALID_TRANSFER_ID');
    }

    final payload = <String, dynamic>{};

    if (newDestinationType != null && newDestinationType.trim().isNotEmpty) {
      payload['newDestinationType'] =
          _normalizeDestinationType(newDestinationType);
    }

    if (newToDpId != null && newToDpId.trim().isNotEmpty) {
      payload['newToDpId'] = _normalizeRecipientId(newToDpId);
    }

    if (newToMobileNumber != null && newToMobileNumber.trim().isNotEmpty) {
      payload['newToMobileNumber'] = _normalizeMobile(newToMobileNumber);
    }

    if (newExecuteAt != null) {
      if (newExecuteAt.isBefore(DateTime.now())) {
        throw Exception('EXECUTION_DATE_PAST');
      }
      payload['newExecuteAt'] = newExecuteAt.toUtc().toIso8601String();
    }

    if (newDescription != null) {
      payload['newDescription'] = _normalizeDescription(newDescription);
    }

    if (payload.isEmpty) {
      throw Exception('NO_MODIFICATION');
    }

    final response = await _safePatch(
      uri: _uri('$_basePath/$id/edit'),
      headers: await _headers(),
      payload: payload,
    );

    final body = _decodeBody(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    throw _asApiException(response, body);
  }

  /// =======================================================
  /// ERROR UX
  /// =======================================================
  static String getScheduleErrorMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw.contains('TOKEN_MISSING')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    if (raw.contains('SocketException')) {
      return 'Impossible de contacter le serveur.';
    }

    if (raw.contains('REQUEST_TIMEOUT') || raw.contains('TimeoutException')) {
      return 'La requête a expiré. Réessaie.';
    }

    if (raw.contains('UNAUTHORIZED') ||
        raw.contains('UNAUTHENTICATED') ||
        raw.contains('SESSION_EXPIRED')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    if (raw.contains('INVALID_PIN')) {
      return 'Code PIN invalide.';
    }

    if (raw.contains('INVALID_TRANSFER_ID')) {
      return 'Identifiant de transfert invalide.';
    }

    if (raw.contains('INVALID_INPUT') || raw.contains('INVALID_PARAMS')) {
      return 'Paramètres invalides.';
    }

    if (raw.contains('INVALID_AMOUNT')) {
      return 'Montant invalide.';
    }

    if (raw.contains('INVALID_DESTINATION_TYPE')) {
      return 'Type de destination invalide.';
    }

    if (raw.contains('INVALID_FREQUENCY')) {
      return 'Fréquence invalide.';
    }

    if (raw.contains('INVALID_RECEIVER') ||
        raw.contains('RECEIVER_NOT_FOUND')) {
      return 'Destinataire ou groupe introuvable.';
    }

    if (raw.contains('INVALID_MOBILE_NUMBER')) {
      return 'Numéro Mobile Money invalide.';
    }

    if (raw.contains('INVALID_EXECUTION_DATE')) {
      return 'Date d’exécution invalide.';
    }

    if (raw.contains('EXECUTION_DATE_PAST')) {
      return 'Choisis une date future.';
    }

    if (raw.contains('DESCRIPTION_TOO_LONG')) {
      return 'Le motif est trop long.';
    }

    if (raw.contains('SELF_TRANSFER')) {
      return 'Tu ne peux pas te programmer un transfert à toi-même.';
    }

    if (raw.contains('SYSTEM_ACCOUNT_FORBIDDEN')) {
      return 'Cette destination n’est pas autorisée.';
    }

    if (raw.contains('ACCOUNT_BUSY') ||
        raw.contains('INSUFFICIENT_FUNDS') ||
        raw.contains('INSUFFICIENT_FUNDS_OR_ALREADY_RESERVED')) {
      return 'Solde insuffisant pour programmer ce transfert.';
    }

    if (raw.contains('ACCOUNT_NOT_FOUND') ||
        raw.contains('SENDER_ACCOUNT_NOT_FOUND')) {
      return 'Compte principal introuvable.';
    }

    if (raw.contains('SCHEDULE_TRANSFER_DUPLICATE')) {
      return 'Ce transfert est déjà programmé.';
    }

    if (raw.contains('TP_NOT_FOUND')) {
      return 'Transfert programmé introuvable.';
    }

    if (raw.contains('TP_NOT_MODIFIABLE')) {
      return 'Ce transfert ne peut plus être modifié.';
    }

    if (raw.contains('RECTIFICATION_ALREADY_USED')) {
      return 'Cette programmation a déjà été modifiée une fois.';
    }

    if (raw.contains('RECTIFICATION_EXPIRED')) {
      return 'Le délai de modification a expiré.';
    }

    if (raw.contains('NO_MODIFICATION')) {
      return 'Aucune modification détectée.';
    }

    if (raw.contains('RECURRING_TRANSFER_NOT_SUPPORTED_YET')) {
      return 'La programmation hebdomadaire ou mensuelle n’est pas encore disponible.';
    }

    if (raw.contains('TP_CREATE_FAILED')) {
      return 'Impossible de programmer le transfert.';
    }

    if (raw.contains('TP_RECTIFY_FAILED')) {
      return 'Impossible de modifier le transfert programmé.';
    }

    if (raw.contains('TP_LIST_FAILED')) {
      return 'Impossible de charger les programmations.';
    }

    if (raw.contains('TP_DETAIL_FAILED')) {
      return 'Impossible de charger le détail.';
    }

    if (raw.contains('INVALID_RESPONSE')) {
      return 'Réponse serveur invalide.';
    }

    if (raw.contains('NOT_FOUND') || raw.contains('Route not found')) {
      return 'Route API introuvable.';
    }

    if (raw.contains('HTTP_500')) {
      return 'Erreur serveur. Réessaie plus tard.';
    }

    if (raw.contains('HTTP_404')) {
      return 'Route API introuvable.';
    }

    if (raw.contains('HTTP_401') || raw.contains('HTTP_403')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    return 'Une erreur est survenue.';
  }
}
