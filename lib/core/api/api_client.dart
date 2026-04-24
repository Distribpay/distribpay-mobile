// lib/core/api/api_client.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_exception.dart';

class ApiClient {
  static const bool _isProduction = false;

  /// ✅ IP LAN uniquement pour téléphone réel sur le même réseau
  static const String _mobileDevHost = '10.52.63.151';

  static const int _port = 3000;

  /// Timeout un peu plus confortable pour debug local
  static const Duration timeout = Duration(seconds: 20);

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _refreshEndpoint = '/auth/refresh-token';

  static const String _kAccess = 'access_token';
  static const String _kRefresh = 'refresh_token';

  static Completer<String?>? _refreshCompleter;

  static String get baseUrl {
    if (_isProduction) {
      return 'https://api.distribpay.com';
    }

    /// ✅ Desktop local : toujours localhost
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      return 'http://127.0.0.1:$_port';
    }

    /// ✅ Android
    if (Platform.isAndroid) {
      /// Si tu bosses sur téléphone réel, utilise IP LAN
      return 'http://$_mobileDevHost:$_port';
    }

    /// ✅ iPhone physique ou simulateur
    if (Platform.isIOS) {
      return 'http://$_mobileDevHost:$_port';
    }

    return 'http://127.0.0.1:$_port';
  }

  static Future<void> setTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _kAccess, value: accessToken);
    await _storage.write(key: _kRefresh, value: refreshToken);
  }

  static Future<String?> getAccessToken() => _storage.read(key: _kAccess);

  static Future<String?> getRefreshToken() => _storage.read(key: _kRefresh);

  static Future<void> clearAuth() async {
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);

    await _storage.delete(key: 'token');
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'jwt');
  }

  static Map<String, String> _headers({
    String? token,
    Map<String, String>? extra,
  }) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (token != null && token.trim().isNotEmpty) {
      h['Authorization'] = 'Bearer ${token.trim()}';
    }

    if (extra != null && extra.isNotEmpty) {
      h.addAll(extra);
    }

    return h;
  }

  static Future<Map<String, dynamic>> get(
    String endpoint, {
    String? token,
    bool auth = true,
    Map<String, String>? headers,
  }) {
    return _requestWithAutoRefresh(
      method: 'GET',
      endpoint: endpoint,
      token: token,
      auth: auth,
      body: null,
      headers: headers,
    );
  }

  static Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    bool auth = true,
    Map<String, String>? headers,
  }) {
    return _requestWithAutoRefresh(
      method: 'POST',
      endpoint: endpoint,
      token: token,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  static Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    bool auth = true,
    Map<String, String>? headers,
  }) {
    return _requestWithAutoRefresh(
      method: 'PUT',
      endpoint: endpoint,
      token: token,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  static Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    bool auth = true,
    Map<String, String>? headers,
  }) {
    return _requestWithAutoRefresh(
      method: 'DELETE',
      endpoint: endpoint,
      token: token,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  static Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    bool auth = true,
    Map<String, String>? headers,
  }) {
    return _requestWithAutoRefresh(
      method: 'PATCH',
      endpoint: endpoint,
      token: token,
      auth: auth,
      body: body,
      headers: headers,
    );
  }

  static Future<Map<String, dynamic>> getGroupCycles(
    String groupId, {
    String? token,
  }) {
    return get('/groups/${groupId.trim().toUpperCase()}/cycles', token: token);
  }

  static Future<Map<String, dynamic>> createGroupCycle({
    required String groupId,
    required String beneficiaryUserId,
    required String closeAt,
    String? token,
  }) {
    return post(
      '/groups/${groupId.trim().toUpperCase()}/cycles',
      token: token,
      body: {
        'beneficiaryUserId': beneficiaryUserId,
        'closeAt': closeAt,
      },
    );
  }

  static Future<Map<String, dynamic>> releaseGroupCycle({
    required String cycleId,
    String? token,
  }) {
    return post(
      '/groups/cycles/${cycleId.trim().toUpperCase()}/release',
      token: token,
    );
  }

  static Future<Map<String, dynamic>> getCycleContributions({
    required String groupId,
    required String cycleId,
    String? token,
  }) {
    return get(
      '/groups/${groupId.trim().toUpperCase()}/cycles/${cycleId.trim().toUpperCase()}/contributions',
      token: token,
    );
  }

  static Future<Map<String, dynamic>> declareGroupContribution({
    required String groupId,
    required String cycleId,
    required int amount,
    required String channel,
    String? transactionReference,
    String? token,
  }) {
    return post(
      '/groups/${groupId.trim().toUpperCase()}/cycles/${cycleId.trim().toUpperCase()}/contributions',
      token: token,
      body: {
        'amount': amount,
        'channel': channel.trim().toUpperCase(),
        if (transactionReference != null &&
            transactionReference.trim().isNotEmpty)
          'transactionReference': transactionReference.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> confirmGroupContribution({
    required String contributionId,
    String? token,
  }) {
    return post(
      '/groups/contributions/${contributionId.trim().toUpperCase()}/confirm',
      token: token,
    );
  }

  static Future<Map<String, dynamic>> rejectGroupContribution({
    required String contributionId,
    required String reason,
    String? token,
  }) {
    return post(
      '/groups/contributions/${contributionId.trim().toUpperCase()}/reject',
      token: token,
      body: {
        'reason': reason.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> cancelGroupContribution({
    required String contributionId,
    String? reason,
    String? token,
  }) {
    return post(
      '/groups/contributions/${contributionId.trim().toUpperCase()}/cancel',
      token: token,
      body: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> createGroupAdvance({
    required String groupId,
    required String cycleId,
    required String beneficiaryUserId,
    required int amount,
    required String releaseMethod,
    required String releaseTarget,
    String? notes,
    String? token,
  }) {
    return post(
      '/group-advances',
      token: token,
      body: {
        'groupId': groupId.trim().toUpperCase(),
        'cycleId': cycleId.trim().toUpperCase(),
        'beneficiaryUserId': beneficiaryUserId,
        'amount': amount,
        'releaseMethod': releaseMethod.trim().toUpperCase(),
        'releaseTarget': releaseTarget.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> verifyGroupAdvanceCode({
    required String advanceId,
    required String code,
    String? token,
  }) {
    return post(
      '/group-advances/${advanceId.trim().toUpperCase()}/verify-code',
      token: token,
      body: {
        'code': code.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> resendGroupAdvanceCode({
    required String advanceId,
    String? token,
  }) {
    return post(
      '/group-advances/${advanceId.trim().toUpperCase()}/resend-code',
      token: token,
    );
  }

  static Future<Map<String, dynamic>> rejectGroupAdvance({
    required String advanceId,
    String? reason,
    String? token,
  }) {
    return post(
      '/group-advances/${advanceId.trim().toUpperCase()}/reject',
      token: token,
      body: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> releaseGroupAdvance({
    required String advanceId,
    String? token,
  }) {
    return post(
      '/group-advances/${advanceId.trim().toUpperCase()}/release',
      token: token,
    );
  }

  static Future<Map<String, dynamic>> getGroupAdvances(
    String groupId, {
    String? status,
    String? token,
  }) {
    final gid = groupId.trim().toUpperCase();
    final st = status?.trim().toUpperCase();

    final endpoint = (st != null && st.isNotEmpty)
        ? '/group-advances/group/$gid?status=$st'
        : '/group-advances/group/$gid';

    return get(endpoint, token: token);
  }

  static Future<Map<String, dynamic>> getOneGroupAdvance(
    String advanceId, {
    String? token,
  }) {
    return get(
      '/group-advances/${advanceId.trim().toUpperCase()}',
      token: token,
    );
  }

  static Future<Map<String, dynamic>> _requestWithAutoRefresh({
    required String method,
    required String endpoint,
    required String? token,
    required bool auth,
    required Map<String, dynamic>? body,
    required Map<String, String>? headers,
  }) async {
    final passedToken = token?.trim();
    final storedToken = auth ? await getAccessToken() : null;
    final effectiveToken = auth
        ? ((passedToken != null && passedToken.isNotEmpty)
            ? passedToken
            : storedToken)
        : passedToken;

    try {
      return await _requestOnce(
        method: method,
        endpoint: endpoint,
        token: effectiveToken,
        body: body,
        headers: headers,
      );
    } on ApiException catch (e) {
      final isRefreshCall = endpoint == _refreshEndpoint;

      if (e.statusCode == 401 && _isRefreshTokenProblem(e.code ?? '')) {
        await clearAuth();
        throw Exception('SESSION_EXPIRED');
      }

      final shouldRefresh = auth &&
          !isRefreshCall &&
          e.statusCode == 401 &&
          _isAccessTokenProblem(e.code ?? '');

      if (!_isProduction) {
        print(
          '[AUTH][401] endpoint=$endpoint code=${e.code} message=${e.message}',
        );
        print(
          '[AUTH][401] shouldRefresh=$shouldRefresh isRefreshCall=$isRefreshCall auth=$auth',
        );
      }

      if (!shouldRefresh) rethrow;

      final newToken = await _refreshAccessTokenSingleFlight();
      if (newToken == null || newToken.isEmpty) {
        await clearAuth();
        throw Exception('SESSION_EXPIRED');
      }

      return _requestOnce(
        method: method,
        endpoint: endpoint,
        token: newToken,
        body: body,
        headers: headers,
      );
    }
  }

  static bool _isAccessTokenProblem(String code) {
    final c = code.trim().toUpperCase();

    const set = {
      'UNAUTHENTICATED',
      'TOKEN_EXPIRED',
      'ACCESS_TOKEN_EXPIRED',
      'JWT_EXPIRED',
      'JWT_EXPIRED_TOKEN',
      'TOKEN_INVALID',
      'INVALID_TOKEN',
      'UNAUTHORIZED',
      'AUTH_REQUIRED',
      'AUTH_INVALID',
      'INVALID_AUTH',
      'INVALID_AUTH_TOKEN',
      'INVALID_ACCESS_TOKEN',
      'ACCESS_TOKEN_INVALID',
    };

    if (set.contains(c)) return true;
    if (c.contains('EXPIRED') && c.contains('TOKEN')) return true;
    if (c.contains('INVALID') && c.contains('TOKEN')) return true;

    return false;
  }

  static bool _isRefreshTokenProblem(String code) {
    final c = code.trim().toUpperCase();

    const set = {
      'REFRESH_TOKEN_EXPIRED',
      'INVALID_REFRESH_TOKEN',
      'SESSION_INVALID',
      'REFRESH_TOKEN_REUSE',
      'UNAUTHENTICATED',
    };

    return set.contains(c);
  }

  static Future<Map<String, dynamic>> _requestOnce({
    required String method,
    required String endpoint,
    required String? token,
    required Map<String, dynamic>? body,
    required Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    if (!_isProduction) {
      print('[API][$method] $uri');
      print('[API][BASE_URL] $baseUrl');

      final t = token?.trim() ?? '';
      if (t.isNotEmpty) {
        final tail = t.length <= 8 ? t : t.substring(t.length - 8);
        print('[API][AUTH] Bearer **$tail');
      } else {
        print('[API][AUTH] (none)');
      }

      if (headers != null && headers.isNotEmpty) {
        print('[API][HEADERS+] $headers');
      }
      if (body != null) {
        print('[API][BODY] $body');
      }
    }

    try {
      late http.Response res;
      final effectiveHeaders = _headers(token: token, extra: headers);

      switch (method) {
        case 'GET':
          res = await http.get(uri, headers: effectiveHeaders).timeout(timeout);
          break;
        case 'POST':
          res = await http
              .post(
                uri,
                headers: effectiveHeaders,
                body: jsonEncode(body ?? <String, dynamic>{}),
              )
              .timeout(timeout);
          break;
        case 'PUT':
          res = await http
              .put(
                uri,
                headers: effectiveHeaders,
                body: jsonEncode(body ?? <String, dynamic>{}),
              )
              .timeout(timeout);
          break;
        case 'PATCH':
          res = await http
              .patch(
                uri,
                headers: effectiveHeaders,
                body: jsonEncode(body ?? <String, dynamic>{}),
              )
              .timeout(timeout);
          break;
        case 'DELETE':
          res = await http
              .delete(
                uri,
                headers: effectiveHeaders,
                body: jsonEncode(body ?? <String, dynamic>{}),
              )
              .timeout(timeout);
          break;
        default:
          throw Exception('UNSUPPORTED_METHOD');
      }

      return _handleResponse(res);
    } on SocketException catch (e) {
      if (!_isProduction) {
        print('[API][SOCKET_EXCEPTION] $e');
      }
      throw Exception('NO_INTERNET');
    } on TimeoutException {
      if (!_isProduction) {
        print('[API][TIMEOUT] endpoint=$endpoint url=$uri');
      }
      throw Exception('REQUEST_TIMEOUT');
    }
  }

  static Future<String?> _refreshAccessTokenSingleFlight() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<String?>();

    try {
      final t = await _refreshAccessTokenRaw();
      _refreshCompleter!.complete(t);
      return t;
    } catch (_) {
      if (!_refreshCompleter!.isCompleted) {
        _refreshCompleter!.complete(null);
      }
      rethrow;
    } finally {
      _refreshCompleter = null;
    }
  }

  static Future<String?> _refreshAccessTokenRaw() async {
    final refresh = await _storage.read(key: _kRefresh);
    if (refresh == null || refresh.trim().isEmpty) return null;

    final uri = Uri.parse('$baseUrl$_refreshEndpoint');

    if (!_isProduction) {
      print('[AUTH][REFRESH] POST $uri');
    }

    final res = await http
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({
            'refreshToken': refresh.trim(),
            'refresh_token': refresh.trim(),
          }),
        )
        .timeout(timeout);

    if (!_isProduction) {
      print('[AUTH][REFRESH][STATUS] ${res.statusCode}');
      print('[AUTH][REFRESH][RESPONSE] ${res.body}');
    }

    final decoded = _tryDecodeMap(res.body);
    if (decoded == null) return null;

    if (res.statusCode == 401) {
      final err = _extractError(decoded, res.statusCode);

      if (_isRefreshTokenProblem(err.$1)) {
        await clearAuth();
        throw Exception('SESSION_EXPIRED');
      }

      return null;
    }

    if (res.statusCode < 200 || res.statusCode >= 300) return null;

    Map<String, dynamic> bag = decoded;
    if (decoded.containsKey('status')) {
      final status = (decoded['status'] ?? 'ERROR').toString();
      if (status != 'OK') return null;

      final data = decoded['data'];
      if (data is Map<String, dynamic>) bag = data;
      if (data is Map) bag = Map<String, dynamic>.from(data);
    }

    String? pick(List<String> keys) {
      for (final k in keys) {
        final v = bag[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return null;
    }

    final access =
        pick(['accessToken', 'access_token', 'token', 'access']) ?? '';
    final refresh2 = pick(['refreshToken', 'refresh_token', 'refresh']) ?? '';

    if (access.trim().isNotEmpty) {
      await _storage.write(key: _kAccess, value: access.trim());
      if (refresh2.trim().isNotEmpty) {
        await _storage.write(key: _kRefresh, value: refresh2.trim());
      }
      return access.trim();
    }

    return null;
  }

  static Map<String, dynamic> _handleResponse(http.Response res) {
    if (!_isProduction) {
      print('[API][STATUS] ${res.statusCode}');
      print('[API][RESPONSE] ${res.body}');
    }

    final decoded = _tryDecodeMap(res.body);
    final is2xx = res.statusCode >= 200 && res.statusCode < 300;

    if (decoded == null) {
      if (!is2xx) {
        final raw = res.body.trim();

        throw ApiException(
          statusCode: res.statusCode,
          code: res.statusCode == 429
              ? 'TOO_MANY_REQUESTS'
              : 'HTTP_${res.statusCode}',
          message: raw.isNotEmpty
              ? raw
              : (res.statusCode == 429
                  ? 'Trop de requêtes, réessaie dans un instant.'
                  : 'Erreur serveur'),
          details: raw,
        );
      }

      throw ApiException(
        statusCode: res.statusCode,
        code: 'INVALID_JSON',
        message: 'Réponse serveur invalide',
        details: res.body,
      );
    }

    if (!is2xx) {
      final err = _extractError(decoded, res.statusCode);
      throw ApiException(
        statusCode: res.statusCode,
        code: err.$1,
        message: err.$2,
        details: decoded,
      );
    }

    if (decoded.containsKey('status')) {
      final status = (decoded['status'] ?? 'ERROR').toString();
      if (status != 'OK') {
        final err = _extractError(decoded, res.statusCode);
        throw ApiException(
          statusCode: res.statusCode,
          code: err.$1,
          message: err.$2,
          details: decoded,
        );
      }

      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);

      return decoded;
    }

    return decoded;
  }

  static Map<String, dynamic>? _tryDecodeMap(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final v = jsonDecode(body);
      if (v is Map<String, dynamic>) return v;
      if (v is Map) return Map<String, dynamic>.from(v);
    } catch (_) {}
    return null;
  }

  static (String, String) _extractError(
    Map<String, dynamic> decoded,
    int statusCode,
  ) {
    final topCode = decoded['code'];
    final topMsg = decoded['message'] ?? decoded['error'];

    if (topCode is String && topCode.trim().isNotEmpty) {
      return (
        topCode.trim(),
        (topMsg ?? _defaultHttpMessage(statusCode)).toString(),
      );
    }

    final err = decoded['error'];
    if (err is Map<String, dynamic>) {
      final c = err['code'];
      final m = err['message'] ?? err['error'];
      if (c is String && c.trim().isNotEmpty) {
        return (
          c.trim(),
          (m ?? _defaultHttpMessage(statusCode)).toString(),
        );
      }
    } else if (err is Map) {
      final m = Map<String, dynamic>.from(err);
      final c = m['code'];
      final msg = m['message'] ?? m['error'];
      if (c is String && c.trim().isNotEmpty) {
        return (
          c.trim(),
          (msg ?? _defaultHttpMessage(statusCode)).toString(),
        );
      }
    }

    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      final c = data['code'];
      final m = data['message'] ?? data['error'];
      if (c is String && c.trim().isNotEmpty) {
        return (
          c.trim(),
          (m ?? _defaultHttpMessage(statusCode)).toString(),
        );
      }
    } else if (data is Map) {
      final m = Map<String, dynamic>.from(data);
      final c = m['code'];
      final msg = m['message'] ?? m['error'];
      if (c is String && c.trim().isNotEmpty) {
        return (
          c.trim(),
          (msg ?? _defaultHttpMessage(statusCode)).toString(),
        );
      }
    }

    if (statusCode == 429) {
      return ('TOO_MANY_REQUESTS', _defaultHttpMessage(statusCode));
    }

    return ('HTTP_$statusCode', _defaultHttpMessage(statusCode));
  }

  static String _defaultHttpMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Requête invalide.';
      case 401:
        return 'Session expirée ou accès non autorisé.';
      case 403:
        return 'Accès refusé.';
      case 404:
        return 'Ressource introuvable.';
      case 409:
        return 'Conflit détecté.';
      case 422:
        return 'Données invalides.';
      case 429:
        return 'Trop de requêtes, réessaie dans un instant.';
      case 500:
        return 'Erreur serveur.';
      case 502:
      case 503:
      case 504:
        return 'Service temporairement indisponible.';
      default:
        return 'Erreur serveur';
    }
  }
}
