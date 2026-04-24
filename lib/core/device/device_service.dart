import 'dart:io';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DeviceService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const _kDeviceFingerprint = 'device_fingerprint';
  static const _kDeviceType = 'device_type';

  static final Random _secureRandom = Random.secure();

  /* ===============================
     DEVICE TYPE
  ================================ */
  static String _inferType() {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return 'desktop';
    }
    return 'mobile';
  }

  static Future<String> getDeviceType() async {
    final existing = await _storage.read(key: _kDeviceType);

    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final type = _inferType();

    await _storage.write(
      key: _kDeviceType,
      value: type,
    );

    return type;
  }

  /* ===============================
     FINGERPRINT GENERATOR
     - stable
     - sécurisé
     - unique par installation
  ================================ */
  static String _generateSecureFingerprint() {
    final bytes = List<int>.generate(
      32,
      (_) => _secureRandom.nextInt(256),
    );

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    final platform = Platform.operatingSystem;

    return 'dp_${platform}_$hex';
  }

  /* ===============================
     GET OR CREATE FINGERPRINT
  ================================ */
  static Future<String> getOrCreateFingerprint() async {
    try {
      final existing = await _storage.read(
        key: _kDeviceFingerprint,
      );

      if (existing != null && existing.isNotEmpty) {
        return existing;
      }

      final fingerprint = _generateSecureFingerprint();

      await _storage.write(
        key: _kDeviceFingerprint,
        value: fingerprint,
      );

      return fingerprint;
    } catch (e) {
      // fallback critique (ne jamais retourner null)
      final fallback =
          'dp_${Platform.operatingSystem}_${DateTime.now().microsecondsSinceEpoch}';

      return fallback;
    }
  }

  /* ===============================
     DEVICE PAYLOAD (pour backend)
  ================================ */
  static Future<Map<String, dynamic>> getDevicePayload() async {
    final type = await getDeviceType();
    final fingerprint = await getOrCreateFingerprint();

    return {
      'type': type,
      'fingerprint': fingerprint,
    };
  }

  /* ===============================
     RESET DEVICE (DEV ONLY)
  ================================ */
  static Future<void> resetDevice() async {
    await _storage.delete(key: _kDeviceFingerprint);
    await _storage.delete(key: _kDeviceType);
  }
}
