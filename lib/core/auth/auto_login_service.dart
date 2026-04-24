// lib/core/auth/auto_login_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AutoLoginService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';

  static const String _contactKey = 'user_contact';
  static const String _fullNameKey = 'user_full_name';
  static const String _userIdKey = 'user_id';
  static const String _avatarUrlKey = 'user_avatar_url';

  static const String _deviceRecognizedKey = 'device_recognized';
  static const String _deviceTypeKey = 'device_type';
  static const String _deviceFingerprintKey = 'device_fingerprint';

  static const String _kycVerifiedKey = 'kyc_verified';
  static const String _kycStatusKey = 'kyc_status';
  static const String _kycRestrictedKey = 'kyc_restricted';

  static const List<String> _sessionKeys = [
    _accessTokenKey,
    _refreshTokenKey,
    _contactKey,
    _fullNameKey,
    _userIdKey,
    _avatarUrlKey,
    _deviceRecognizedKey,
    _deviceTypeKey,
    _deviceFingerprintKey,
    _kycVerifiedKey,
    _kycStatusKey,
    _kycRestrictedKey,
  ];

  static String _clean(String? value) {
    return (value ?? '').trim();
  }

  static String _normalizeKycStatus(String? status) {
    final s = _clean(status).toLowerCase();

    switch (s) {
      case 'approved':
      case 'pending':
      case 'rejected':
      case 'none':
        return s;
      default:
        return 'none';
    }
  }

  static bool _deriveKycVerified({
    String? status,
    bool? verified,
  }) {
    if (verified == true) return true;
    return _normalizeKycStatus(status) == 'approved';
  }

  static Future<void> saveAccessToken(String token) async {
    final value = _clean(token);
    if (value.isEmpty) {
      await _storage.delete(key: _accessTokenKey);
      return;
    }
    await _storage.write(key: _accessTokenKey, value: value);
  }

  static Future<void> saveToken(String token) async => saveAccessToken(token);

  static Future<String?> getAccessToken() async {
    final token = _clean(await _storage.read(key: _accessTokenKey));
    return token.isEmpty ? null : token;
  }

  static Future<String?> getToken() async => getAccessToken();

  static Future<void> saveRefreshToken(String token) async {
    final value = _clean(token);
    if (value.isEmpty) {
      await _storage.delete(key: _refreshTokenKey);
      return;
    }
    await _storage.write(key: _refreshTokenKey, value: value);
  }

  static Future<String?> getRefreshToken() async {
    final token = _clean(await _storage.read(key: _refreshTokenKey));
    return token.isEmpty ? null : token;
  }

  static Future<void> saveContact(String contact) async {
    final value = _clean(contact);
    if (value.isEmpty) {
      await _storage.delete(key: _contactKey);
      return;
    }
    await _storage.write(key: _contactKey, value: value);
  }

  static Future<String?> getSavedContact() async {
    final contact = _clean(await _storage.read(key: _contactKey));
    return contact.isEmpty ? null : contact;
  }

  static Future<void> saveFullName(String name) async {
    final value = _clean(name);
    if (value.isEmpty) {
      await _storage.delete(key: _fullNameKey);
      return;
    }
    await _storage.write(key: _fullNameKey, value: value);
  }

  static Future<String?> getFullName() async {
    final name = _clean(await _storage.read(key: _fullNameKey));
    return name.isEmpty ? null : name;
  }

  static Future<void> saveUserId(String userId) async {
    final value = _clean(userId);
    if (value.isEmpty) {
      await _storage.delete(key: _userIdKey);
      return;
    }
    await _storage.write(key: _userIdKey, value: value);
  }

  static Future<String?> getUserId() async {
    final id = _clean(await _storage.read(key: _userIdKey));
    return id.isEmpty ? null : id;
  }

  static Future<void> saveAvatarUrl(String avatarUrl) async {
    final value = _clean(avatarUrl);
    if (value.isEmpty) {
      await _storage.delete(key: _avatarUrlKey);
      return;
    }
    await _storage.write(key: _avatarUrlKey, value: value);
  }

  static Future<String?> getAvatarUrl() async {
    final value = _clean(await _storage.read(key: _avatarUrlKey));
    return value.isEmpty ? null : value;
  }

  static Future<void> clearAvatarUrl() async {
    await _storage.delete(key: _avatarUrlKey);
  }

  static Future<void> setDeviceRecognized(bool recognized) async {
    await _storage.write(
      key: _deviceRecognizedKey,
      value: recognized ? 'true' : 'false',
    );
  }

  static Future<bool> isDeviceRecognized() async {
    final value = _clean(await _storage.read(key: _deviceRecognizedKey));
    return value == 'true';
  }

  static Future<void> saveDeviceMeta({
    String? type,
    String? fingerprint,
  }) async {
    final cleanType = _clean(type);
    final cleanFingerprint = _clean(fingerprint);

    if (cleanType.isNotEmpty) {
      await _storage.write(key: _deviceTypeKey, value: cleanType);
    } else {
      await _storage.delete(key: _deviceTypeKey);
    }

    if (cleanFingerprint.isNotEmpty) {
      await _storage.write(
        key: _deviceFingerprintKey,
        value: cleanFingerprint,
      );
    } else {
      await _storage.delete(key: _deviceFingerprintKey);
    }
  }

  static Future<String?> getDeviceFingerprint() async {
    final v = _clean(await _storage.read(key: _deviceFingerprintKey));
    return v.isEmpty ? null : v;
  }

  static Future<String?> getDeviceType() async {
    final v = _clean(await _storage.read(key: _deviceTypeKey));
    return v.isEmpty ? null : v;
  }

  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null;
  }

  static Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required String contact,
    required String fullName,
    String? userId,
    String? avatarUrl,
    bool? deviceRecognized,
    String? deviceType,
    String? deviceFingerprint,
    String? kycStatus,
    bool? kycVerified,
    bool? kycRestricted,
  }) async {
    await saveAccessToken(accessToken);

    final cleanRefresh = _clean(refreshToken);
    if (cleanRefresh.isNotEmpty) {
      await saveRefreshToken(cleanRefresh);
    } else {
      await _storage.delete(key: _refreshTokenKey);
    }

    await saveContact(contact);
    await saveFullName(fullName);

    final cleanUserId = _clean(userId);
    if (cleanUserId.isNotEmpty) {
      await saveUserId(cleanUserId);
    } else {
      await _storage.delete(key: _userIdKey);
    }

    final cleanAvatarUrl = _clean(avatarUrl);
    if (cleanAvatarUrl.isNotEmpty) {
      await saveAvatarUrl(cleanAvatarUrl);
    } else {
      await _storage.delete(key: _avatarUrlKey);
    }

    await setDeviceRecognized(deviceRecognized ?? true);

    await saveDeviceMeta(
      type: deviceType,
      fingerprint: deviceFingerprint,
    );

    final normalizedStatus = _normalizeKycStatus(kycStatus);
    final resolvedVerified = _deriveKycVerified(
      status: normalizedStatus,
      verified: kycVerified,
    );

    await _storage.write(key: _kycStatusKey, value: normalizedStatus);
    await _storage.write(
      key: _kycVerifiedKey,
      value: resolvedVerified ? 'true' : 'false',
    );

    await setKycRestricted(kycRestricted ?? false);
  }

  static Future<void> saveSessionCompat({
    required String token,
    String? refreshToken,
    required String contact,
    required String fullName,
  }) async {
    await saveSession(
      accessToken: token,
      refreshToken: refreshToken,
      contact: contact,
      fullName: fullName,
    );
  }

  static Future<void> syncKycState({
    String? status,
    bool? verified,
    bool? restricted,
  }) async {
    final normalizedStatus = _normalizeKycStatus(status);
    final resolvedVerified = _deriveKycVerified(
      status: normalizedStatus,
      verified: verified,
    );

    await _storage.write(key: _kycStatusKey, value: normalizedStatus);
    await _storage.write(
      key: _kycVerifiedKey,
      value: resolvedVerified ? 'true' : 'false',
    );

    await setKycRestricted(restricted ?? false);
  }

  static Future<void> syncFromMeData(Map<String, dynamic> data) async {
    final rawStatus = data['kyc_status']?.toString();
    final rawApproved = data['is_kyc_approved'];
    final rawRestricted = data['kyc_restricted'];

    await syncKycState(
      status: rawStatus,
      verified: rawApproved == true,
      restricted: rawRestricted == true,
    );

    final avatarUrl = _clean(
      (data['avatar_url'] ??
              data['avatarUrl'] ??
              data['photo'] ??
              data['profile_image_url'])
          ?.toString(),
    );

    if (avatarUrl.isNotEmpty) {
      await saveAvatarUrl(avatarUrl);
    } else {
      await clearAvatarUrl();
    }

    final contact = _clean(data['contact']?.toString());
    if (contact.isNotEmpty) {
      await saveContact(contact);
    }

    final fullName = _clean(
      (data['full_name'] ?? data['display_name'] ?? data['name'])?.toString(),
    );
    if (fullName.isNotEmpty) {
      await saveFullName(fullName);
    }

    final userId = _clean(
      (data['dp_id'] ??
              data['display_id'] ??
              data['public_id'] ??
              data['user_id'] ??
              data['userId'] ??
              data['id'])
          ?.toString(),
    );
    if (userId.isNotEmpty) {
      await saveUserId(userId);
    }
  }

  static Future<void> setKycStatus(String status) async {
    final s = _normalizeKycStatus(status);
    await _storage.write(key: _kycStatusKey, value: s);
    await _storage.write(
      key: _kycVerifiedKey,
      value: s == 'approved' ? 'true' : 'false',
    );
  }

  static Future<String> getKycStatus() async {
    final v = await _storage.read(key: _kycStatusKey);
    return _normalizeKycStatus(v);
  }

  static Future<void> setKycVerified(bool verified) async {
    await _storage.write(
      key: _kycVerifiedKey,
      value: verified ? 'true' : 'false',
    );

    if (verified) {
      await _storage.write(key: _kycStatusKey, value: 'approved');
    } else {
      final current = await getKycStatus();
      if (current == 'approved') {
        await _storage.write(key: _kycStatusKey, value: 'none');
      }
    }
  }

  static Future<bool> isKycVerified() async {
    final v = _clean(await _storage.read(key: _kycVerifiedKey));
    return v == 'true';
  }

  static Future<bool> isKycApproved() async {
    final status = await getKycStatus();
    if (status == 'approved') return true;
    return isKycVerified();
  }

  static Future<bool> isKycPending() async {
    final status = await getKycStatus();
    return status == 'pending';
  }

  static Future<bool> isKycRejected() async {
    final status = await getKycStatus();
    return status == 'rejected';
  }

  static Future<void> setKycRestricted(bool restricted) async {
    await _storage.write(
      key: _kycRestrictedKey,
      value: restricted ? 'true' : 'false',
    );
  }

  static Future<bool> isKycRestricted() async {
    final v = _clean(await _storage.read(key: _kycRestrictedKey));
    return v == 'true';
  }

  static Future<void> logout() async {
    await logoutCurrentUser(keepPrefill: false);
  }

  static Future<void> clearSession() async {
    for (final k in _sessionKeys) {
      await _storage.delete(key: k);
    }
  }

  static Future<void> logoutCurrentUser({bool keepPrefill = true}) async {
    String? lastContact;

    if (keepPrefill) {
      lastContact = await getSavedContact();
    }

    await clearSession();

    if (keepPrefill && lastContact != null && lastContact.trim().isNotEmpty) {
      await saveContact(lastContact.trim());
      await setDeviceRecognized(false);
    }
  }

  static Future<void> hardResetAll() async {
    await _storage.deleteAll();
  }
}
