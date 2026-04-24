import 'package:flutter/material.dart';

class UnlockSummaryCard extends StatelessWidget {
  final int strictFcfa;
  final int flexibleFcfa;

  /// optionnel (nouveau backend)
  final int pendingReleaseFcfa;

  const UnlockSummaryCard({
    super.key,
    required this.strictFcfa,
    required this.flexibleFcfa,
    this.pendingReleaseFcfa = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E).withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text("🧰", style: TextStyle(fontSize: 16)),
              SizedBox(width: 8),
              Text(
                'Votre coffre-fort',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _VaultLine(
            icon: Icons.lock_outline,
            label: 'Fonds stricts',
            amount: _fmtFcfa(strictFcfa),
          ),
          const SizedBox(height: 10),
          _VaultLine(
            icon: Icons.lock_open_rounded,
            label: 'Fonds flexibles',
            amount: _fmtFcfa(flexibleFcfa),
          ),
          if (pendingReleaseFcfa > 0) ...[
            const SizedBox(height: 10),
            _VaultLine(
              icon: Icons.schedule,
              label: 'Déblocage en attente',
              amount: _fmtFcfa(pendingReleaseFcfa),
            ),
          ],
        ],
      ),
    );
  }

  static String _fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return "$s FCFA";
  }
}

class _VaultLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amount;

  const _VaultLine({
    required this.icon,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.white.withValues(alpha: 0.78),
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          amount,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
