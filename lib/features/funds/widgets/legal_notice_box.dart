import 'package:flutter/material.dart';

class LegalNoticeBox extends StatelessWidget {
  final int amount;
  final double penaltyRate;

  const LegalNoticeBox({
    super.key,
    required this.amount,
    required this.penaltyRate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orangeAccent),
      ),
      child: Text(
        'Vous êtes sur le point d’initier un déblocage anticipé de $amount FCFA '
        'depuis votre compte de blocage flexible.\n\n'
        '⏳ Vous disposerez de 24 heures pour recevoir votre argent.\n'
        '⚠️ Après ce délai, une pénalité de ${(penaltyRate * 100).toStringAsFixed(1)} % '
        'sera appliquée.\n\n'
        'Vous pouvez annuler cette demande à tout moment durant les 24h.',
        style: const TextStyle(
          color: Colors.orangeAccent,
          fontSize: 13,
          height: 1.5,
        ),
      ),
    );
  }
}
