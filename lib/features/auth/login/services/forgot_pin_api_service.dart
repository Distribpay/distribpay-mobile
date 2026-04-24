import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

class ForgotPinApiService {
  static const bool _debug = true;

  static String _normalizeContact(String raw) {
    final s = raw.trim().replaceAll(RegExp(r'\s+'), '');
    if (s.isEmpty) return s;

    if (s.contains('@')) return s.toLowerCase();

    if (RegExp(r'^\+2290\d{9}$').hasMatch(s)) return s;
    if (RegExp(r'^0\d{9}$').hasMatch(s)) return '+229$s';

    if (s.startsWith('00')) return '+${s.substring(2)}';
    if (s.startsWith('+')) return s;

    return s;
  }

  static Exception _mapApiError(Object e, {required String context}) {
    if (e is ApiException) {
      final code = e.code?.trim() ?? '';
      final status = e.statusCode;

      if (_debug) {
        print(
          '[API_ERROR][$context] status=$status code=$code message=${e.message}',
        );
      }

      if (context == 'FORGOT_PRECHECK') {
        if (status == 400) {
          return Exception(
              code.isNotEmpty ? code : 'FORGOT_PRECHECK_BAD_REQUEST');
        }
        if (status == 404) return Exception('ACCOUNT_NOT_FOUND');
        if (status == 409) {
          return Exception(code.isNotEmpty ? code : 'RECOVERY_NOT_AVAILABLE');
        }
        if (status == 429) return Exception('FORGOT_PRECHECK_RATE_LIMITED');
      }

      if (context == 'FORGOT_VERIFY_QUESTION') {
        if (status == 400) {
          return Exception(
              code.isNotEmpty ? code : 'FORGOT_VERIFY_BAD_REQUEST');
        }
        if (status == 401) {
          return Exception(code.isNotEmpty ? code : 'INVALID_ANSWER');
        }
        if (status == 404) return Exception('ACCOUNT_NOT_FOUND');
        if (status == 409) {
          return Exception(code.isNotEmpty ? code : 'SECURITY_MISCONFIGURED');
        }
        if (status == 429) return Exception('FORGOT_VERIFY_RATE_LIMITED');
      }

      if (context == 'FORGOT_RESEND_OTP') {
        if (status == 400) {
          return Exception(
              code.isNotEmpty ? code : 'FORGOT_RESEND_BAD_REQUEST');
        }
        if (status == 404) return Exception('ACCOUNT_NOT_FOUND');
        if (status == 429) {
          return Exception('FORGOT_RESEND_OTP_RATE_LIMITED');
        }
      }

      if (context == 'FORGOT_VERIFY_OTP') {
        if (status == 400) {
          return Exception(code.isNotEmpty ? code : 'FORGOT_OTP_BAD_REQUEST');
        }
        if (status == 401) {
          return Exception(code.isNotEmpty ? code : 'INVALID_OTP');
        }
        if (status == 404) {
          return Exception(code.isNotEmpty ? code : 'OTP_NOT_FOUND');
        }
        if (status == 410) {
          return Exception(code.isNotEmpty ? code : 'OTP_EXPIRED');
        }
        if (status == 429) {
          return Exception('FORGOT_VERIFY_OTP_RATE_LIMITED');
        }
      }

      if (context == 'FORGOT_RESET_PIN') {
        if (status == 400) {
          return Exception(code.isNotEmpty ? code : 'FORGOT_RESET_BAD_REQUEST');
        }
        if (status == 403) {
          return Exception(code.isNotEmpty ? code : 'OTP_REQUIRED');
        }
        if (status == 404) return Exception('ACCOUNT_NOT_FOUND');
        if (status == 409) {
          return Exception(code.isNotEmpty ? code : 'RECOVERY_NOT_AVAILABLE');
        }
        if (status == 429) return Exception('FORGOT_RESET_RATE_LIMITED');
      }

      return Exception(code.isNotEmpty ? code : '${context}_FAILED');
    }

    final msg = e.toString();
    if (msg.contains('NO_INTERNET')) return Exception('NO_INTERNET');
    if (msg.contains('REQUEST_TIMEOUT')) return Exception('REQUEST_TIMEOUT');

    return Exception('${context}_FAILED');
  }

  static Future<Map<String, dynamic>> precheck({
    required String contact,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      if (_debug) {
        print('[FORGOT_PRECHECK] raw=$contact -> norm=$normalized');
      }

      return await ApiClient.post(
        '/auth/forgot/precheck',
        auth: false,
        body: {'contact': normalized},
      );
    } catch (e) {
      throw _mapApiError(e, context: 'FORGOT_PRECHECK');
    }
  }

  static Future<Map<String, dynamic>> verifyQuestion({
    required String contact,
    required String answer,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      if (_debug) {
        print('[FORGOT_VERIFY_QUESTION] contact(norm)=$normalized');
      }

      return await ApiClient.post(
        '/auth/forgot/verify-question',
        auth: false,
        body: {
          'contact': normalized,
          'answer': answer,
        },
      );
    } catch (e) {
      throw _mapApiError(e, context: 'FORGOT_VERIFY_QUESTION');
    }
  }

  static Future<Map<String, dynamic>> resendOtp({
    required String contact,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      if (_debug) {
        print('[FORGOT_RESEND_OTP] contact(norm)=$normalized');
      }

      return await ApiClient.post(
        '/auth/forgot/resend-otp',
        auth: false,
        body: {'contact': normalized},
      );
    } catch (e) {
      throw _mapApiError(e, context: 'FORGOT_RESEND_OTP');
    }
  }

  static Future<Map<String, dynamic>> verifyOtp({
    required String contact,
    required String otp,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      if (_debug) {
        print('[FORGOT_VERIFY_OTP] contact(norm)=$normalized otp=$otp');
      }

      return await ApiClient.post(
        '/auth/forgot/verify-otp',
        auth: false,
        body: {
          'contact': normalized,
          'otp': otp,
        },
      );
    } catch (e) {
      throw _mapApiError(e, context: 'FORGOT_VERIFY_OTP');
    }
  }

  static Future<Map<String, dynamic>> resetPin({
    required String contact,
    required String newPin,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      if (_debug) {
        print('[FORGOT_RESET_PIN] contact(norm)=$normalized');
      }

      return await ApiClient.post(
        '/auth/forgot/reset-pin',
        auth: false,
        body: {
          'contact': normalized,
          'newPin': newPin,
        },
      );
    } catch (e) {
      throw _mapApiError(e, context: 'FORGOT_RESET_PIN');
    }
  }
}
