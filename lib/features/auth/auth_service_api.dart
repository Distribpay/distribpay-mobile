// lib/features/auth/auth_service_api.dart

import 'package:distribpay/core/api/api_client.dart';

import 'auth_service.dart';
import 'models/login_precheck_response.dart';

class AuthServiceApi implements AuthService {
  const AuthServiceApi();

  // ─────────────────────────────
  // 🔐 LOGIN PRECHECK
  // ─────────────────────────────
  @override
  Future<LoginPrecheckResponse> precheckLogin({
    required String identifier,
    required String deviceId,
  }) async {
    try {
      // ✅ Backend: alias /auth/prelogin -> /auth/login/check
      // (Tu peux aussi appeler directement '/auth/login/check' si tu préfères)
      final responseData = await ApiClient.post(
        '/auth/prelogin',
        auth: false, // ✅ IMPORTANT: endpoint public
        body: {
          // ✅ selon ton backend: souvent "contact"
          // si ton login.check.routes attend "contact", remplace "identifier" -> "contact"
          'identifier': identifier,
          'contact': identifier, // ✅ compat si backend attend "contact"
          'device_id': deviceId,
          'deviceId': deviceId, // ✅ compat si backend attend "deviceId"
        },
      );

      return LoginPrecheckResponse.fromJson(responseData);
    } catch (e) {
      throw Exception('LOGIN_PRECHECK_FAILED: $e');
    }
  }
}
