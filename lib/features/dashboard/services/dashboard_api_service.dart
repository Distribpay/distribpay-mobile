import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:distribpay/core/api/api_client.dart';

class DashboardApiService {
  const DashboardApiService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  // ─────────────────────────────
  // LOAD DASHBOARD DATA
  // ─────────────────────────────
  static Future<Map<String, dynamic>> loadDashboard() async {
    try {
      /// 🔐 récupérer token sécurisé
      final token = await _storage.read(key: 'access_token');

      if (token == null || token.isEmpty) {
        throw Exception('NO_TOKEN');
      }

      /// 🌐 appel API centralisé
      final data = await ApiClient.get(
        '/user/dashboard',
        token: token,
      );

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw Exception('DASHBOARD_LOAD_FAILED: $e');
    }
  }
}
