import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:distribpay/features/funds/confirm_unlock_pin_screen.dart';
import 'package:distribpay/features/funds/vault/vault_service.dart';

class UnlockFlexibleScreen extends StatefulWidget {
  const UnlockFlexibleScreen({
    super.key,
    this.strictFcfa = 0,
    this.flexibleFcfa = 0,
    this.strictLocks = const <Map<String, dynamic>>[],
    this.flexibleLocks = const <Map<String, dynamic>>[],
    this.asSheet = false,
  });

  final int strictFcfa;
  final int flexibleFcfa;

  /// Listes détaillées venant du backend / service
  final List<Map<String, dynamic>> strictLocks;
  final List<Map<String, dynamic>> flexibleLocks;

  /// true => mini-page flottante centrée
  final bool asSheet;

  @override
  State<UnlockFlexibleScreen> createState() => _UnlockFlexibleScreenState();
}

class _UnlockFlexibleScreenState extends State<UnlockFlexibleScreen> {
  final _amountCtrl = TextEditingController();

  int _amount = 0;
  int? _selectedFlexibleIndex;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onAmountChanged);

    if (widget.flexibleLocks.isNotEmpty) {
      _selectedFlexibleIndex = 0;
    }
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
    _amountCtrl.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    final digits = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final v = int.tryParse(digits) ?? 0;
    if (v == _amount) return;
    setState(() => _amount = v);
  }

  Map<String, dynamic>? get _selectedFlexibleLock {
    final i = _selectedFlexibleIndex;
    if (i == null) return null;
    if (i < 0 || i >= widget.flexibleLocks.length) return null;
    return widget.flexibleLocks[i];
  }

  int get _selectedFlexibleAvailable {
    final item = _selectedFlexibleLock;
    if (item == null) return widget.flexibleFcfa;

    final raw = item['amount'] ??
        item['availableAmount'] ??
        item['remainingAmount'] ??
        item['balance'];

    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? widget.flexibleFcfa;
  }

  String get _selectedFlexibleId {
    final item = _selectedFlexibleLock;
    if (item == null) return '';
    return (item['id'] ??
            item['savingsId'] ??
            item['savings_id'] ??
            item['reference'] ??
            '')
        .toString()
        .trim();
  }

  DateTime? _readDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;

    final text = raw.toString().trim();
    if (text.isEmpty) return null;

    try {
      return DateTime.parse(text).toLocal();
    } catch (_) {
      return null;
    }
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '—';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mn = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy • $hh:$mn';
  }

  bool get _amountTooHigh =>
      _selectedFlexibleAvailable > 0 && _amount > _selectedFlexibleAvailable;

  bool get _amountTooLow => _amount > 0 && _amount < 1000;

  bool get _canContinue {
    if (_selectedFlexibleLock == null && widget.flexibleLocks.isNotEmpty) {
      return false;
    }
    if (_amount < 1000) return false;
    if (_amountTooHigh) return false;
    if (widget.flexibleFcfa <= 0) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.asSheet) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F0F0F),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'Déblocage anticipé',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _card(context),
            ),
          ),
        ),
      );
    }

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Center(
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
              left: 12,
              right: 12,
              top: 12,
              bottom: 12 + (bottomInset > 0 ? bottomInset : 0),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: _card(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context) {
    const radius = 22.0;

    final rate = VaultService.penaltyRate(_amount);
    final penaltyAmount = (_amount * rate).round();
    final netAmount = math.max(0, _amount - penaltyAmount);

    final selectedUnlockAt =
        _readDate(_selectedFlexibleLock?['pendingReleaseAt']) ??
            _readDate(_selectedFlexibleLock?['releaseDate']) ??
            _readDate(_selectedFlexibleLock?['unlockAt']);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF17204A).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: const [
          BoxShadow(
            blurRadius: 18,
            offset: Offset(0, 12),
            color: Color(0x65000000),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: 32),
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      height: 32,
                      width: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                "Votre coffre-fort",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _VaultSummaryCompact(
                strictFcfa: widget.strictFcfa,
                flexibleFcfa: widget.flexibleFcfa,
              ),
              if (widget.strictLocks.isNotEmpty) ...[
                const SizedBox(height: 12),
                _LocksSection(
                  title: 'Blocages stricts',
                  icon: Icons.lock_outline,
                  items: widget.strictLocks,
                  emptyLabel: 'Aucun blocage strict',
                  accent: const Color(0xFF8BC6FF),
                  selectable: false,
                ),
              ],
              if (widget.flexibleLocks.isNotEmpty) ...[
                const SizedBox(height: 12),
                _LocksSection(
                  title: 'Blocages flexibles',
                  icon: Icons.lock_open_rounded,
                  items: widget.flexibleLocks,
                  emptyLabel: 'Aucun blocage flexible',
                  accent: const Color(0xFF46D37A),
                  selectable: true,
                  selectedIndex: _selectedFlexibleIndex,
                  onSelect: (index) {
                    setState(() {
                      _selectedFlexibleIndex = index;
                      final maxAmount = _selectedFlexibleAvailable;
                      if (_amount > maxAmount) {
                        _amount = maxAmount;
                        _amountCtrl.text = maxAmount <= 0
                            ? ''
                            : VaultService.fmtFcfa(maxAmount)
                                .replaceAll(' FCFA', '');
                      }
                    });
                  },
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Montant à débloquer",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      cursorColor: Colors.white,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: "Ex : 10 000",
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontWeight: FontWeight.w400,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.24),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.30),
                            width: 1.2,
                          ),
                        ),
                        suffixText: "FCFA",
                        suffixStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectedFlexibleLock != null
                          ? 'Déblocage depuis le compte flexible ${_selectedFlexibleId.isNotEmpty ? '• $_selectedFlexibleId' : ''} • disponible : ${VaultService.fmtFcfa(_selectedFlexibleAvailable)}'
                          : 'Le montant sera pris depuis le blocage flexible sélectionné.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                    if (selectedUnlockAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Date prévue de déblocage automatique : ${_formatDateTime(selectedUnlockAt)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 11.1,
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (_amountTooLow) ...[
                      const SizedBox(height: 8),
                      const Text(
                        "Montant minimum : 1 000 FCFA",
                        style: TextStyle(
                          color: Color(0xFFFF6B6B),
                          fontSize: 12.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (_amountTooHigh) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Montant supérieur au blocage flexible sélectionné.",
                        style: const TextStyle(
                          color: Color(0xFFFF6B6B),
                          fontSize: 12.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _PenaltyCompact(
                amount: _amount,
                rate: rate,
                penaltyAmount: penaltyAmount,
                netAmount: netAmount,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Text(
                  "Vous êtes sur le point d’initier un déblocage de ${_amount > 0 ? VaultService.fmtFcfa(_amount) : '0 FCFA'} de votre compte de blocage flexible. Vous disposez de 24h pour recevoir votre argent, après quoi la pénalité de ${VaultService.fmtPercent(rate)} sera retirée du montant et vous recevrez ${_amount > 0 ? VaultService.fmtFcfa(netAmount) : '0 FCFA'}. Vous pouvez aussi annuler la demande durant les 24h d’attente.",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.2,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _canContinue
                      ? () => _onContinue(
                            rate: rate,
                            penaltyAmount: penaltyAmount,
                            netAmount: netAmount,
                          )
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF46D37A),
                    disabledBackgroundColor:
                        const Color(0xFF46D37A).withValues(alpha: 0.30),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    "Continuer",
                    style: TextStyle(
                      fontSize: 14.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onContinue({
    required double rate,
    required int penaltyAmount,
    required int netAmount,
  }) {
    if (!_canContinue) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
        child: ConfirmUnlockPinScreen(
          amount: _amount,
          penaltyRate: rate,
          penaltyAmount: penaltyAmount,
          netAmount: netAmount,
        ),
      ),
    );
  }
}

/* -------------------------- UI WIDGETS -------------------------- */

class _VaultSummaryCompact extends StatelessWidget {
  final int strictFcfa;
  final int flexibleFcfa;

  const _VaultSummaryCompact({
    required this.strictFcfa,
    required this.flexibleFcfa,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryTile(
              title: 'Strict',
              value: VaultService.fmtFcfa(strictFcfa),
              icon: Icons.lock_outline,
              accent: const Color(0xFF8BC6FF),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryTile(
              title: 'Flexible',
              value: VaultService.fmtFcfa(flexibleFcfa),
              icon: Icons.lock_open_rounded,
              accent: const Color(0xFF46D37A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile({
    required String title,
    required String value,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.74),
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocksSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Map<String, dynamic>> items;
  final String emptyLabel;
  final Color accent;
  final bool selectable;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;

  const _LocksSection({
    required this.title,
    required this.icon,
    required this.items,
    required this.emptyLabel,
    required this.accent,
    this.selectable = false,
    this.selectedIndex,
    this.onSelect,
  });

  DateTime? _readDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;

    final text = raw.toString().trim();
    if (text.isEmpty) return null;

    try {
      return DateTime.parse(text).toLocal();
    } catch (_) {
      return null;
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    return '$dd/$mm/$yyyy';
  }

  int _readAmount(Map<String, dynamic> item) {
    final raw = item['amount'] ??
        item['availableAmount'] ??
        item['remainingAmount'] ??
        item['balance'];
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }

  String _readId(Map<String, dynamic> item) {
    return (item['id'] ??
            item['savingsId'] ??
            item['savings_id'] ??
            item['reference'] ??
            '')
        .toString()
        .trim();
  }

  String _readStatus(Map<String, dynamic> item) {
    return (item['status'] ?? '').toString().trim().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.94),
                    fontSize: 13.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text(
              emptyLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.58),
                fontSize: 12,
              ),
            )
          else
            Column(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final amount = _readAmount(item);
                final savingsId = _readId(item);
                final status = _readStatus(item);
                final unlockAt = _readDate(
                  item['pendingReleaseAt'] ??
                      item['releaseDate'] ??
                      item['unlockAt'],
                );
                final selected = selectedIndex == index;

                return Padding(
                  padding: EdgeInsets.only(
                      bottom: index == items.length - 1 ? 0 : 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: selectable && onSelect != null
                        ? () => onSelect!(index)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.14)
                            : Colors.black.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? accent.withValues(alpha: 0.50)
                              : Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (selectable) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 18,
                                color: selected ? accent : Colors.white54,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  savingsId.isNotEmpty ? savingsId : 'Blocage',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.6,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Déblocage : ${_formatDate(unlockAt)}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.70),
                                    fontSize: 11.2,
                                  ),
                                ),
                                if (status.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Statut : $status',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.56),
                                      fontSize: 10.8,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            VaultService.fmtFcfa(amount),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.6,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}

class _PenaltyCompact extends StatelessWidget {
  final int amount;
  final double rate;
  final int penaltyAmount;
  final int netAmount;

  const _PenaltyCompact({
    required this.amount,
    required this.rate,
    required this.penaltyAmount,
    required this.netAmount,
  });

  @override
  Widget build(BuildContext context) {
    final amountText = amount <= 0 ? "—" : VaultService.fmtFcfa(amount);
    final penaltyText = amount <= 0
        ? "—"
        : "${VaultService.fmtPercent(rate)}  (-${VaultService.fmtFcfa(penaltyAmount)})";
    final netText = amount <= 0 ? "—" : VaultService.fmtFcfa(netAmount);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        children: [
          _row("Montant demandé", amountText, valueColor: Colors.white),
          const SizedBox(height: 8),
          _row("Pénalité", penaltyText, valueColor: const Color(0xFFFF6B6B)),
          const SizedBox(height: 8),
          Divider(color: Colors.white.withValues(alpha: 0.12), height: 10),
          const SizedBox(height: 6),
          _row(
            "Montant net reçu",
            netText,
            valueColor: const Color(0xFF46D37A),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {required Color valueColor}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor,
              fontSize: 13.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/* -------------------------- HELPERS -------------------------- */

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
