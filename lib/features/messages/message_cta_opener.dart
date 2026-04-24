import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:distribpay/features/funds/vault_screen.dart';

class MessageCtaOpener {
  static Future<void> open(
    BuildContext context, {
    required String? ctaType,
    required String? ctaAction,
  }) async {
    final type = (ctaType ?? '').trim().toUpperCase();
    final action = (ctaAction ?? '').trim();

    if (type == 'INTERNAL_ROUTE') {
      await _openInternalRoute(context, action);
      return;
    }

    if (action.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucune action disponible pour cette notification'),
          ),
        );
      }
      return;
    }

    final uri = Uri.tryParse(action);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lien invalide'),
        ),
      );
      return;
    }

    final allowed = ['http', 'https'];
    if (!allowed.contains(uri.scheme.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Schéma de lien non autorisé'),
        ),
      );
      return;
    }

    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’ouvrir le lien'),
        ),
      );
    }
  }

  static Future<void> _openInternalRoute(
    BuildContext context,
    String action,
  ) async {
    final normalized = action.trim().toLowerCase();

    if (!context.mounted) return;

    if (normalized == '/vault' ||
        normalized == 'vault' ||
        normalized == '/coffre' ||
        normalized == 'coffre' ||
        normalized == '/coffre-fort' ||
        normalized == 'coffre-fort' ||
        normalized == '/secure-funds' ||
        normalized == 'secure-funds' ||
        normalized == '/fonds-securises' ||
        normalized == 'fonds-securises') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const VaultScreen(),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Route interne non gérée : $action'),
      ),
    );
  }
}
