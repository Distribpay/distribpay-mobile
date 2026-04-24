import 'dart:async';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';

class UserApiService {
  static const Duration _cacheTtl = Duration(seconds: 25);

  static Map<String, dynamic>? _meCache;
  static DateTime? _lastFetchAt;
  static Future<Map<String, dynamic>>? _inFlightRequest;

  static Future<Map<String, dynamic>> fetchMe({
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();

    final hasFreshCache = _meCache != null &&
        _lastFetchAt != null &&
        now.difference(_lastFetchAt!) < _cacheTtl;

    if (!forceRefresh && hasFreshCache) {
      return Map<String, dynamic>.from(_meCache!);
    }

    if (!forceRefresh && _inFlightRequest != null) {
      return _inFlightRequest!;
    }

    final future = _fetchMeFromApi();
    _inFlightRequest = future;

    try {
      final data = await future;
      _meCache = Map<String, dynamic>.from(data);
      _lastFetchAt = DateTime.now();
      return Map<String, dynamic>.from(data);
    } catch (_) {
      clearCache();
      rethrow;
    } finally {
      _inFlightRequest = null;
    }
  }

  static Future<Map<String, dynamic>> _fetchMeFromApi() async {
    try {
      final raw = await ApiClient.get(
        '/auth/me',
        auth: true,
      );

      final data = _unwrapPayload(raw);

      await _persistUserData(data);

      return Map<String, dynamic>.from(data);
    } catch (_) {
      clearCache();
      rethrow;
    }
  }

  static Map<String, dynamic> _unwrapPayload(dynamic raw) {
    if (raw is! Map) {
      throw Exception('ME_PAYLOAD_INVALID');
    }

    final map = Map<String, dynamic>.from(raw);

    if (map['data'] is Map) {
      return Map<String, dynamic>.from(map['data'] as Map);
    }

    if (map['user'] is Map) {
      return Map<String, dynamic>.from(map['user'] as Map);
    }

    return map;
  }

  static Future<void> _persistUserData(Map<String, dynamic> data) async {
    final fullName = _pickTrimmed(data, [
          'full_name',
          'fullName',
          'display_name',
          'displayName',
          'name',
        ]) ??
        [
          data['first_name']?.toString().trim(),
          data['last_name']?.toString().trim(),
        ].where((e) => e != null && e.isNotEmpty).join(' ').trim();

    if (fullName.isNotEmpty) {
      await AutoLoginService.saveFullName(fullName);
    }

    final contact = _pickTrimmed(data, [
      'contact',
      'phone',
      'mobile',
    ]);

    if (contact != null) {
      await AutoLoginService.saveContact(contact);
    }

    final userId = _pickTrimmed(data, [
      'dp_id',
      'display_id',
      'public_id',
      'user_id',
      'userId',
      'id',
    ]);

    if (userId != null) {
      await AutoLoginService.saveUserId(userId);
    }

    final kycStatus = _pickTrimmed(data, [
      'kyc_status',
      'kycStatus',
    ]);

    await AutoLoginService.syncKycState(
      status: kycStatus,
      verified:
          data['is_kyc_approved'] == true || data['isKycApproved'] == true,
      restricted:
          data['kyc_restricted'] == true || data['kycRestricted'] == true,
    );

    final avatarUrl = _pickTrimmed(data, [
      'avatar_url',
      'avatarUrl',
      'photo',
      'profile_image_url',
    ]);

    if (avatarUrl != null) {
      await AutoLoginService.saveAvatarUrl(avatarUrl);
    } else {
      await AutoLoginService.clearAvatarUrl();
    }
  }

  static String? _pickTrimmed(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  static void clearCache() {
    _meCache = null;
    _lastFetchAt = null;
    _inFlightRequest = null;
  }
}
