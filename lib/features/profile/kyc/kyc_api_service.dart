import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

class KycApiService {
  static Future<Map<String, dynamic>> getMyKyc() async {
    return ApiClient.get('/kyc/me');
  }

  static Future<Map<String, dynamic>> submitKyc({
    required String fullName,
    required String birthDate,
    required String nationality,
    required String address,
    required String docType,
    required String docNumber,
    required String docFrontPath,
    required String docBackPath,
    required String selfiePath,
  }) async {
    final token = await ApiClient.getAccessToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('SESSION_EXPIRED');
    }

    final frontFile = File(docFrontPath);
    final backFile = File(docBackPath);
    final selfieFile = File(selfiePath);

    if (!frontFile.existsSync()) {
      throw Exception('Document recto introuvable.');
    }
    if (!backFile.existsSync()) {
      throw Exception('Document verso introuvable.');
    }
    if (!selfieFile.existsSync()) {
      throw Exception('Selfie introuvable.');
    }

    _assertSupportedFile(frontFile.path);
    _assertSupportedFile(backFile.path);
    _assertSupportedFile(selfieFile.path);

    final uri = Uri.parse('${ApiClient.baseUrl}/kyc/submit');

    final request = http.MultipartRequest('POST', uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer ${token.trim()}'
      ..fields['full_name'] = fullName.trim()
      ..fields['birth_date'] = birthDate.trim()
      ..fields['nationality'] = nationality.trim()
      ..fields['address'] = address.trim()
      ..fields['doc_type'] = _normalizeDocType(docType)
      ..fields['doc_number'] = docNumber.trim();

    request.files.add(
      await http.MultipartFile.fromPath(
        'docFront',
        frontFile.path,
        contentType: _mediaTypeForPath(frontFile.path),
      ),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        'docBack',
        backFile.path,
        contentType: _mediaTypeForPath(backFile.path),
      ),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        'selfie',
        selfieFile.path,
        contentType: _mediaTypeForPath(selfieFile.path),
      ),
    );

    late http.StreamedResponse streamed;

    try {
      streamed = await request.send().timeout(ApiClient.timeout);
    } on SocketException {
      throw Exception('NO_INTERNET');
    } on HttpException {
      throw Exception('NO_INTERNET');
    } on FormatException {
      rethrow;
    } catch (_) {
      rethrow;
    }

    final response = await http.Response.fromStream(streamed);

    print('[KYC][SUBMIT][STATUS] ${response.statusCode}');
    print('[KYC][SUBMIT][BODY] ${response.body}');

    final decoded = _tryDecodeMap(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final code = _extractCode(decoded, response.statusCode);
      final message = _resolveFriendlyMessage(
        code: code,
        fallback: _extractMessage(decoded, response.statusCode),
      );

      print('[KYC][SUBMIT][ERROR_CODE] $code');
      print('[KYC][SUBMIT][ERROR_MESSAGE] $message');

      throw ApiException(
        statusCode: response.statusCode,
        code: code,
        message: message,
        details: decoded ?? response.body,
      );
    }

    if (decoded == null) {
      throw ApiException(
        statusCode: response.statusCode,
        code: 'INVALID_JSON',
        message: 'Réponse serveur invalide',
        details: response.body,
      );
    }

    if (decoded.containsKey('status')) {
      final status = (decoded['status'] ?? '').toString().trim().toUpperCase();

      if (status != 'OK') {
        final code = _extractCode(decoded, response.statusCode);
        final message = _resolveFriendlyMessage(
          code: code,
          fallback: _extractMessage(decoded, response.statusCode),
        );

        throw ApiException(
          statusCode: response.statusCode,
          code: code,
          message: message,
          details: decoded,
        );
      }

      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
    }

    return decoded;
  }

  static String _normalizeDocType(String value) {
    final raw = value.trim();
    final upper = raw.toUpperCase();

    switch (upper) {
      case 'CARTE D’IDENTITÉ BIOMÉTRIQUE':
      case "CARTE D'IDENTITÉ BIOMÉTRIQUE":
      case 'CARTE D IDENTITÉ BIOMÉTRIQUE':
      case 'CARTE D IDENTITE BIOMETRIQUE':
      case 'CARTE IDENTITE BIOMETRIQUE':
      case 'CIB':
        return 'CIB';
      case 'PASSEPORT':
      case 'PASSPORT':
        return 'PASSPORT';
      case 'PERMIS':
        return 'PERMIS';
      case 'CNI':
        return 'CNI';
      case 'CPI':
        return 'CPI';
      default:
        return upper;
    }
  }

  static void _assertSupportedFile(String path) {
    final lower = path.toLowerCase();

    final ok = lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');

    if (!ok) {
      throw Exception(
        'Type de fichier non supporté (jpeg/png/webp uniquement)',
      );
    }
  }

  static MediaType _mediaTypeForPath(String path) {
    final lower = path.toLowerCase();

    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    if (lower.endsWith('.png')) {
      return MediaType('image', 'png');
    }
    if (lower.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }

    throw Exception('Type de fichier non supporté (jpeg/png/webp uniquement)');
  }

  static String _resolveFriendlyMessage({
    required String code,
    required String fallback,
  }) {
    switch (code.trim().toUpperCase()) {
      case 'FILE_TOO_LARGE':
        return 'Fichier trop volumineux';
      case 'UNSUPPORTED_FILE_TYPE':
        return 'Type de fichier non supporté (jpeg/png/webp uniquement)';
      case 'KYC_ALREADY_PENDING':
        return 'Votre vérification KYC est déjà en cours de traitement.';
      case 'KYC_ALREADY_APPROVED':
        return 'Votre compte est déjà vérifié.';
      case 'MISSING_FIELD':
        return fallback.trim().isEmpty
            ? 'Certains champs KYC sont manquants.'
            : fallback;
      case 'INVALID_DOC_TYPE':
        return 'Type de document invalide.';
      case 'UPLOAD_FAILED':
        return 'Échec de l’envoi des fichiers KYC.';
      default:
        return fallback.trim().isEmpty ? code : fallback;
    }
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

  static String _extractCode(Map<String, dynamic>? decoded, int statusCode) {
    if (decoded == null) return 'HTTP_$statusCode';

    final code = decoded['code'];
    if (code is String && code.trim().isNotEmpty) {
      return code.trim();
    }

    final error = decoded['error'];
    if (error is Map) {
      final map = Map<String, dynamic>.from(error);
      final nestedCode = map['code'];
      if (nestedCode is String && nestedCode.trim().isNotEmpty) {
        return nestedCode.trim();
      }
    }

    final data = decoded['data'];
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final nestedCode = map['code'];
      if (nestedCode is String && nestedCode.trim().isNotEmpty) {
        return nestedCode.trim();
      }
    }

    return 'HTTP_$statusCode';
  }

  static String _extractMessage(Map<String, dynamic>? decoded, int statusCode) {
    if (decoded == null) return 'HTTP_ERROR_$statusCode';

    final message = decoded['message'] ?? decoded['error'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }

    final error = decoded['error'];
    if (error is Map) {
      final map = Map<String, dynamic>.from(error);
      final nestedMessage = map['message'] ?? map['error'];
      if (nestedMessage is String && nestedMessage.trim().isNotEmpty) {
        return nestedMessage.trim();
      }
    }

    final data = decoded['data'];
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final nestedMessage = map['message'] ?? map['error'];
      if (nestedMessage is String && nestedMessage.trim().isNotEmpty) {
        return nestedMessage.trim();
      }
    }

    return 'HTTP_ERROR_$statusCode';
  }
}
