import 'package:distribpay/core/api/api_client.dart';

class GroupSensitiveApiService {
  static Future<Map<String, dynamic>> deleteGroup({
    required String token,
    required String groupId,
    required String pin,
    required String confirmPin,
    required String groupNameConfirmation,
    String? reason,
  }) async {
    final cleanedToken = token.trim();
    final cleanedGroupId = groupId.trim().toUpperCase();
    final cleanedPin = pin.trim();
    final cleanedConfirmPin = confirmPin.trim();
    final cleanedGroupNameConfirmation = groupNameConfirmation.trim();
    final cleanedReason = (reason ?? '').trim();

    if (cleanedToken.isEmpty) {
      throw Exception('Session invalide. Veuillez vous reconnecter.');
    }

    if (cleanedGroupId.isEmpty) {
      throw Exception('groupId invalide.');
    }

    if (cleanedPin.isEmpty) {
      throw Exception('Code PIN requis.');
    }

    if (cleanedConfirmPin.isEmpty) {
      throw Exception('Confirmation du code PIN requise.');
    }

    if (cleanedGroupNameConfirmation.isEmpty) {
      throw Exception('Le nom du groupe est requis pour confirmer.');
    }

    final body = <String, dynamic>{
      'pin': cleanedPin,
      'confirmPin': cleanedConfirmPin,
      'groupNameConfirmation': cleanedGroupNameConfirmation,
      if (cleanedReason.isNotEmpty) 'reason': cleanedReason,
    };

    final response = await ApiClient.post(
      '/groups/$cleanedGroupId/sensitive/delete',
      token: cleanedToken,
      body: body,
    );

    return Map<String, dynamic>.from(response);
  }
}
