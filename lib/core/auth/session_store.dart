import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStore {
  static const FlutterSecureStorage _s = FlutterSecureStorage();

  static const String kAccessToken = 'access_token';
  static const String kRefreshToken = 'refresh_token';
  static const String kUserId = 'user_id';
  static const String kContactNormalized = 'contact_normalized';

  static Future<String?> getAccessToken() => _s.read(key: kAccessToken);
  static Future<String?> getRefreshToken() => _s.read(key: kRefreshToken);
  static Future<String?> getUserId() => _s.read(key: kUserId);
  static Future<String?> getContactNormalized() =>
      _s.read(key: kContactNormalized);

  static Future<bool> hasValidToken() async {
    final t = await getAccessToken();
    return t != null && t.trim().isNotEmpty;
  }

  static Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String contactNormalized,
  }) async {
    final safeAccessToken = accessToken.trim();
    final safeRefreshToken = refreshToken.trim();
    final safeUserId = userId.trim();
    final safeContactNormalized = contactNormalized.trim();

    if (safeAccessToken.isEmpty) {
      throw Exception('SESSION_ACCESS_TOKEN_REQUIRED');
    }

    if (safeRefreshToken.isEmpty) {
      throw Exception('SESSION_REFRESH_TOKEN_REQUIRED');
    }

    if (safeUserId.isEmpty) {
      throw Exception('SESSION_USER_ID_REQUIRED');
    }

    if (safeContactNormalized.isEmpty) {
      throw Exception('SESSION_CONTACT_REQUIRED');
    }

    await _s.write(key: kAccessToken, value: safeAccessToken);
    await _s.write(key: kRefreshToken, value: safeRefreshToken);
    await _s.write(key: kUserId, value: safeUserId);
    await _s.write(key: kContactNormalized, value: safeContactNormalized);
  }

  static Future<void> rotateSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String contactNormalized,
  }) async {
    await clearSession();
    await saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
      contactNormalized: contactNormalized,
    );
  }

  static Future<void> clearSession() async {
    await _s.delete(key: kAccessToken);
    await _s.delete(key: kRefreshToken);
    await _s.delete(key: kUserId);
    await _s.delete(key: kContactNormalized);
  }

  static Future<void> clearAll() => clearSession();
}
