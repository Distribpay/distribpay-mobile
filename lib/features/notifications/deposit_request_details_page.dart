import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DepositRequestDetailsPage extends StatelessWidget {
  final String title;
  final String message;
  final String requestId;
  final String shortId;
  final String qrText;
  final String requesterName;
  final String requesterDpId;
  final String reason;
  final String expiresAtIso;
  final int amount;
  final String status;

  const DepositRequestDetailsPage({
    super.key,
    required this.title,
    required this.message,
    required this.requestId,
    required this.shortId,
    required this.qrText,
    required this.requesterName,
    required this.requesterDpId,
    required this.reason,
    required this.expiresAtIso,
    required this.amount,
    required this.status,
  });

  static const Color _bg = Color(0xFF131D27);
  static const Color _card = Color(0xFF1B2732);

  String _safe(String value, {String fallback = '-'}) {
    final v = value.trim();
    return v.isEmpty ? fallback : v;
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _formatDateTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final yyyy = dt.year.toString();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mn = dt.minute.toString().padLeft(2, '0');
      return '$dd/$mm/$yyyy • $hh:$mn';
    } catch (_) {
      return _safe(iso, fallback: '-');
    }
  }

  Color _statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'CONFIRMED':
      case 'COMPLETED':
      case 'PAID':
        return const Color(0xFF56E784);
      case 'EXPIRED':
      case 'CANCELLED':
        return const Color(0xFFFF8A8A);
      case 'PENDING':
      default:
        return const Color(0xFF6FB1FF);
    }
  }

  String _statusLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'CONFIRMED':
        return 'Demande confirmée';
      case 'COMPLETED':
      case 'PAID':
        return 'Paiement effectué';
      case 'EXPIRED':
        return 'Demande expirée';
      case 'CANCELLED':
        return 'Demande annulée';
      case 'PENDING':
      default:
        return 'Demande en cours';
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTitle = _safe(title, fallback: 'Demande de dépôt');
    final resolvedMessage = message.trim().isEmpty
        ? 'Suivez ici le statut de votre demande de dépôt.'
        : message.trim();

    final statusColor = _statusColor(status);
    final statusLabel = _statusLabel(status);

    final detailsText = [
      resolvedTitle,
      resolvedMessage,
      'Statut: $statusLabel',
      if (amount > 0) 'Montant: ${_formatAmount(amount)} FCFA',
      if (reason.trim().isNotEmpty) 'Motif: ${reason.trim()}',
      if (requesterName.trim().isNotEmpty) 'Nom: ${requesterName.trim()}',
      if (requesterDpId.trim().isNotEmpty) 'ID: ${requesterDpId.trim()}',
      if (shortId.trim().isNotEmpty) 'Code: ${shortId.trim()}',
      if (requestId.trim().isNotEmpty) 'Référence: ${requestId.trim()}',
      if (expiresAtIso.trim().isNotEmpty)
        'Expire: ${_formatDateTime(expiresAtIso)}',
      if (qrText.trim().isNotEmpty) 'QR: ${qrText.trim()}',
    ].join('\n');

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text(
          'Demande de dépôt',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resolvedTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  resolvedMessage,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12.2,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              children: [
                _InfoLine(
                  label: 'Montant',
                  value: amount > 0 ? '${_formatAmount(amount)} FCFA' : '-',
                  valueColor: const Color(0xFF56E784),
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  label: 'Motif',
                  value: _safe(reason),
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  label: 'Nom',
                  value: _safe(requesterName),
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  label: 'ID',
                  value: _safe(requesterDpId),
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  label: 'Code',
                  value: _safe(shortId),
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  label: 'Référence',
                  value: _safe(requestId),
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  label: 'Expire',
                  value: expiresAtIso.trim().isEmpty
                      ? '-'
                      : _formatDateTime(expiresAtIso),
                ),
              ],
            ),
          ),
          if (qrText.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'Code QR compact',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.60),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    qrText.trim(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: detailsText));
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Détails copiés'),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text(
                'Copier les détails',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B64D8),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoLine({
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
          width: 92,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.56),
              fontSize: 11.1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 11.6,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
