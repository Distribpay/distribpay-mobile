import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';
import 'package:distribpay/core/auth/session_store.dart';
import 'package:distribpay/core/device/device_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LoginApiService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const bool _debug = true;

  /// Normalisation BJ alignée backend:
  /// - Email -> lowercase
  /// - 0XXXXXXXXX        -> +2290XXXXXXXXX
  /// - +2290XXXXXXXXX    -> ok
  /// - 002290XXXXXXXXX   -> +2290XXXXXXXXX
  /// - 2290XXXXXXXXX     -> +2290XXXXXXXXX
  static String _normalizeContact(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'\s+'), '');
    if (s.isEmpty) return s;

    if (s.contains('@')) {
      return s.toLowerCase();
    }

    if (s.startsWith('00')) {
      s = '+${s.substring(2)}';
    }

    if (RegExp(r'^2290\d{9}$').hasMatch(s)) return '+$s';
    if (RegExp(r'^\+2290\d{9}$').hasMatch(s)) return s;
    if (RegExp(r'^0\d{9}$').hasMatch(s)) return '+229$s';

    return s;
  }

  /// Supporte:
  /// - {status:'OK', data:{...}}
  /// - {...} direct
  static Map<String, dynamic> _unwrap(Map<String, dynamic> data) {
    final status = data['status'];
    final inner = data['data'];

    if ((status == 'OK' || status == 'ERROR') && inner is Map) {
      return Map<String, dynamic>.from(inner);
    }

    return Map<String, dynamic>.from(data);
  }

  static String? _pickToken(Map<String, dynamic> data, String key) {
    final v1 = data[key];
    if (v1 is String && v1.trim().isNotEmpty) {
      return v1.trim();
    }

    final altKey = key == 'access_token'
        ? 'accessToken'
        : key == 'refresh_token'
            ? 'refreshToken'
            : null;

    if (altKey != null) {
      final v2 = data[altKey];
      if (v2 is String && v2.trim().isNotEmpty) {
        return v2.trim();
      }
    }

    if (key == 'access_token') {
      final v3 = data['token'];
      if (v3 is String && v3.trim().isNotEmpty) {
        return v3.trim();
      }
    }

    return null;
  }

  static Map<String, dynamic>? _pickUser(Map<String, dynamic> data) {
    final u = data['user'];
    if (u is Map<String, dynamic>) return u;
    if (u is Map) return Map<String, dynamic>.from(u);
    return null;
  }

  static String? _pickUserId(Map<String, dynamic> data) {
    final user = _pickUser(data);

    final fromUser = (user?['id'] ??
            user?['_id'] ??
            user?['user_id'] ??
            user?['userId'] ??
            user?['uid'])
        ?.toString()
        .trim();

    if (fromUser != null && fromUser.isNotEmpty) {
      return fromUser;
    }

    final fromTop = (data['user_id'] ?? data['userId'])?.toString().trim();

    if (fromTop != null && fromTop.isNotEmpty) {
      return fromTop;
    }

    return null;
  }

  static String? _pickContactNormalized(Map<String, dynamic> data) {
    final user = _pickUser(data);

    final fromUser = (user?['contact_normalized'] ??
            user?['contactNormalized'] ??
            user?['contact'])
        ?.toString()
        .trim();

    if (fromUser != null && fromUser.isNotEmpty) {
      return fromUser;
    }

    final fromTop = (data['contact_normalized'] ??
            data['contactNormalized'] ??
            data['contact'])
        ?.toString()
        .trim();

    if (fromTop != null && fromTop.isNotEmpty) {
      return fromTop;
    }

    return null;
  }

  static Exception _mapApiError(Object e, {required String context}) {
    if (e is ApiException) {
      final String code = (e.code ?? '').trim().toUpperCase();
      final int status = e.statusCode ?? 0;

      if (_debug) {
        // ignore: avoid_print
        print('[API_ERROR][$context] status=$status code=$code');
      }

      if (context == 'LOGIN_CHECK') {
        if (code == 'ACCOUNT_NOT_FOUND' || code == 'USER_NOT_FOUND') {
          return Exception('LOGIN_CHECK_NOT_FOUND');
        }

        if (code == 'INVALID_CONTACT' || code == 'MISSING_FIELDS') {
          return Exception('LOGIN_CHECK_BAD_REQUEST');
        }

        if (code == 'TOO_MANY_ATTEMPTS' || code == 'TOO_MANY_REQUESTS') {
          return Exception('LOGIN_CHECK_RATE_LIMITED');
        }

        if (code == 'SECURITY_SETUP_REQUIRED' ||
            code == 'SECURITY_QUESTION_MISSING') {
          return Exception('SECURITY_SETUP_REQUIRED');
        }

        if (code == 'SECURITY_QUESTION_REQUIRED') {
          return Exception('SECURITY_QUESTION_REQUIRED');
        }

        if (status == 400) return Exception('LOGIN_CHECK_BAD_REQUEST');
        if (status == 401) return Exception('LOGIN_CHECK_UNAUTHENTICATED');
        if (status == 404) return Exception('LOGIN_CHECK_NOT_FOUND');
        if (status == 409) {
          return Exception(code.isNotEmpty ? code : 'LOGIN_CHECK_CONFLICT');
        }
        if (status == 429) return Exception('LOGIN_CHECK_RATE_LIMITED');
      }

      if (context == 'VERIFY_SECURITY') {
        if (code == 'SECURITY_QUESTION_MISSING' ||
            code == 'SECURITY_SETUP_REQUIRED') {
          return Exception('SECURITY_SETUP_REQUIRED');
        }

        if (code == 'SECURITY_ANSWER_INVALID' ||
            code == 'INVALID_SECURITY_ANSWER' ||
            code == 'WRONG_SECURITY_ANSWER' ||
            code == 'SECURITY_ANSWER_INCORRECT') {
          return Exception('SECURITY_ANSWER_INVALID');
        }

        if (code == 'ACCOUNT_LOCKED') {
          return Exception('ACCOUNT_LOCKED');
        }

        if (code == 'TOO_MANY_REQUESTS' || code == 'TOO_MANY_ATTEMPTS') {
          return Exception('VERIFY_SECURITY_RATE_LIMITED');
        }

        if (status == 400) return Exception('VERIFY_SECURITY_BAD_REQUEST');
        if (status == 401) {
          return Exception(
            code.isNotEmpty ? code : 'VERIFY_SECURITY_UNAUTHENTICATED',
          );
        }
        if (status == 403) return Exception('VERIFY_SECURITY_FORBIDDEN');
        if (status == 404) return Exception('VERIFY_SECURITY_NOT_FOUND');
        if (status == 409) {
          return Exception(
            code.isNotEmpty ? code : 'VERIFY_SECURITY_CONFLICT',
          );
        }
        if (status == 423) return Exception('ACCOUNT_LOCKED');
        if (status == 429) return Exception('VERIFY_SECURITY_RATE_LIMITED');
      }

      if (context == 'LOGIN_PIN') {
        if (code == 'INVALID_PIN') return Exception('INVALID_PIN');
        if (code == 'ACCOUNT_LOCKED') return Exception('ACCOUNT_LOCKED');
        if (code == 'SESSION_REVOKED') return Exception('SESSION_REVOKED');
        if (code == 'TOKEN_EXPIRED') return Exception('TOKEN_EXPIRED');
        if (code == 'USER_ID_MISSING') return Exception('USER_ID_MISSING');

        if (code == 'INVALID_ACCESS_TOKEN') {
          return Exception('INVALID_ACCESS_TOKEN');
        }

        if (code == 'INVALID_REFRESH_TOKEN') {
          return Exception('INVALID_REFRESH_TOKEN');
        }

        if (code == 'TOO_MANY_REQUESTS' || code == 'TOO_MANY_ATTEMPTS') {
          return Exception('LOGIN_PIN_RATE_LIMITED');
        }

        if (status == 400) return Exception('LOGIN_PIN_BAD_REQUEST');
        if (status == 401) {
          return Exception(code.isNotEmpty ? code : 'INVALID_PIN');
        }
        if (status == 403) return Exception('LOGIN_PIN_FORBIDDEN');
        if (status == 404) return Exception('LOGIN_PIN_NOT_FOUND');
        if (status == 423) return Exception('ACCOUNT_LOCKED');
        if (status == 429) return Exception('LOGIN_PIN_RATE_LIMITED');
      }

      return Exception(code.isNotEmpty ? code : '${context}_FAILED');
    }

    final msg = e.toString().toUpperCase();

    if (msg.contains('NO_INTERNET')) {
      return Exception('NO_INTERNET');
    }

    if (msg.contains('REQUEST_TIMEOUT')) {
      return Exception('REQUEST_TIMEOUT');
    }

    return Exception('${context}_FAILED');
  }

  static Future<Map<String, dynamic>> loginCheck({
    required String contact,
    Map<String, dynamic>? device,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      final stableDevice = device ?? await DeviceService.getDevicePayload();

      if (_debug) {
        // ignore: avoid_print
        print('[LOGIN_CHECK] raw=$contact -> norm=$normalized');
        // ignore: avoid_print
        print('[LOGIN_CHECK] device=$stableDevice');
      }

      final raw = await ApiClient.post(
        '/auth/login/check',
        body: {
          'contact': normalized,
          'device': stableDevice,
        },
        auth: false,
      );

      final data = _unwrap(raw);

      await _storage.write(key: 'user_contact', value: normalized);
      await _storage.write(
        key: 'device_type',
        value: stableDevice['type']?.toString(),
      );
      await _storage.write(
        key: 'device_fingerprint',
        value: stableDevice['fingerprint']?.toString(),
      );

      return data;
    } catch (e) {
      throw _mapApiError(e, context: 'LOGIN_CHECK');
    }
  }

  static Future<Map<String, dynamic>> verifySecurityAnswer({
    required String contact,
    required String answer,
    Map<String, dynamic>? device,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      final stableDevice = device ?? await DeviceService.getDevicePayload();

      if (_debug) {
        // ignore: avoid_print
        print('[VERIFY_SECURITY] contact(norm)=$normalized');
        // ignore: avoid_print
        print('[VERIFY_SECURITY] device=$stableDevice');
      }

      final raw = await ApiClient.post(
        '/auth/login/verify-security',
        body: {
          'contact': normalized,
          'answer': answer,
          'device': stableDevice,
        },
        auth: false,
      );

      final data = _unwrap(raw);

      await _storage.write(
        key: 'user_contact',
        value: normalized,
      );
      await _storage.write(
        key: 'device_type',
        value: stableDevice['type']?.toString(),
      );
      await _storage.write(
        key: 'device_fingerprint',
        value: stableDevice['fingerprint']?.toString(),
      );

      return data;
    } catch (e) {
      throw _mapApiError(e, context: 'VERIFY_SECURITY');
    }
  }

  static Future<Map<String, dynamic>> loginWithPin({
    required String contact,
    required String pin,
    Map<String, dynamic>? device,
  }) async {
    final normalized = _normalizeContact(contact);

    try {
      final stableDevice = device ?? await DeviceService.getDevicePayload();

      if (_debug) {
        // ignore: avoid_print
        print('[LOGIN_PIN] contact(norm)=$normalized');
        // ignore: avoid_print
        print('[LOGIN_PIN] device=$stableDevice');
      }

      final raw = await ApiClient.post(
        '/auth/login/verify-pin',
        body: {
          'contact': normalized,
          'pin': pin,
          'device': stableDevice,
        },
        auth: false,
      );

      final data = _unwrap(raw);

      final accessToken = _pickToken(data, 'access_token');
      final refreshToken = _pickToken(data, 'refresh_token');

      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('INVALID_ACCESS_TOKEN');
      }

      if (refreshToken == null || refreshToken.isEmpty) {
        throw Exception('INVALID_REFRESH_TOKEN');
      }

      final userId = _pickUserId(data);
      if (userId == null || userId.isEmpty) {
        throw Exception('USER_ID_MISSING');
      }

      final contactNormFromApi = _pickContactNormalized(data);
      final contactNormalized =
          (contactNormFromApi != null && contactNormFromApi.isNotEmpty)
              ? contactNormFromApi
              : normalized;

      await SessionStore.clearSession();

      await SessionStore.saveSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
        userId: userId,
        contactNormalized: contactNormalized,
      );

      await ApiClient.setTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      await _storage.write(key: 'user_contact', value: contactNormalized);
      await _storage.write(key: 'user_id', value: userId);

      await _storage.write(
        key: 'device_type',
        value: stableDevice['type']?.toString(),
      );
      await _storage.write(
        key: 'device_fingerprint',
        value: stableDevice['fingerprint']?.toString(),
      );

      return data;
    } catch (e) {
      final msg = e.toString().toUpperCase();

      if (msg.contains('USER_ID_MISSING') ||
          msg.contains('INVALID_ACCESS_TOKEN') ||
          msg.contains('INVALID_REFRESH_TOKEN')) {
        rethrow;
      }

      throw _mapApiError(e, context: 'LOGIN_PIN');
    }
  }
}
