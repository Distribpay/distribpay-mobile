import 'package:distribpay/core/api/api_client.dart';

class VaultApiService {
  VaultApiService._();

  static const String _summaryEndpoint = '/savings/summary';
  static const String _listEndpoint = '/savings/list';
  static const String _createLockEndpoint = '/savings/block';
  static const String _requestReleaseEndpoint =
      '/savings/flexible/request-release';
  static const String _cancelReleaseEndpoint =
      '/savings/flexible/cancel-release';

  /// ======================================================
  /// Résumé coffre-fort
  /// GET /savings/summary
  /// ======================================================
  static Future<Map<String, dynamic>> fetchVaultSummary() async {
    try {
      final raw = await ApiClient.get(_summaryEndpoint);
      final data = _unwrap(raw);

      final summaryRaw =
          data['summary'] ?? data['vaultSummary'] ?? data['vault'];

      if (summaryRaw is Map) {
        return Map<String, dynamic>.from(summaryRaw);
      }

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw Exception(_mapVaultError(e));
    }
  }

  /// ======================================================
  /// Liste détaillée des blocages
  /// GET /savings/list
  /// ======================================================
  static Future<Map<String, dynamic>> fetchVaultLocks() async {
    try {
      final raw = await ApiClient.get(_listEndpoint);
      final data = _unwrap(raw);
      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw Exception(_mapVaultError(e));
    }
  }

  /// ======================================================
  /// Créer un blocage
  /// POST /savings/block
  /// type = STRICT | FLEXIBLE
  /// ======================================================
  static Future<Map<String, dynamic>> createLock({
    required int amount,
    required String type,
    DateTime? releaseDate,
    required String pin,
    String? notes,
  }) async {
    final normalizedType = type.trim().toUpperCase();
    final cleanPin = pin.trim();
    final cleanNotes = notes?.trim();

    if (amount <= 0) {
      throw Exception('Montant invalide.');
    }

    if (normalizedType != 'STRICT' && normalizedType != 'FLEXIBLE') {
      throw Exception('Type de blocage invalide.');
    }

    if (cleanPin.length != 5) {
      throw Exception('Le code PIN doit contenir 5 chiffres.');
    }

    if (releaseDate == null) {
      throw Exception('La date de déblocage est requise.');
    }

    final body = <String, dynamic>{
      'amount': amount,
      'type': normalizedType,
      'pin': cleanPin,
      'releaseDate': releaseDate.toIso8601String(),
      if (cleanNotes != null && cleanNotes.isNotEmpty) 'notes': cleanNotes,
    };

    try {
      final raw = await ApiClient.post(
        _createLockEndpoint,
        body: body,
      );

      return Map<String, dynamic>.from(_unwrap(raw));
    } catch (e) {
      throw Exception(_mapVaultError(e));
    }
  }

  /// ======================================================
  /// Demande de déblocage flexible
  /// POST /savings/flexible/request-release
  /// Déblocage global depuis le compte flexible agrégé
  /// ======================================================
  static Future<Map<String, dynamic>> requestFlexibleRelease({
    required int amount,
    required String pin,
  }) async {
    final cleanPin = pin.trim();

    if (amount <= 0) {
      throw Exception('Montant invalide.');
    }

    if (cleanPin.length != 5) {
      throw Exception('Le code PIN doit contenir 5 chiffres.');
    }

    try {
      final raw = await ApiClient.post(
        _requestReleaseEndpoint,
        body: {
          'amount': amount,
          'pin': cleanPin,
        },
      );

      return Map<String, dynamic>.from(_unwrap(raw));
    } catch (e) {
      throw Exception(_mapVaultError(e));
    }
  }

  /// ======================================================
  /// Annuler une demande de déblocage flexible
  /// POST /savings/flexible/cancel-release
  /// Le backend peut attendre requestId, pendingRequestId, id,
  /// ou simplement annuler la demande pending courante.
  /// ======================================================
  static Future<Map<String, dynamic>> cancelFlexibleRelease({
    required String requestId,
  }) async {
    final cleanRequestId = requestId.trim();

    final body = <String, dynamic>{};
    if (cleanRequestId.isNotEmpty) {
      body['requestId'] = cleanRequestId;
      body['pendingRequestId'] = cleanRequestId;
      body['id'] = cleanRequestId;
    }

    try {
      final raw = await ApiClient.post(
        _cancelReleaseEndpoint,
        body: body,
      );

      return Map<String, dynamic>.from(_unwrap(raw));
    } catch (e) {
      throw Exception(_mapVaultError(e));
    }
  }

  /// ======================================================
  /// Compatibilité ancien flow
  /// ======================================================
  static Future<void> requestEmergencyUnlock({
    required String savingsId,
    required String pin,
  }) async {
    final parsedAmount = int.tryParse(
      savingsId.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    if (parsedAmount == null || parsedAmount <= 0) {
      throw Exception('Montant invalide.');
    }

    await requestFlexibleRelease(
      amount: parsedAmount,
      pin: pin,
    );
  }

  /// ======================================================
  /// Helpers parsing summary
  /// ======================================================
  static int readStrictTotal(Map<String, dynamic> summary) {
    return _toInt(
      summary['strictTotal'] ??
          summary['strict'] ??
          summary['strictFcfa'] ??
          summary['strict_total'] ??
          summary['strictBalance'],
    );
  }

  static int readFlexibleTotal(Map<String, dynamic> summary) {
    return _toInt(
      summary['flexibleTotal'] ??
          summary['flexible'] ??
          summary['flexibleFcfa'] ??
          summary['flexible_total'] ??
          summary['flexibleBalance'],
    );
  }

  static int readPendingReleaseTotal(Map<String, dynamic> summary) {
    return _toInt(
      summary['pendingReleaseTotal'] ??
          summary['pendingRelease'] ??
          summary['pending_release_total'] ??
          summary['pendingUnlockTotal'] ??
          summary['pending'] ??
          summary['pendingFcfa'],
    );
  }

  static Map<String, dynamic>? readPendingUnlock(Map<String, dynamic> summary) {
    final raw = summary['pendingUnlock'] ??
        summary['pending_unlock'] ??
        summary['pendingReleaseDetails'] ??
        summary['pending_release'];

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    return null;
  }

  /// ======================================================
  /// Helpers parsing locks list
  /// ======================================================
  static List<Map<String, dynamic>> readLockItems(Map<String, dynamic> data) {
    final raw =
        data['items'] ?? data['locks'] ?? data['savings'] ?? data['list'];

    if (raw is! List) return const <Map<String, dynamic>>[];

    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static List<Map<String, dynamic>> readStrictItems(Map<String, dynamic> data) {
    final raw = data['strict'] ?? data['strictItems'] ?? data['strict_locks'];

    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    final items = readLockItems(data);
    return items
        .where((e) => _readType(e) == 'STRICT')
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static List<Map<String, dynamic>> readFlexibleItems(
    Map<String, dynamic> data,
  ) {
    final raw =
        data['flexible'] ?? data['flexibleItems'] ?? data['flexible_locks'];

    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    final items = readLockItems(data);
    return items
        .where((e) => _readType(e) == 'FLEXIBLE')
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// ======================================================
  /// Helpers lecture item
  /// ======================================================
  static String readSavingsId(Map<String, dynamic> item) {
    return _toStr(
      item['id'] ?? item['savings_id'] ?? item['savingsId'],
    );
  }

  static int readAmount(Map<String, dynamic> item) {
    return _toInt(
      item['amount'] ?? item['lockedAmount'] ?? item['value'],
    );
  }

  static String readStatus(Map<String, dynamic> item) {
    return _toStr(
      item['status'] ?? item['state'],
    ).toUpperCase();
  }

  static DateTime? readCreatedAt(Map<String, dynamic> item) {
    return _toDate(
      item['createdAt'] ?? item['startDate'] ?? item['created_at'],
    );
  }

  static DateTime? readUnlockAt(Map<String, dynamic> item) {
    return _toDate(
      item['pendingReleaseAt'] ??
          item['releaseDate'] ??
          item['unlockAt'] ??
          item['release_date'] ??
          item['releasedAt'],
    );
  }

  static double readPenaltyRate(Map<String, dynamic> item) {
    return _normalizePenaltyRate(item['penaltyRate']);
  }

  static int readPenaltyAmount(Map<String, dynamic> item) {
    return _toInt(
      item['penaltyAmount'] ?? item['previewPenaltyAmount'],
    );
  }

  static int readNetAmount(Map<String, dynamic> item) {
    return _toInt(
      item['netAmount'] ?? item['previewNetAmount'] ?? item['releasedAmount'],
    );
  }

  /// ======================================================
  /// Internal helpers
  /// ======================================================
  static Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'];

      if (inner is Map<String, dynamic>) {
        return inner;
      }

      if (inner is Map) {
        return Map<String, dynamic>.from(inner);
      }

      return raw;
    }

    if (raw is Map) {
      final casted = Map<String, dynamic>.from(raw);
      final inner = casted['data'];

      if (inner is Map<String, dynamic>) {
        return inner;
      }

      if (inner is Map) {
        return Map<String, dynamic>.from(inner);
      }

      return casted;
    }

    return <String, dynamic>{};
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final clean = _toStr(value).replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(clean) ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();

    final clean = _toStr(value).replaceAll(',', '.');
    return double.tryParse(clean) ?? 0.0;
  }

  static double _normalizePenaltyRate(dynamic value) {
    final parsed = _toDouble(value);
    if (parsed <= 0) return 0.0;
    return parsed > 1 ? parsed / 100 : parsed;
  }

  static String _toStr(dynamic value) {
    return (value ?? '').toString().trim();
  }

  static DateTime? _toDate(dynamic value) {
    final raw = _toStr(value);
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  static String _readType(Map<String, dynamic> item) {
    return (item['type'] ?? item['lockType'] ?? item['lock_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
  }

  /// ======================================================
  /// Mapping erreurs backend -> messages UI
  /// ======================================================
  static String _mapVaultError(Object e) {
    final raw =
        e.toString().replaceFirst('Exception: ', '').trim().toUpperCase();

    if (raw.contains('UNAUTHORIZED') ||
        raw.contains('UNAUTHENTICATED') ||
        raw.contains('SESSION_EXPIRED')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    if (raw.contains('PIN_REQUIRED')) {
      return 'Le code PIN est requis.';
    }

    if (raw.contains('INVALID_PIN')) {
      return 'Code PIN invalide.';
    }

    if (raw.contains('PIN_LOCKED') || raw.contains('ACCOUNT_LOCKED')) {
      return 'Trop d’essais PIN. Réessaie plus tard.';
    }

    if (raw.contains('INVALID_AMOUNT') ||
        raw.contains('AMOUNT_INVALID') ||
        raw.contains('AMOUNT_REQUIRED')) {
      return 'Montant invalide.';
    }

    if (raw.contains('INVALID_TYPE')) {
      return 'Type de blocage invalide.';
    }

    if (raw.contains('RELEASE_DATE_REQUIRED')) {
      return 'La date de déblocage est requise.';
    }

    if (raw.contains('INVALID_RELEASE_DATE') ||
        raw.contains('RELEASE_DATE_INVALID')) {
      return 'La date de déblocage est invalide.';
    }

    if (raw.contains('REQUEST_ID_REQUIRED')) {
      return 'Identifiant de demande manquant.';
    }

    if (raw.contains('ACCOUNT_NOT_FOUND')) {
      return 'Compte introuvable.';
    }

    if (raw.contains('ACCOUNT_BUSY')) {
      return 'Une autre opération est déjà en cours sur ce compte.';
    }

    if (raw.contains('SAVINGS_ID_REQUIRED')) {
      return 'Identifiant de blocage manquant.';
    }

    if (raw.contains('SAVINGS_NOT_FOUND')) {
      return 'Blocage introuvable.';
    }

    if (raw.contains('REQUEST_NOT_FOUND') ||
        raw.contains('PENDING_REQUEST_NOT_FOUND')) {
      return 'Demande de déblocage introuvable.';
    }

    if (raw.contains('INSUFFICIENT_FUNDS') ||
        raw.contains('INSUFFICIENT_BALANCE')) {
      return 'Solde insuffisant pour cette opération.';
    }

    if (raw.contains('FORBIDDEN')) {
      return 'Action non autorisée.';
    }

    if (raw.contains('INVALID_STATE') || raw.contains('STATE_INVALID')) {
      return 'Cette opération n’est pas possible dans l’état actuel.';
    }

    if (raw.contains('ALREADY_PENDING') ||
        raw.contains('RELEASE_ALREADY_PENDING')) {
      return 'Une demande de déblocage est déjà en cours.';
    }

    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    if (raw.contains('REQUEST_TIMEOUT') || raw.contains('TIMEOUT')) {
      return 'Le serveur met trop de temps à répondre.';
    }

    if (raw.contains('SAVINGS_BLOCK_FAILED')) {
      return 'Impossible de créer le blocage.';
    }

    if (raw.contains('REQUEST_RELEASE_FAILED')) {
      return 'Impossible d’initier le déblocage.';
    }

    if (raw.contains('CANCEL_RELEASE_FAILED')) {
      return 'Impossible d’annuler le déblocage.';
    }

    if (raw.contains('SAVINGS_SUMMARY_FAILED')) {
      return 'Impossible de charger le résumé du coffre-fort.';
    }

    if (raw.contains('SAVINGS_LIST_FAILED')) {
      return 'Impossible de charger les blocages du coffre-fort.';
    }

    if (raw.contains('NOT_FOUND')) {
      return 'Route API introuvable. Vérifie l’endpoint utilisé.';
    }

    return 'Opération coffre-fort impossible pour le moment.';
  }
}
