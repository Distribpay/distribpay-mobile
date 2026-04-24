import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

class AdminKycApiService {
  static Future<List<Map<String, dynamic>>> fetchPendingKyc() async {
    final data = await ApiClient.get('/kyc/admin/pending');

    final items = (data['items'] as List<dynamic>?) ?? const [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> approveKyc(String userId) async {
    await ApiClient.post('/kyc/approve/${userId.trim()}');
  }

  static Future<void> rejectKyc({
    required String userId,
    required String reason,
  }) async {
    await ApiClient.post(
      '/kyc/reject/${userId.trim()}',
      body: {
        'reason': reason.trim(),
      },
    );
  }

  static String cleanError(Object error) {
    if (error is ApiException) {
      final msg = error.message.trim();
      if (msg.isNotEmpty &&
          msg != 'HTTP_ERROR_${error.statusCode}' &&
          msg != 'Erreur serveur') {
        return msg;
      }

      final code = (error.code ?? '').trim().toUpperCase();
      switch (code) {
        case 'UNAUTHORIZED':
          return 'Authentification requise.';
        case 'FORBIDDEN':
          return 'Accès refusé.';
        case 'KYC_NOT_PENDING':
          return 'Ce dossier KYC n’est plus en attente.';
        case 'REJECT_REASON_REQUIRED':
          return 'Le motif de rejet est requis.';
        case 'USER_NOT_FOUND':
          return 'Utilisateur introuvable.';
        default:
          return code.isEmpty ? 'Une erreur est survenue.' : code;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    if (raw == 'NO_INTERNET') return 'Pas de connexion internet.';
    if (raw == 'REQUEST_TIMEOUT') return 'La requête a expiré.';
    if (raw == 'SESSION_EXPIRED') return 'Votre session a expiré.';
    return raw.isEmpty ? 'Une erreur est survenue.' : raw;
  }
}
