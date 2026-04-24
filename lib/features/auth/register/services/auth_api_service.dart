import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthApiService {
  static const String _baseUrl = 'https://api.distribpay.com';

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Map<String, dynamic> _decodeJson(http.Response res) {
    final body = res.body.trim();
    if (body.isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      throw Exception('INVALID_RESPONSE_FORMAT');
    } catch (_) {
      throw Exception('INVALID_RESPONSE_FORMAT');
    }
  }

  static Exception _apiException(
    String fallback,
    Map<String, dynamic> payload,
  ) {
    final code = payload['code']?.toString().trim();
    final message = payload['message']?.toString().trim();

    if (code != null &&
        code.isNotEmpty &&
        message != null &&
        message.isNotEmpty) {
      return Exception('$code|$message');
    }

    if (code != null && code.isNotEmpty) {
      return Exception(code);
    }

    if (message != null && message.isNotEmpty) {
      return Exception(message);
    }

    return Exception(fallback);
  }

  static Future<Map<String, dynamic>> login({
    required String contact,
    required String pin,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/login');

    final res = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({
        'contact': contact.trim(),
        'pin': pin.trim(),
      }),
    );

    final payload = _decodeJson(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw _apiException('LOGIN_FAILED', payload);
    }

    final status = payload['status']?.toString();
    if (status != 'OK') {
      throw _apiException('LOGIN_FAILED', payload);
    }

    final data = payload['data'];
    if (data is! Map) {
      throw Exception('INVALID_LOGIN_RESPONSE');
    }

    return Map<String, dynamic>.from(data);
  }

  static Future<Map<String, dynamic>> loginCheck({
    required String contact,
    Map<String, dynamic>? device,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/prelogin');

    final res = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({
        'contact': contact.trim(),
        if (device != null) 'device': device,
      }),
    );

    final payload = _decodeJson(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw _apiException('LOGIN_CHECK_FAILED', payload);
    }

    if (payload['status']?.toString() != 'OK') {
      throw _apiException('LOGIN_CHECK_FAILED', payload);
    }

    final data = payload['data'];
    if (data is! Map) {
      throw Exception('INVALID_LOGIN_CHECK_RESPONSE');
    }

    return Map<String, dynamic>.from(data);
  }

  static Future<Map<String, dynamic>> refreshToken({
    required String refreshToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/refresh-token');

    final res = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({
        'refreshToken': refreshToken.trim(),
      }),
    );

    final payload = _decodeJson(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw _apiException('REFRESH_FAILED', payload);
    }

    if (payload['status']?.toString() != 'OK') {
      throw _apiException('REFRESH_FAILED', payload);
    }

    final data = payload['data'];
    if (data is! Map) {
      throw Exception('INVALID_REFRESH_RESPONSE');
    }

    return Map<String, dynamic>.from(data);
  }
}
