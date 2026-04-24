import 'package:flutter/material.dart';
import '../../data/models/group_advance_model.dart';

class AdvanceCard extends StatelessWidget {
  final GroupAdvanceModel advance;

  const AdvanceCard({
    super.key,
    required this.advance,
  });

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyStatus(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return 'Approuvée';
      case 'PENDING':
        return 'En attente';
      case 'REJECTED':
        return 'Rejetée';
      case 'RELEASING':
        return 'Libération';
      case 'RELEASED':
        return 'Libérée';
      case 'CANCELLED':
        return 'Annulée';
      case 'EXPIRED':
        return 'Expirée';
      default:
        return status;
    }
  }

  String _prettyMethod(String method) {
    switch (method.toUpperCase()) {
      case 'DP_ACCOUNT':
        return 'Compte DistribPay';
      case 'MOBILE_MONEY':
        return 'Mobile Money';
      case 'CASH':
        return 'Cash';
      default:
        return method;
    }
  }

  String _prettyRequestType(String requestType) {
    switch (requestType.toUpperCase()) {
      case 'GROUP_WITHDRAWAL':
        return 'Retrait groupe';
      case 'TONTINE_PAYOUT':
        return 'Payout tontine';
      case 'SPECIAL_ADVANCE':
        return 'Avance spéciale';
      default:
        return requestType;
    }
  }

  String _prettyTargetType(String targetType) {
    switch (targetType.toUpperCase()) {
      case 'GROUP_MEMBER':
        return 'Membre du groupe';
      case 'EXTERNAL_DP':
        return 'Compte DP externe';
      case 'EXTERNAL_MM':
        return 'Mobile Money externe';
      case 'CASHOUT':
        return 'Retrait cash';
      default:
        return targetType;
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return const Color(0xFF1DB954);
      case 'PENDING':
        return const Color(0xFFFFB020);
      case 'REJECTED':
        return const Color(0xFFE53935);
      case 'RELEASING':
        return const Color(0xFF4DA3FF);
      case 'RELEASED':
        return const Color(0xFF8E8E93);
      case 'CANCELLED':
        return const Color(0xFF9E9E9E);
      case 'EXPIRED':
        return const Color(0xFF8E44AD);
      default:
        return const Color(0xFF4DA3FF);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return Icons.verified_rounded;
      case 'PENDING':
        return Icons.schedule_rounded;
      case 'REJECTED':
        return Icons.cancel_rounded;
      case 'RELEASING':
        return Icons.sync_rounded;
      case 'RELEASED':
        return Icons.check_circle_rounded;
      case 'CANCELLED':
        return Icons.block_rounded;
      case 'EXPIRED':
        return Icons.timer_off_rounded;
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }

  String _fmtAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  @override
  Widget build(BuildContext context) {
    final advanceId = _safeText(advance.advanceId, fallback: 'N/A');
    final rawStatus = _safeText(advance.status);
    final status = _prettyStatus(rawStatus);
    final currency = _safeText(advance.currency, fallback: 'XOF');
    final releaseMethod = _prettyMethod(_safeText(advance.releaseMethod));
    final releaseTarget = _safeText(advance.releaseTarget, fallback: '');
    final requestType = _prettyRequestType(_safeText(advance.requestType));
    final targetType = _prettyTargetType(_safeText(advance.targetType));
    final cycleId = _safeText(advance.cycleId, fallback: '');
    final statusColor = _statusColor(rawStatus);
    final statusIcon = _statusIcon(rawStatus);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111C2C),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 14,
            offset: Offset(0, 8),
            color: Color(0x18000000),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 46,
              width: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor.withValues(alpha: 0.12),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.22),
                ),
              ),
              child: Icon(
                statusIcon,
                color: statusColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Avance $advanceId',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.2,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _InfoChip(
                    label: status,
                    color: statusColor,
                  ),
                  const SizedBox(height: 12),
                  _InfoLine(
                    label: 'Montant',
                    value: '${_fmtAmount(advance.amount)} $currency',
                  ),
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'Type',
                    value: requestType,
                  ),
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'Cible',
                    value: targetType,
                  ),
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'Méthode',
                    value: releaseMethod,
                  ),
                  if (releaseTarget.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _InfoLine(
                      label: 'Destination',
                      value: releaseTarget,
                    ),
                  ],
                  if (cycleId.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _InfoLine(
                      label: 'Cycle',
                      value: cycleId,
                    ),
                  ],
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'Signatures requises',
                    value: '${advance.requiredSignatures}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 128,
          child: Text(
            '$label :',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 11.3,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.9,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color color;

  const _InfoChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.6,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.0,
        ),
      ),
    );
  }
}
