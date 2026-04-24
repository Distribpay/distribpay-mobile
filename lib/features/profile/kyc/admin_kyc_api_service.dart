import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

class AdminKycApiService {
  static Future<List<Map<String, dynamic>>> getPendingKyc() async {
    final data = await ApiClient.get('/kyc/pending');
    final items = (data['items'] as List?) ?? const [];

    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Map<String, dynamic>> approveKyc(String userId) async {
    return ApiClient.post('/kyc/approve/$userId');
  }

  static Future<Map<String, dynamic>> rejectKyc({
    required String userId,
    required String reason,
  }) async {
    return ApiClient.post(
      '/kyc/reject/$userId',
      body: {
        'reason': reason.trim(),
      },
    );
  }

  static String cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final msg = error.message.trim();

      switch (code) {
        case 'UNAUTHORIZED':
        case 'UNAUTHENTICATED':
          return 'Authentification requise.';
        case 'INVALID_USER_ID':
          return 'Identifiant utilisateur invalide.';
        case 'KYC_NOT_PENDING':
          return 'Ce dossier KYC n’est plus en attente.';
        case 'REJECT_REASON_REQUIRED':
          return 'Le motif de rejet est requis.';
      }

      if (msg.isNotEmpty &&
          msg != 'HTTP_ERROR_${error.statusCode}' &&
          msg != 'Erreur serveur') {
        return msg;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    switch (raw) {
      case 'NO_INTERNET':
        return 'Pas de connexion internet.';
      case 'REQUEST_TIMEOUT':
        return 'La requête a expiré.';
      case 'SESSION_EXPIRED':
        return 'Votre session a expiré. Reconnectez-vous.';
      default:
        return raw.isEmpty ? 'Une erreur est survenue.' : raw;
    }
  }
}
