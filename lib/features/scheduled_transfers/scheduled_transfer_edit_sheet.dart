import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:distribpay/features/dashboard/widgets/dashboard_overlay_shared.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfer_api_service.dart';
import 'package:distribpay/features/transactions/transactions_api_service.dart';

class ScheduledTransferEditSheet extends StatefulWidget {
  final ScheduledTransferItem item;

  const ScheduledTransferEditSheet({
    super.key,
    required this.item,
  });

  @override
  State<ScheduledTransferEditSheet> createState() =>
      _ScheduledTransferEditSheetState();
}

class _ScheduledTransferEditSheetState
    extends State<ScheduledTransferEditSheet> {
  static const Color _violet = Color(0xFF8F6CFF);
  static const Color _violet2 = Color(0xFF6F5BFF);
  static const Color _fieldBg = Color(0xFF0D0E12);

  late int _tab;
  late final TextEditingController _dpCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _reasonCtrl;

  DateTime? _date;
  bool _submitting = false;
  bool _previewLoading = false;
  String? _error;
  String? _previewError;
  Timer? _debounce;
  _RectifyRecipientPreview? _beneficiary;

  @override
  void initState() {
    super.initState();

    _tab = widget.item.destinationType.trim().toUpperCase() == 'DISTRIBPAY'
        ? 0
        : 1;

    _dpCtrl = TextEditingController(
      text: _stripDpPrefix(widget.item.toDpId ?? ''),
    );
    _mobileCtrl = TextEditingController(
      text: widget.item.toMobileNumber ?? '',
    );
    _reasonCtrl = TextEditingController(
      text: widget.item.description,
    );
    _date = widget.item.executeAt;

    _dpCtrl.addListener(_onDpChanged);

    if (_tab == 0 && (widget.item.toDpId ?? '').trim().isNotEmpty) {
      final fullDpId = _normalizeDpId(widget.item.toDpId ?? '');
      _beneficiary = _RectifyRecipientPreview(
        name: widget.item.beneficiaryName.isEmpty
            ? fullDpId
            : widget.item.beneficiaryName,
        dpId: fullDpId,
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _dpCtrl.removeListener(_onDpChanged);
    _dpCtrl.dispose();
    _mobileCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  bool get _isDp => _tab == 0;

  bool get _canSubmit {
    if (_submitting || _previewLoading || _date == null) return false;

    if (_isDp) {
      return _beneficiary != null;
    }

    return RegExp(r'^\+?\d{8,15}$')
        .hasMatch(_mobileCtrl.text.replaceAll(RegExp(r'[^\d+]'), '').trim());
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _date != null && _date!.isAfter(now)
        ? _date!
        : now.add(const Duration(days: 1));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 3650)),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        9,
        0,
        0,
      );
      _error = null;
    });
  }

  void _onDpChanged() {
    if (!mounted) return;

    final normalized = _normalizeDpId(_dpCtrl.text);

    setState(() {
      _previewError = null;
      _beneficiary = null;
      _error = null;
    });

    _debounce?.cancel();

    if (!_isDp || !_canPreviewRecipient(normalized)) return;

    _debounce = Timer(const Duration(milliseconds: 450), () {
      _loadBeneficiary(normalized);
    });
  }

  Future<void> _loadBeneficiary(String normalizedDpId) async {
    final expected = normalizedDpId.trim().toUpperCase();
    if (!_canPreviewRecipient(expected)) return;

    setState(() {
      _previewLoading = true;
      _previewError = null;
      _beneficiary = null;
    });

    try {
      final preview = await TransactionsApiService.previewInternalTransfer(
        toDpId: expected,
      );

      final current = _normalizeDpId(_dpCtrl.text);
      if (!mounted || current != expected) return;

      final rawBeneficiary =
          preview['beneficiary'] ?? preview['group'] ?? preview['recipient'];

      if (rawBeneficiary is! Map) {
        throw Exception('RECEIVER_NOT_FOUND');
      }

      final map = Map<String, dynamic>.from(rawBeneficiary);

      final nestedGroup = map['group'] is Map
          ? Map<String, dynamic>.from(map['group'])
          : <String, dynamic>{};

      final name = (map['name'] ??
              map['displayName'] ??
              map['groupName'] ??
              map['group_name'] ??
              nestedGroup['name'] ??
              nestedGroup['groupName'] ??
              nestedGroup['group_name'] ??
              '')
          .toString()
          .trim();

      final dpId = (map['dp_id'] ??
              map['dpId'] ??
              map['groupId'] ??
              map['group_id'] ??
              nestedGroup['dp_id'] ??
              nestedGroup['dpId'] ??
              nestedGroup['groupId'] ??
              nestedGroup['group_id'] ??
              expected)
          .toString()
          .trim()
          .toUpperCase();

      if (name.isEmpty || dpId.isEmpty) {
        throw Exception('RECEIVER_NOT_FOUND');
      }

      setState(() {
        _beneficiary = _RectifyRecipientPreview(
          name: name,
          dpId: dpId,
        );
        _previewLoading = false;
        _previewError = null;
      });
    } catch (e) {
      final current = _normalizeDpId(_dpCtrl.text);
      if (!mounted || current != expected) return;

      setState(() {
        _previewLoading = false;
        _beneficiary = null;
        _previewError = _readPreviewErrorMessage(e);
      });
    }
  }

  String _readPreviewErrorMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw.contains('RECEIVER_NOT_FOUND')) {
      return 'Destinataire ou groupe introuvable.';
    }
    if (raw.contains('RECEIVER_INACTIVE')) {
      return 'Le destinataire est inactif.';
    }
    if (raw.contains('SELF_TRANSFER')) {
      return 'Tu ne peux pas programmer un transfert vers toi-même.';
    }
    if (raw.contains('REQUEST_TIMEOUT')) {
      return 'Vérification expirée. Réessaie.';
    }
    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }
    if (raw.contains('SESSION_EXPIRED') || raw.contains('UNAUTHENTICATED')) {
      return 'Session expirée. Reconnecte-toi.';
    }

    return 'Impossible de vérifier le destinataire.';
  }

  Future<void> _submit() async {
    if (!_canSubmit || _date == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ScheduledTransferApiService.editScheduledTransfer(
        transferId: widget.item.id,
        newDestinationType: _isDp ? 'DISTRIBPAY' : 'MOBILE_MONEY',
        newToDpId: _isDp ? _beneficiary!.dpId : null,
        newToMobileNumber: _isDp
            ? null
            : _mobileCtrl.text.replaceAll(RegExp(r'[^\d+]'), '').trim(),
        newExecuteAt: _date,
        newDescription: _reasonCtrl.text.trim(),
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Programmation rectifiée avec succès.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = ScheduledTransferApiService.getScheduleErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _deco({
    required String hint,
    String? helperText,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helperText,
      helperStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.40),
        fontSize: 9.4,
      ),
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.30),
        fontSize: 12,
      ),
      filled: true,
      fillColor: _fieldBg,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.04),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.04),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
    );
  }

  String _formatDateOnly(DateTime dt) {
    final d = dt.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  String _stripDpPrefix(String value) {
    final raw = value.trim().toUpperCase();
    if (raw.startsWith('DP-')) return raw.substring(3);
    if (raw.startsWith('GRP-')) return raw.substring(4);
    return raw;
  }

  bool _isUserDpId(String value) {
    return RegExp(r'^DP-[A-Z0-9]{7}$').hasMatch(value.trim().toUpperCase());
  }

  bool _isGroupDpId(String value) {
    return RegExp(r'^GRP-[A-Z0-9]{8}$').hasMatch(value.trim().toUpperCase());
  }

  bool _isShortUserId(String value) {
    return RegExp(r'^[A-Z0-9]{7}$').hasMatch(value.trim().toUpperCase());
  }

  bool _isShortGroupId(String value) {
    return RegExp(r'^[A-Z0-9]{8}$').hasMatch(value.trim().toUpperCase());
  }

  bool _canPreviewRecipient(String value) {
    final normalized = value.trim().toUpperCase();
    return _isUserDpId(normalized) || _isGroupDpId(normalized);
  }

  String _normalizeDpId(String raw) {
    final value = raw.trim().toUpperCase().replaceAll(' ', '');

    if (value.isEmpty) return '';

    if (_isUserDpId(value) || _isGroupDpId(value)) {
      return value;
    }

    if (_isShortUserId(value)) {
      return 'DP-$value';
    }

    if (_isShortGroupId(value)) {
      return 'GRP-$value';
    }

    return value;
  }

  @override
  Widget build(BuildContext context) {
    return DashboardActionCard(
      title: 'Rectifier la programmation',
      icon: Icons.edit_calendar_rounded,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: const Color(0xFF202028),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _RectifyTabButton(
                    label: 'DistribPay',
                    active: _tab == 0,
                    onTap: () {
                      setState(() {
                        _tab = 0;
                        _error = null;
                        _previewError = null;
                        _mobileCtrl.clear();
                      });

                      final normalized = _normalizeDpId(_dpCtrl.text);
                      if (_canPreviewRecipient(normalized)) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 150),
                          () => _loadBeneficiary(normalized),
                        );
                      }
                    },
                  ),
                ),
                Expanded(
                  child: _RectifyTabButton(
                    label: 'Mobile Money',
                    active: _tab == 1,
                    onTap: () {
                      setState(() {
                        _tab = 1;
                        _error = null;
                        _previewError = null;
                        _beneficiary = null;
                        _previewLoading = false;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_isDp) ...[
            TextField(
              controller: _dpCtrl,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                UpperCaseTextFormatter(),
                FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9-]')),
                LengthLimitingTextInputFormatter(12),
              ],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
              decoration: _deco(
                hint: '3EACK0Q ou GRP-CB3B371D',
                helperText: 'Utilisateur DistribPay ou groupe',
              ),
            ),
            if (_previewLoading) ...[
              const SizedBox(height: 6),
              Text(
                'Vérification du bénéficiaire...',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.58),
                  fontSize: 10,
                ),
              ),
            ],
            if (_beneficiary != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_beneficiary!.displayName} • ${_beneficiary!.dpId}',
                  style: const TextStyle(
                    color: Color(0xFF83E685),
                    fontSize: 10.4,
                  ),
                ),
              ),
            ],
            if (_previewError != null && _previewError!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _previewError!,
                  style: const TextStyle(
                    color: Color(0xFFFFB0B0),
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ] else ...[
            TextField(
              controller: _mobileCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
                LengthLimitingTextInputFormatter(16),
              ],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
              decoration: _deco(
                hint: '+2290197000000',
                helperText: 'Tu peux corriger le numéro destinataire',
              ),
            ),
          ],
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _submitting ? null : _pickDate,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: _fieldBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.68),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _date == null
                          ? 'Choisir une date'
                          : _formatDateOnly(_date!),
                      style: TextStyle(
                        color: _date == null
                            ? Colors.white.withValues(alpha: 0.36)
                            : Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reasonCtrl,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
            decoration: _deco(
              hint: 'Motif',
              helperText: 'Tu peux corriger le motif',
            ),
          ),
          if (_error != null && _error!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.16),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFFFC1C1),
                  fontSize: 10.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _canSubmit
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
                onPressed: _canSubmit ? _submit : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 15,
                        width: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Enregistrer la rectification',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                          fontSize: 12.4,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RectifyRecipientPreview {
  final String name;
  final String dpId;

  const _RectifyRecipientPreview({
    required this.name,
    required this.dpId,
  });

  String get displayName => name;
}

class _RectifyTabButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RectifyTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: active
              ? const LinearGradient(
                  colors: [
                    Color(0xFF8F6CFF),
                    Color(0xFF6F5BFF),
                  ],
                )
              : null,
          color: active ? null : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.68),
            fontSize: 10.8,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
