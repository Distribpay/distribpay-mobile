import 'package:distribpay/core/api/api_client.dart';

class ReferralApiService {
  ReferralApiService._();

  static const String _meEndpoint = '/referral/me';
  static const String _codeEndpoint = '/referral/code';
  static const String _referralsEndpoint = '/referral/referrals';
  static const String _rewardsEndpoint = '/referral/rewards';

  static Future<Map<String, dynamic>> fetchMe() async {
    try {
      final raw = await ApiClient.get(_meEndpoint);
      return _unwrap(raw);
    } catch (e) {
      throw Exception(_mapReferralError(e));
    }
  }

  static Future<Map<String, dynamic>> setCode({
    required String code,
  }) async {
    final cleanCode = code.trim();

    if (cleanCode.length < 3) {
      throw Exception('Le code doit contenir au moins 3 caractères.');
    }

    try {
      final raw = await ApiClient.post(
        _codeEndpoint,
        body: {
          'code': cleanCode,
        },
      );

      return _unwrap(raw);
    } catch (e) {
      throw Exception(_mapReferralError(e));
    }
  }

  static Future<Map<String, dynamic>> fetchReferrals() async {
    try {
      final raw = await ApiClient.get(_referralsEndpoint);
      return _unwrap(raw);
    } catch (e) {
      throw Exception(_mapReferralError(e));
    }
  }

  static Future<Map<String, dynamic>> fetchRewards() async {
    try {
      final raw = await ApiClient.get(_rewardsEndpoint);
      return _unwrap(raw);
    } catch (e) {
      throw Exception(_mapReferralError(e));
    }
  }

  static Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final data = raw['data'];

      if (data is Map<String, dynamic>) {
        return data;
      }

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return raw;
    }

    if (raw is Map) {
      final casted = Map<String, dynamic>.from(raw);
      final data = casted['data'];

      if (data is Map<String, dynamic>) {
        return data;
      }

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return casted;
    }

    return <String, dynamic>{};
  }

  static String _mapReferralError(Object e) {
    final raw = e.toString().replaceFirst('Exception: ', '').toUpperCase();

    if (raw.contains('UNAUTHORIZED') ||
        raw.contains('UNAUTHENTICATED') ||
        raw.contains('SESSION_EXPIRED')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    if (raw.contains('REFERRAL_CODE_REQUIRED')) {
      return 'Code de parrainage requis.';
    }

    if (raw.contains('REFERRAL_CODE_ALREADY_USED')) {
      return 'Ce code de parrainage est déjà utilisé.';
    }

    if (raw.contains('REFERRAL_CODE_LOCKED')) {
      return 'Ton code de parrainage est déjà verrouillé.';
    }

    if (raw.contains('SELF_REFERRAL_FORBIDDEN')) {
      return 'Tu ne peux pas utiliser ton propre code.';
    }

    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    if (raw.contains('REQUEST_TIMEOUT') || raw.contains('TIMEOUT')) {
      return 'Le serveur met trop de temps à répondre.';
    }

    return 'Service parrainage indisponible pour le moment.';
  }
}
