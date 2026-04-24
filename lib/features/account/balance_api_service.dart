import 'package:distribpay/core/api/api_client.dart';

class BalanceApiService {
  static Future<Map<String, dynamic>> fetchBalanceRaw() async {
    // ApiClient gère baseUrl + Authorization + refresh
    final data = await ApiClient.get('/account/balance/raw', auth: true);
    return data;
  }
}
