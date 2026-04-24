import 'package:distribpay/core/api/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:distribpay/core/api/api_exception.dart';

class DeviceApiService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const bool _debug = true;

  static const String _devicesEndpoint = '/devices';

  static Future<String> _requireToken() async {
    final token = await _storage.read(key: 'access_token');

    if (token == null || token.isEmpty) {
      throw Exception('UNAUTHENTICATED');
    }

    return token;
  }

  static Exception _mapApiError(Object e, {required String context}) {
    if (e is ApiException) {
      final code = (e.code ?? '').trim();
      return Exception(code.isNotEmpty ? code : '${context}_FAILED');
    }

    final msg = e.toString();

    if (msg.contains('NO_INTERNET')) {
      return Exception('NO_INTERNET');
    }

    if (msg.contains('REQUEST_TIMEOUT')) {
      return Exception('REQUEST_TIMEOUT');
    }

    if (msg.contains('UNAUTHENTICATED')) {
      return Exception('UNAUTHENTICATED');
    }

    if (msg.contains('SESSION_EXPIRED')) {
      return Exception('SESSION_EXPIRED');
    }

    return Exception('${context}_FAILED');
  }

  static Future<void> registerDevice({
    required String deviceId,
    required String platform,
    required String pushToken,
    String pushProvider = 'FCM',
  }) async {
    try {
      final token = await _requireToken();

      final body = <String, dynamic>{
        'deviceId': deviceId.trim(),
        'platform': platform.trim().toUpperCase(),
        'pushToken': pushToken.trim(),
        'pushProvider': pushProvider.trim().toUpperCase(),
      };

      if (_debug) {
        print('[DEVICE_REGISTER] POST $_devicesEndpoint/register');
        print('[DEVICE_REGISTER][BODY] {'
            'deviceId: ${body['deviceId']}, '
            'platform: ${body['platform']}, '
            'pushProvider: ${body['pushProvider']}, '
            'pushToken: ****'
            '}');
      }

      await ApiClient.post(
        '$_devicesEndpoint/register',
        token: token,
        body: body,
      );
    } catch (e) {
      throw _mapApiError(e, context: 'DEVICE_REGISTER');
    }
  }

  static Future<void> revokeDevice({
    required String deviceId,
  }) async {
    try {
      final token = await _requireToken();

      await ApiClient.put(
        '$_devicesEndpoint/revoke',
        token: token,
        body: {
          'deviceId': deviceId.trim(),
        },
      );
    } catch (e) {
      throw _mapApiError(e, context: 'DEVICE_REVOKE');
    }
  }

  static Future<void> touchDevice({
    required String deviceId,
  }) async {
    try {
      final token = await _requireToken();

      await ApiClient.put(
        '$_devicesEndpoint/touch',
        token: token,
        body: {
          'deviceId': deviceId.trim(),
        },
      );
    } catch (e) {
      throw _mapApiError(e, context: 'DEVICE_TOUCH');
    }
  }
}
