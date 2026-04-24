// lib/features/account/account_api_service.dart
import 'package:distribpay/core/api/api_client.dart';

class AccountApiService {
  static Future<Map<String, dynamic>> fetchBalance() async {
    return ApiClient.get(
      '/account/balance',
      auth: true,
    );
  }
}
