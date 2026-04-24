// lib/core/auth/logout_service.dart
import 'package:flutter/material.dart';

import 'auto_login_service.dart';
import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/features/auth/login/login_screen.dart';

class LogoutService {
  const LogoutService._();

  // ✅ évite doubles logout / doubles navigations
  static bool _isLoggingOut = false;

  /// ─────────────────────────────
  /// LOGOUT COMPLET (avec navigation)
  /// - Purge session utilisateur actuelle
  /// - Option: conserver le contact pré-rempli sur Login
  /// - Reset stack navigation (root)
  /// ─────────────────────────────
  static Future<void> logout(
    BuildContext context, {
    bool keepPrefill = true,
  }) async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      // ✅ Ferme le clavier, évite des états UI chelous pendant le reset
      FocusManager.instance.primaryFocus?.unfocus();

      // ✅ 1) Purge auto-login / user cache
      try {
        await AutoLoginService.logoutCurrentUser(keepPrefill: keepPrefill);
      } catch (e) {
        // ignore: avoid_print
        debugPrint('[LogoutService][logout] AutoLoginService error: $e');
      }

      // ✅ 2) Purge tokens ApiClient (sécurité: même si AutoLoginService oublie)
      try {
        await ApiClient.clearAuth();
      } catch (e) {
        // ignore: avoid_print
        debugPrint('[LogoutService][logout] ApiClient.clearAuth error: $e');
      }

      if (!context.mounted) return;

      // ✅ 3) Reset navigation (root) vers Login
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } finally {
      _isLoggingOut = false;
    }
  }

  /// ─────────────────────────────
  /// LOGOUT SILENCIEUX (sans navigation)
  /// Utile quand API renvoie 401 / token invalid
  /// ─────────────────────────────
  static Future<void> silentLogout({bool keepPrefill = true}) async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      try {
        await AutoLoginService.logoutCurrentUser(keepPrefill: keepPrefill);
      } catch (e) {
        // ignore: avoid_print
        debugPrint('[LogoutService][silentLogout] AutoLoginService error: $e');
      }

      try {
        await ApiClient.clearAuth();
      } catch (e) {
        // ignore: avoid_print
        debugPrint(
            '[LogoutService][silentLogout] ApiClient.clearAuth error: $e');
      }
    } finally {
      _isLoggingOut = false;
    }
  }

  /// ─────────────────────────────
  /// HARD RESET (optionnel)
  /// Pour debug/dev: purge TOUT (secure storage)
  /// ⚠️ à utiliser seulement si tu veux vraiment tout effacer.
  /// ─────────────────────────────
  static Future<void> hardReset(BuildContext context) async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      FocusManager.instance.primaryFocus?.unfocus();

      try {
        await AutoLoginService.hardResetAll();
      } catch (e) {
        // ignore: avoid_print
        debugPrint('[LogoutService][hardReset] AutoLoginService error: $e');
      }

      // ✅ sécurité: purge tokens aussi
      try {
        await ApiClient.clearAuth();
      } catch (e) {
        // ignore: avoid_print
        debugPrint('[LogoutService][hardReset] ApiClient.clearAuth error: $e');
      }

      if (!context.mounted) return;

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } finally {
      _isLoggingOut = false;
    }
  }
}
