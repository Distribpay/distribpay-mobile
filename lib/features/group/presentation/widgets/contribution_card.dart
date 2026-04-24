import 'package:flutter/material.dart';
import '../../data/models/group_contribution_model.dart';

class ContributionCard extends StatelessWidget {
  final GroupContributionModel contribution;
  final VoidCallback? onConfirm;
  final VoidCallback? onReject;
  final VoidCallback? onCancel;

  const ContributionCard({
    super.key,
    required this.contribution,
    this.onConfirm,
    this.onReject,
    this.onCancel,
  });

  static const Color _card = Color(0xFF131C26);
  static const Color _cardSoft = Color(0xFF101925);

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyStatus(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return 'Confirmée';
      case 'PENDING':
        return 'En attente';
      case 'REJECTED':
        return 'Rejetée';
      case 'CANCELLED':
        return 'Annulée';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return const Color(0xFF16C47F);
      case 'PENDING':
        return const Color(0xFFFFB020);
      case 'REJECTED':
        return const Color(0xFFE53935);
      case 'CANCELLED':
        return const Color(0xFF8E8E93);
      default:
        return const Color(0xFF4DA3FF);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return Icons.check_circle_rounded;
      case 'PENDING':
        return Icons.schedule_rounded;
      case 'REJECTED':
        return Icons.cancel_rounded;
      case 'CANCELLED':
        return Icons.remove_circle_outline_rounded;
      default:
        return Icons.payments_outlined;
    }
  }

  String _fmtAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    return '$dd/$mm/$yyyy';
  }

  @override
  Widget build(BuildContext context) {
    final memberName =
        _safeText(contribution.memberName, fallback: 'Membre inconnu');
    final currency = _safeText(contribution.currency, fallback: 'XOF');
    final channel = _safeText(contribution.channel);
    final rawStatus = _safeText(contribution.status);
    final status = _prettyStatus(rawStatus);
    final rejectedReason = _safeText(contribution.rejectedReason, fallback: '');
    final memberPublicId = _safeText(contribution.memberPublicId, fallback: '');
    final confirmedByName =
        _safeText(contribution.confirmedByName, fallback: '');
    final createdAt = _formatDate(contribution.createdAt);
    final confirmedAt = _formatDate(contribution.confirmedAt);

    final isPending = rawStatus.toUpperCase() == 'PENDING';
    final isConfirmed = rawStatus.toUpperCase() == 'CONFIRMED';
    final isRejected = rawStatus.toUpperCase() == 'REJECTED';
    final isCancelled = rawStatus.toUpperCase() == 'CANCELLED';

    final statusColor = _statusColor(rawStatus);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor.withValues(alpha: 0.12),
                ),
                child: Icon(
                  _statusIcon(rawStatus),
                  color: statusColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memberName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                    if (memberPublicId.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        memberPublicId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.46),
                          fontSize: 10.4,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _InfoChip(
                label: status,
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${_fmtAmount(contribution.amount)} $currency',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetaTile(
                  label: 'Canal',
                  value: channel,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetaTile(
                  label: 'Déclarée le',
                  value: createdAt,
                ),
              ),
            ],
          ),
          if (isConfirmed || isRejected || isCancelled) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: _cardSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isConfirmed && confirmedByName.isNotEmpty)
                    _DetailLine(
                      title: 'Confirmée par',
                      value: confirmedByName,
                      icon: Icons.verified_user_rounded,
                      iconColor: const Color(0xFF16C47F),
                    ),
                  if (isConfirmed && confirmedAt != '-') ...[
                    if (confirmedByName.isNotEmpty) const SizedBox(height: 8),
                    _DetailLine(
                      title: 'Confirmée le',
                      value: confirmedAt,
                      icon: Icons.event_available_rounded,
                      iconColor: const Color(0xFF4DA3FF),
                    ),
                  ],
                  if (isRejected && rejectedReason.isNotEmpty)
                    _DetailLine(
                      title: 'Motif',
                      value: rejectedReason,
                      icon: Icons.report_gmailerrorred_rounded,
                      iconColor: const Color(0xFFE53935),
                    ),
                  if (isCancelled && rejectedReason.isNotEmpty)
                    _DetailLine(
                      title: 'Raison',
                      value: rejectedReason,
                      icon: Icons.remove_circle_outline_rounded,
                      iconColor: const Color(0xFF8E8E93),
                    ),
                ],
              ),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (onConfirm != null)
                  Expanded(
                    child: _PrimaryActionButton(
                      label: 'Confirmer',
                      icon: Icons.check_rounded,
                      onTap: onConfirm!,
                    ),
                  ),
                if (onConfirm != null && (onReject != null || onCancel != null))
                  const SizedBox(width: 8),
                if (onReject != null)
                  Expanded(
                    child: _SecondaryActionButton(
                      label: 'Rejeter',
                      icon: Icons.close_rounded,
                      color: const Color(0xFFE53935),
                      onTap: onReject!,
                    ),
                  ),
              ],
            ),
            if (onCancel != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: _GhostActionButton(
                  label: 'Annuler la déclaration',
                  onTap: onCancel!,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MetaTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetaTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF101925),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: 10.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _DetailLine({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 26,
          width: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconColor.withValues(alpha: 0.12),
          ),
          child: Icon(
            icon,
            size: 13,
            color: iconColor,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.48),
                  fontSize: 10.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.3,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _PrimaryActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4A58FF),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _SecondaryActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SecondaryActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(
            color: color.withValues(alpha: 0.40),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _GhostActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _GhostActionButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white.withValues(alpha: 0.72),
          backgroundColor: Colors.white.withValues(alpha: 0.04),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.8,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.22),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.2,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.0,
        ),
      ),
    );
  }
}
