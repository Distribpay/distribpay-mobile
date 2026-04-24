import 'package:distribpay/core/api/api_client.dart';

class ReceiveApiService {
  ReceiveApiService._();

  static Future<Map<String, dynamic>> createQrDepositRequest({
    required int amount,
    required String reason,
    required String pin,
  }) async {
    final cleanReason = reason.trim();
    final cleanPin = pin.trim();

    if (amount <= 0) {
      throw Exception('Demande invalide. Vérifie le montant.');
    }

    if (cleanReason.isEmpty) {
      throw Exception('Le motif est requis.');
    }

    if (cleanPin.length < 4) {
      throw Exception('Code PIN invalide.');
    }

    try {
      final data = await ApiClient.post(
        '/scan-payment/create-request',
        body: {
          'amount': amount,
          'reason': cleanReason,
          'pin': cleanPin,
        },
      );

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw Exception(_mapReceiveError(e));
    }
  }

  static String _mapReceiveError(Object e) {
    final raw = e.toString().replaceFirst('Exception: ', '').trim();

    if (raw.contains('UNAUTHORIZED') ||
        raw.contains('UNAUTHENTICATED') ||
        raw.contains('SESSION_EXPIRED')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    if (raw.contains('INVALID_PIN')) {
      return 'Code PIN invalide.';
    }

    if (raw.contains('INVALID_AMOUNT') ||
        raw.contains('INVALID_SCAN_PAYMENT_REQUEST')) {
      return 'Demande invalide. Vérifie le montant.';
    }

    if (raw.contains('REASON_REQUIRED')) {
      return 'Le motif est requis.';
    }

    if (raw.contains('REQUESTER_INFO_REQUIRED')) {
      return 'Informations du demandeur incomplètes.';
    }

    if (raw.contains('QR_SHORT_ID_REQUIRED')) {
      return 'Code QR compact invalide.';
    }

    if (raw.contains('QR_SHORT_ID_GENERATION_FAILED')) {
      return 'Impossible de générer la référence QR.';
    }

    if (raw.contains('QR_SIGNING_SECRET_MISSING')) {
      return 'Configuration QR incomplète côté serveur.';
    }

    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    if (raw.contains('REQUEST_TIMEOUT')) {
      return 'Le serveur met trop de temps à répondre.';
    }

    return 'Impossible de générer le QR pour le moment.';
  }
}
