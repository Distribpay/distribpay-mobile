import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:distribpay/features/funds/vault/vault_service.dart';

class VaultSummaryCard extends StatelessWidget {
  const VaultSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<VaultService>(
      builder: (context, vault, _) {
        final strict = vault.strictFcfa;
        final flexible = vault.flexibleFcfa;
        final pendingRelease = vault.pendingReleaseFcfa;
        final isBusy = vault.busy;

        return Center(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            decoration: BoxDecoration(
              color: const Color(0xFF151517),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Votre coffre-fort',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isBusy)
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _VaultLine(
                  icon: Icons.lock_outline_rounded,
                  label: 'Blocage strict',
                  amount: _fmtFcfa(strict),
                ),
                const SizedBox(height: 10),
                _VaultLine(
                  icon: Icons.lock_open_rounded,
                  label: 'Blocage flexible',
                  amount: _fmtFcfa(flexible),
                ),
                if (pendingRelease > 0) ...[
                  const SizedBox(height: 10),
                  _VaultLine(
                    icon: Icons.schedule_rounded,
                    label: 'Déblocage en attente',
                    amount: _fmtFcfa(pendingRelease),
                    amountColor: const Color(0xFF8FD3FF),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Text(
                    pendingRelease > 0
                        ? 'Vous avez un déblocage flexible en attente de traitement.'
                        : 'Consultez ci-dessous le détail de vos blocages stricts et flexibles.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 11.8,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return '$s FCFA';
  }
}

class _VaultLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amount;
  final Color? amountColor;

  const _VaultLine({
    required this.icon,
    required this.label,
    required this.amount,
    this.amountColor,
  });

  @override
  Widget build(BuildContext context) {
    final valueColor = amountColor ?? Colors.white;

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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
