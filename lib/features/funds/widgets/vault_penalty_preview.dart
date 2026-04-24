import 'package:flutter/material.dart';
import 'package:distribpay/core/funds/penalty_calculator.dart';

class VaultPenaltyPreview extends StatelessWidget {
  final int amount;

  const VaultPenaltyPreview({
    super.key,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    if (amount <= 0) return const SizedBox.shrink();

    final result = PenaltyCalculator.calculate(amount);

    // ❌ Montant < 1000 => message clair, pas de calcul affiché
    if (!result.valid) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Text(
          "Montant minimum : 1 000 FCFA",
          style: TextStyle(
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.95),
            fontWeight: FontWeight.w800,
            fontSize: 12.8,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(
            'Montant demandé',
            _fmtFcfa(amount),
          ),
          const SizedBox(height: 8),
          _row(
            'Pénalité (${_fmtPercent(result.rate)})',
            '- ${_fmtFcfa(result.penaltyAmount)}',
            danger: true,
          ),
          Divider(height: 18, color: Colors.white.withValues(alpha: 0.10)),
          _row(
            'Montant net reçu',
            _fmtFcfa(result.netAmount),
            highlight: true,
          ),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool danger = false,
    bool highlight = false,
  }) {
    final valueColor = highlight
        ? const Color(0xFF46D37A)
        : danger
            ? const Color(0xFFFF6B6B)
            : Colors.white;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 12.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.w900,
            fontSize: 13.6,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }

  static String _fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return '$s FCFA';
  }

  static String _fmtPercent(double rate) {
    final p = rate * 100;
    if (p % 1 == 0) return '${p.toStringAsFixed(0).replaceAll('.', ',')} %';
    return '${p.toStringAsFixed(1).replaceAll('.', ',')} %';
  }
}
