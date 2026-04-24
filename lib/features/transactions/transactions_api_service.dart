import 'package:distribpay/core/api/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:distribpay/core/api/api_exception.dart';

class TransactionsApiService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const bool _debug = true;

  static const String _historyEndpoint = '/history';
  static const String _historyUxEndpoint = '/history/ux';
  static const String _transferEndpoint = '/wallet/transfer';
  static const String _transferPreviewEndpoint = '/wallet/transfer/preview';

  /// ============================================================
  /// GET ACCESS TOKEN
  /// ============================================================
  static Future<String> _requireToken() async {
    final token = await _storage.read(key: 'access_token');

    if (token == null || token.isEmpty) {
      throw Exception('UNAUTHENTICATED');
    }

    return token;
  }

  /// ============================================================
  /// ERROR MAPPING
  /// ============================================================
  static Exception _mapApiError(Object e, {required String context}) {
    if (e is ApiException) {
      final code = (e.code ?? '').trim();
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

    if (msg.contains('INVALID_PIN')) {
      return Exception('INVALID_PIN');
    }

    if (msg.contains('PIN_REQUIRED')) {
      return Exception('PIN_REQUIRED');
    }

    if (msg.contains('PIN_LOCKED')) {
      return Exception('PIN_LOCKED');
    }

    if (msg.contains('INSUFFICIENT_FUNDS')) {
      return Exception('INSUFFICIENT_FUNDS');
    }

    if (msg.contains('RECEIVER_NOT_FOUND')) {
      return Exception('RECEIVER_NOT_FOUND');
    }

    if (msg.contains('RECEIVER_INACTIVE')) {
      return Exception('RECEIVER_INACTIVE');
    }

    if (msg.contains('INVALID_RECEIVER')) {
      return Exception('INVALID_RECEIVER');
    }

    if (msg.contains('SELF_TRANSFER')) {
      return Exception('SELF_TRANSFER');
    }

    if (msg.contains('INVALID_INPUT')) {
      return Exception('INVALID_INPUT');
    }

    if (msg.contains('INVALID_AMOUNT')) {
      return Exception('INVALID_AMOUNT');
    }

    if (msg.contains('DAILY_LIMIT_EXCEEDED')) {
      return Exception('DAILY_LIMIT_EXCEEDED');
    }

    if (msg.contains('LIMIT_PER_TX')) {
      return Exception('LIMIT_PER_TX');
    }

    if (msg.contains('KYC_LIMIT_EXCEEDED')) {
      return Exception('KYC_LIMIT_EXCEEDED');
    }

    if (msg.contains('VELOCITY_EXCEEDED')) {
      return Exception('VELOCITY_EXCEEDED');
    }

    if (msg.contains('PAIR_LIMIT_EXCEEDED')) {
      return Exception('PAIR_LIMIT_EXCEEDED');
    }

    if (msg.contains('FRAUD_BLOCKED')) {
      return Exception('FRAUD_BLOCKED');
    }

    if (msg.contains('FRAUD_CHALLENGE')) {
      return Exception('FRAUD_CHALLENGE');
    }

    if (msg.contains('ACCOUNT_INACTIVE')) {
      return Exception('ACCOUNT_INACTIVE');
    }

    return Exception('${context}_FAILED');
  }

  /// ============================================================
  /// HELPERS
  /// ============================================================
  static int _safeLimit(int value, {int fallback = 20, int max = 50}) {
    if (value <= 0) return fallback;
    if (value > max) return max;
    return value;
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

  static bool _isUserDpId(String value) {
    return RegExp(r'^DP-[A-Z0-9]{7}$').hasMatch(value);
  }

  static bool _isGroupDpId(String value) {
    return RegExp(r'^GRP-[A-Z0-9]{8}$').hasMatch(value);
  }

  static String _normalizeRecipientId(String raw) {
    final value = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

    if (value.isEmpty) {
      throw Exception('INVALID_INPUT');
    }

    if (_isUserDpId(value) || _isGroupDpId(value)) {
      return value;
    }

    if (RegExp(r'^[A-Z0-9]{7}$').hasMatch(value)) {
      return 'DP-$value';
    }

    if (RegExp(r'^[A-Z0-9]{8}$').hasMatch(value)) {
      return 'GRP-$value';
    }

    throw Exception('INVALID_INPUT');
  }

  static String _makeIdempotencyKey() {
    return 'tx-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// ============================================================
  /// PREVIEW INTERNAL TRANSFER
  /// ============================================================
  static Future<Map<String, dynamic>> previewInternalTransfer({
    required String toDpId,
  }) async {
    try {
      final token = await _requireToken();
      final normalizedRecipientId = _normalizeRecipientId(toDpId);

      final endpoint = _buildUri(
        _transferPreviewEndpoint,
        queryParameters: {
          'to_dp_id': normalizedRecipientId,
        },
      );

      if (_debug) {
        print('[TX_PREVIEW] GET $endpoint');
      }

      final data = await ApiClient.get(
        endpoint,
        token: token,
      );

      if (_debug) {
        print('[TX_PREVIEW][RESPONSE] = $data');
      }

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw _mapApiError(e, context: 'TX_PREVIEW');
    }
  }

  /// ============================================================
  /// SEND INTERNAL TRANSFER
  /// ============================================================
  static Future<Map<String, dynamic>> sendInternalTransfer({
    required String toDpId,
    required int amount,
    required String pin,
    String? description,
  }) async {
    try {
      final token = await _requireToken();

      final normalizedRecipientId = _normalizeRecipientId(toDpId);
      final safePin = pin.trim();
      final safeDescription = (description ?? '').trim();

      if (amount <= 0) {
        throw Exception('INVALID_AMOUNT');
      }

      if (safePin.isEmpty) {
        throw Exception('PIN_REQUIRED');
      }

      final body = <String, dynamic>{
        'to_dp_id': normalizedRecipientId,
        'amount': amount,
        'pin': safePin,
        'description': safeDescription,
      };

      if (_debug) {
        print('[TX_SEND] POST $_transferEndpoint');
        print(
          '[TX_SEND][BODY] {'
          'to_dp_id: $normalizedRecipientId, '
          'amount: $amount, '
          'pin: ****, '
          'description: ${safeDescription.isEmpty ? '(empty)' : safeDescription}'
          '}',
        );
      }

      final data = await ApiClient.post(
        _transferEndpoint,
        token: token,
        headers: {
          'Idempotency-Key': _makeIdempotencyKey(),
        },
        body: body,
      );

      if (_debug) {
        print('[TX_SEND][RESPONSE] = $data');
      }

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw _mapApiError(e, context: 'TX_SEND');
    }
  }

  /// ============================================================
  /// FETCH RECENT TRANSACTIONS (Dashboard)
  /// ============================================================
  static Future<List<Map<String, dynamic>>> fetchRecent({
    int limit = 5,
  }) async {
    try {
      final token = await _requireToken();
      final safeLimit = _safeLimit(limit, fallback: 5, max: 20);

      final endpoint = _buildUri(
        _historyUxEndpoint,
        queryParameters: {
          'limit': safeLimit.toString(),
        },
      );

      if (_debug) {
        print('[TX_RECENT] GET $endpoint');
      }

      final data = await ApiClient.get(
        endpoint,
        token: token,
      );

      if (_debug) {
        print('[TX_RECENT] RESPONSE = $data');
      }

      final items = data['items'];

      if (items is! List) {
        return [];
      }

      return items
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      throw _mapApiError(e, context: 'TX_RECENT');
    }
  }

  /// ============================================================
  /// FETCH FULL HISTORY
  /// ============================================================
  static Future<Map<String, dynamic>> fetchHistory({
    int limit = 20,
    String? cursorCreatedAt,
    String? cursorId,
    String? type,
    String? direction,
    String? channel,
    String? search,
    String? from,
    String? to,
    int? minAmount,
    int? maxAmount,
  }) async {
    try {
      final token = await _requireToken();
      final safeLimit = _safeLimit(limit, fallback: 20, max: 50);

      final qp = <String, String>{
        'limit': safeLimit.toString(),
      };

      if (cursorCreatedAt != null &&
          cursorCreatedAt.isNotEmpty &&
          cursorId != null &&
          cursorId.isNotEmpty) {
        qp['cursorCreatedAt'] = cursorCreatedAt;
        qp['cursorId'] = cursorId;
      }

      if (type != null && type.trim().isNotEmpty) {
        qp['type'] = type.trim();
      }

      if (direction != null && direction.trim().isNotEmpty) {
        qp['direction'] = direction.trim();
      }

      if (channel != null && channel.trim().isNotEmpty) {
        qp['channel'] = channel.trim();
      }

      if (search != null && search.trim().isNotEmpty) {
        qp['search'] = search.trim();
      }

      if (from != null && from.trim().isNotEmpty) {
        qp['from'] = from.trim();
      }

      if (to != null && to.trim().isNotEmpty) {
        qp['to'] = to.trim();
      }

      if (minAmount != null && minAmount >= 0) {
        qp['minAmount'] = minAmount.toString();
      }

      if (maxAmount != null && maxAmount >= 0) {
        qp['maxAmount'] = maxAmount.toString();
      }

      final uri = _buildUri(
        _historyEndpoint,
        queryParameters: qp,
      );

      if (_debug) {
        print('[TX_HISTORY] GET $uri');
      }

      final data = await ApiClient.get(
        uri,
        token: token,
      );

      if (_debug) {
        print('[TX_HISTORY] RESPONSE = $data');
      }

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw _mapApiError(e, context: 'TX_HISTORY');
    }
  }

  /// ============================================================
  /// FETCH NEW ITEMS AFTER A GIVEN CURSOR
  /// ============================================================
  static Future<Map<String, dynamic>> refreshHistory({
    required String sinceCreatedAt,
    required String sinceId,
  }) async {
    try {
      final token = await _requireToken();

      final uri = _buildUri(
        '$_historyEndpoint/refresh',
        queryParameters: {
          'sinceCreatedAt': sinceCreatedAt,
          'sinceId': sinceId,
        },
      );

      if (_debug) {
        print('[TX_HISTORY_REFRESH] GET $uri');
      }

      final data = await ApiClient.get(
        uri,
        token: token,
      );

      if (_debug) {
        print('[TX_HISTORY_REFRESH] RESPONSE = $data');
      }

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw _mapApiError(e, context: 'TX_HISTORY_REFRESH');
    }
  }

  /// ============================================================
  /// HUMAN ERROR MESSAGE (UI)
  /// ============================================================
  static String getTransferErrorMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    switch (raw) {
      case 'INVALID_PIN':
        return 'Code PIN incorrect.';
      case 'PIN_LOCKED':
        return 'Trop de tentatives. Réessaie plus tard.';
      case 'PIN_REQUIRED':
        return 'Le code PIN est requis.';
      case 'INSUFFICIENT_FUNDS':
        return 'Solde insuffisant.';
      case 'RECEIVER_NOT_FOUND':
        return 'Destinataire ou groupe introuvable.';
      case 'RECEIVER_INACTIVE':
        return 'Le destinataire est inactif.';
      case 'INVALID_RECEIVER':
        return 'Ce destinataire ne peut pas recevoir de transfert.';
      case 'SELF_TRANSFER':
        return 'Tu ne peux pas t’envoyer de l’argent à toi-même.';
      case 'INVALID_INPUT':
        return 'Les informations saisies sont invalides.';
      case 'INVALID_AMOUNT':
        return 'Montant invalide.';
      case 'DAILY_LIMIT_EXCEEDED':
        return 'Limite journalière dépassée.';
      case 'LIMIT_PER_TX':
        return 'Montant trop élevé pour un transfert.';
      case 'KYC_LIMIT_EXCEEDED':
        return 'Limite KYC dépassée.';
      case 'VELOCITY_EXCEEDED':
        return 'Trop de transferts rapprochés. Réessaie dans un moment.';
      case 'PAIR_LIMIT_EXCEEDED':
        return 'Limite atteinte pour ce bénéficiaire.';
      case 'FRAUD_BLOCKED':
        return 'Transfert bloqué pour raison de sécurité.';
      case 'FRAUD_CHALLENGE':
        return 'Transfert suspendu pour vérification.';
      case 'ACCOUNT_INACTIVE':
        return 'Ton compte est inactif.';
      case 'UNAUTHENTICATED':
      case 'SESSION_EXPIRED':
        return 'Session expirée. Reconnecte-toi.';
      case 'NO_INTERNET':
        return 'Pas de connexion Internet.';
      case 'REQUEST_TIMEOUT':
        return 'Le serveur met trop de temps à répondre.';
      case 'TOO_MANY_REQUESTS':
        return 'Trop de requêtes en peu de temps. Réessaie dans quelques secondes.';
      default:
        return 'Transfert impossible pour le moment.';
    }
  }
}
