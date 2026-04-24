import 'package:flutter/material.dart';

import 'package:distribpay/features/dashboard/widgets/dashboard_overlay_shared.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfer_api_service.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfer_edit_sheet.dart';

class ScheduledTransferDetailSheet extends StatefulWidget {
  final ScheduledTransferItem item;
  final Future<void> Function() onRectified;

  const ScheduledTransferDetailSheet({
    super.key,
    required this.item,
    required this.onRectified,
  });

  @override
  State<ScheduledTransferDetailSheet> createState() =>
      _ScheduledTransferDetailSheetState();
}

class _ScheduledTransferDetailSheetState
    extends State<ScheduledTransferDetailSheet> {
  static const Color _bg = Color(0xFF17181C);
  static const Color _violet = Color(0xFF8F6CFF);
  static const Color _violet2 = Color(0xFF6F5BFF);

  bool _busy = false;

  bool get _canRectify {
    final status = widget.item.status.trim().toUpperCase();

    if (status != 'SCHEDULED') return false;
    if (widget.item.rectificationChanged) return false;

    final until = widget.item.rectifiableUntil;
    if (until == null) return false;

    return until.isAfter(DateTime.now());
  }

  Future<void> _openRectifyDialog() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final updated = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        barrierColor: Colors.transparent,
        builder: (_) {
          return DashboardActionOverlayShell(
            maxWidth: 360,
            child: ScheduledTransferEditSheet(item: widget.item),
          );
        },
      );

      if (updated == true) {
        await widget.onRectified();

        if (!mounted) return;
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  static String formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  static String formatDate(DateTime? dt) {
    if (dt == null) return '—';

    final d = dt.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    final hh = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');

    return '$dd/$mm/$yyyy à $hh:$min';
  }

  static String formatDateShort(DateTime? dt) {
    if (dt == null) return '—';

    final d = dt.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();

    return '$dd/$mm/$yyyy';
  }

  static String statusLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'SCHEDULED':
        return 'PROGRAMMÉ';
      case 'EXECUTED':
        return 'EXÉCUTÉ';
      case 'FAILED':
        return 'ÉCHEC';
      case 'EXECUTING':
        return 'EN COURS';
      default:
        return value.trim().isEmpty ? '—' : value.trim().toUpperCase();
    }
  }

  static Color statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'SCHEDULED':
        return const Color(0xFF7AB8FF);
      case 'EXECUTED':
        return const Color(0xFF83E685);
      case 'FAILED':
        return const Color(0xFFFF8F8F);
      case 'EXECUTING':
        return const Color(0xFFFFD166);
      default:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isDp = item.destinationType.trim().toUpperCase() == 'DISTRIBPAY';
    final resolvedStatusColor = statusColor(item.status);

    final beneficiary =
        item.beneficiaryName.trim().isEmpty ? '—' : item.beneficiaryName;

    final destinationValue = isDp
        ? (item.toDpId?.trim().isNotEmpty == true ? item.toDpId! : '—')
        : (item.toMobileNumber?.trim().isNotEmpty == true
            ? item.toMobileNumber!
            : '—');

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 76, 12, 12),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Détails',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      height: 34,
                      width: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SummaryTopCard(
                      isDp: isDp,
                      beneficiary: beneficiary,
                      destinationValue: destinationValue,
                      amount: '${formatAmount(item.amount)} FCFA',
                      executeAt: formatDateShort(item.executeAt),
                      statusText: statusLabel(item.status),
                      statusColor: resolvedStatusColor,
                    ),
                    const SizedBox(height: 10),
                    _SectionCard(
                      title: 'Informations',
                      child: Column(
                        children: [
                          _CompactDetailLine(
                            label: 'Référence',
                            value: item.reference.trim().isEmpty
                                ? '—'
                                : item.reference,
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Type',
                            value: isDp ? 'DistribPay' : 'Mobile Money',
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Motif',
                            value: item.description.trim().isEmpty
                                ? '—'
                                : item.description,
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Date d’exécution',
                            value: formatDate(item.executeAt),
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Créé le',
                            value: formatDate(item.createdAt),
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Rectifiable jusqu’à',
                            value: formatDate(item.rectifiableUntil),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SectionCard(
                      title: 'Montants',
                      child: Column(
                        children: [
                          _CompactDetailLine(
                            label: 'Montant',
                            value: '${formatAmount(item.amount)} FCFA',
                            valueColor: const Color(0xFF83E685),
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Frais',
                            value: '${formatAmount(item.fee)} FCFA',
                          ),
                          const SizedBox(height: 10),
                          _CompactDetailLine(
                            label: 'Net',
                            value: '${formatAmount(item.netAmount)} FCFA',
                          ),
                        ],
                      ),
                    ),
                    if (item.rectificationChanged) ...[
                      const SizedBox(height: 10),
                      _SectionCard(
                        title: 'Historique de rectification',
                        titleColor: const Color(0xFFFFD166),
                        child: Column(
                          children: [
                            _CompactDetailLine(
                              label: 'Statut',
                              value: 'Déjà utilisée',
                              valueColor: const Color(0xFFFFD166),
                            ),
                            if (item.rectifiedAt != null) ...[
                              const SizedBox(height: 10),
                              _CompactDetailLine(
                                label: 'Rectifié le',
                                value: formatDate(item.rectifiedAt),
                              ),
                            ],
                            if (item.previousDpId != null &&
                                item.previousDpId!.trim().isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _CompactDetailLine(
                                label: 'Ancien ID',
                                value: item.previousDpId!,
                              ),
                            ],
                            if (item.previousMobileNumber != null &&
                                item.previousMobileNumber!
                                    .trim()
                                    .isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _CompactDetailLine(
                                label: 'Ancien numéro',
                                value: item.previousMobileNumber!,
                              ),
                            ],
                            if (item.previousExecuteAt != null) ...[
                              const SizedBox(height: 10),
                              _CompactDetailLine(
                                label: 'Ancienne date',
                                value: formatDate(item.previousExecuteAt),
                              ),
                            ],
                            if (item.previousDescription != null &&
                                item.previousDescription!
                                    .trim()
                                    .isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _CompactDetailLine(
                                label: 'Ancien motif',
                                value: item.previousDescription!,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: _canRectify
                              ? const LinearGradient(
                                  colors: [_violet, _violet2],
                                )
                              : LinearGradient(
                                  colors: [
                                    _violet.withValues(alpha: 0.28),
                                    _violet2.withValues(alpha: 0.24),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: ElevatedButton(
                          onPressed: (_busy || !_canRectify)
                              ? null
                              : _openRectifyDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            _canRectify
                                ? 'Rectifier cette programmation'
                                : 'Rectification indisponible',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTopCard extends StatelessWidget {
  final bool isDp;
  final String beneficiary;
  final String destinationValue;
  final String amount;
  final String executeAt;
  final String statusText;
  final Color statusColor;

  const _SummaryTopCard({
    required this.isDp,
    required this.beneficiary,
    required this.destinationValue,
    required this.amount,
    required this.executeAt,
    required this.statusText,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111216),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: isDp
                        ? const [Color(0xFF4DA3FF), Color(0xFF8F6CFF)]
                        : const [Color(0xFF20D6B5), Color(0xFF4DA3FF)],
                  ),
                ),
                child: Text(
                  isDp ? 'DP' : 'MM',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      beneficiary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      destinationValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.56),
                        fontSize: 10.4,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                amount,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _MiniPill(
                text: statusText,
                color: statusColor,
              ),
              const SizedBox(width: 6),
              _MiniPill(
                text: executeAt,
                color: Colors.white70,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Color? titleColor;

  const _SectionCard({
    required this.title,
    required this.child,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111216),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: titleColor ?? Colors.white,
                    fontSize: 11.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _CompactDetailLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _CompactDetailLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 106,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.48),
              fontSize: 10.5,
              fontWeight: FontWeight.w400,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white.withValues(alpha: 0.90),
              fontSize: 10.9,
              fontWeight: FontWeight.w500,
              height: 1.28,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniPill extends StatelessWidget {
  final String text;
  final Color color;

  const _MiniPill({
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9.3,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
