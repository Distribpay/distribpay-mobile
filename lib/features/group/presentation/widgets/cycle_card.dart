import 'package:flutter/material.dart';
import '../../data/models/group_cycle_model.dart';

class CycleCard extends StatelessWidget {
  final GroupCycleModel cycle;
  final VoidCallback onTap;
  final bool showReleaseButton;
  final bool releasing;
  final VoidCallback? onRelease;

  const CycleCard({
    super.key,
    required this.cycle,
    required this.onTap,
    this.showReleaseButton = false,
    this.releasing = false,
    this.onRelease,
  });

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  int _asInt(num? value) => (value ?? 0).round();

  String _prettyStatus(String? status) {
    final normalized = _safeText(status, fallback: 'OPEN').toUpperCase();

    switch (normalized) {
      case 'OPEN':
        return 'Ouvert';
      case 'READY':
        return 'Prêt';
      case 'RELEASING':
        return 'Décaissement';
      case 'RELEASED':
        return 'Décaissé';
      case 'CANCELLED':
        return 'Annulé';
      case 'FAILED':
        return 'Échec';
      default:
        return normalized;
    }
  }

  Color _statusColor(String? status) {
    final normalized = _safeText(status, fallback: 'OPEN').toUpperCase();

    switch (normalized) {
      case 'OPEN':
        return const Color(0xFF4DA3FF);
      case 'READY':
        return const Color(0xFF16C47F);
      case 'RELEASING':
        return const Color(0xFFFFB020);
      case 'RELEASED':
        return const Color(0xFF8E8E93);
      case 'FAILED':
      case 'CANCELLED':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF4A58FF);
    }
  }

  String _fmtAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _fmtDate(DateTime? value) {
    if (value == null) return '-';
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    final y = value.year.toString();
    return '$d/$m/$y';
  }

  double _progress() {
    final expected = _asInt(cycle.totalExpectedAmount);
    final collected = _asInt(cycle.totalCollectedAmount);

    if (expected <= 0) return 0.0;

    final ratio = collected / expected;
    return ratio.clamp(0.0, 1.0).toDouble();
  }

  bool _isPastCycle() {
    final status = _safeText(cycle.status, fallback: '').toUpperCase();
    return status == 'RELEASED' || status == 'CANCELLED' || status == 'FAILED';
  }

  @override
  Widget build(BuildContext context) {
    final rawStatus = _safeText(cycle.status, fallback: 'OPEN');
    final status = _prettyStatus(rawStatus);
    final statusColor = _statusColor(rawStatus);

    final progress = _progress();
    final progressPercent = (progress * 100).round();
    final isPast = _isPastCycle();

    final beneficiary = _safeText(
      cycle.beneficiaryName,
      fallback: 'Bénéficiaire non défini',
    );

    final collectedAmount = _fmtAmount(_asInt(cycle.totalCollectedAmount));
    final expectedAmount = _fmtAmount(_asInt(cycle.totalExpectedAmount));
    final contributionAmount = _fmtAmount(_asInt(cycle.contributionAmount));
    final closeAt = _fmtDate(cycle.closeAt);

    return Opacity(
      opacity: isPast ? 0.82 : 1,
      child: Material(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: Colors.white.withValues(alpha: 0.03),
          highlightColor: Colors.white.withValues(alpha: 0.015),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isPast
                    ? Colors.white.withValues(alpha: 0.03)
                    : Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 46,
                      width: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor.withValues(alpha: 0.12),
                      ),
                      child: Text(
                        '$progressPercent%',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cycle #${cycle.cycleNumber}',
                            style: TextStyle(
                              color: Colors.white.withValues(
                                alpha: isPast ? 0.85 : 1,
                              ),
                              fontSize: 14.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _StatusChip(
                                label: status,
                                color: statusColor,
                              ),
                              Text(
                                '$collectedAmount FCFA / $expectedAmount FCFA',
                                style: TextStyle(
                                  color: Colors.white.withValues(
                                    alpha: isPast ? 0.52 : 0.72,
                                  ),
                                  fontSize: 10.8,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: Colors.white.withValues(
                        alpha: isPast ? 0.30 : 0.48,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetaTile(
                        label: 'Bénéficiaire',
                        value: beneficiary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetaTile(
                        label: 'Cotisation',
                        value: '$contributionAmount FCFA',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _SingleLineInfo(
                  label: 'Clôture',
                  value: closeAt,
                ),
                if (showReleaseButton) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: releasing ? null : onRelease,
                      icon: releasing
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.lock_open_rounded,
                              size: 18,
                            ),
                      label: Text(
                        releasing
                            ? 'Déblocage en cours...'
                            : 'Débloquer les fonds',
                        style: const TextStyle(
                          fontSize: 12.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16C47F),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF2F3A52),
                        disabledForegroundColor: Colors.white70,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
          fontSize: 10.1,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1,
        ),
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
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.52),
              fontSize: 9.9,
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
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleLineInfo extends StatelessWidget {
  final String label;
  final String value;

  const _SingleLineInfo({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Text(
            '$label : ',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.52),
              fontSize: 10.2,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
