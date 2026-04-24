import 'dart:convert';
import 'package:crypto/crypto.dart';

class PinHasher {
  /// 🔐 Hash SHA-256 du PIN
  /// Le PIN brut n'est jamais stocké
  static String hash(String pin) {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// 🛡️ Vérification (utile plus tard)
  static bool verify({
    required String pin,
    required String hashedPin,
  }) {
    return hash(pin) == hashedPin;
  }
}
