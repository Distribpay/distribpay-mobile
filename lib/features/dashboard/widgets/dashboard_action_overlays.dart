import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:distribpay/features/dashboard/widgets/dashboard_overlay_shared.dart';
import 'package:distribpay/features/funds/vault/vault_service.dart';
import 'package:distribpay/features/receive/receive_api_service.dart';
import 'package:distribpay/features/transactions/transactions_api_service.dart';

/// ======================================================
/// ✅ OVERLAY : Recevoir
/// ======================================================
class ReceiveActionOverlay extends StatefulWidget {
  const ReceiveActionOverlay({super.key});

  @override
  State<ReceiveActionOverlay> createState() => _ReceiveActionOverlayState();
}

class _ReceiveActionOverlayState extends State<ReceiveActionOverlay> {
  int _step = 0;

  final _amountCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  String? _errorText;
  bool _submitting = false;
  bool _hidePin = true;

  String? _qrImageDataUrl;
  String? _requestId;
  String? _shortId;
  String? _requesterName;
  String? _requesterDpId;
  String? _expiresAtIso;
  int _generatedAmount = 0;
  String _generatedReason = '';

  @override
  void dispose() {
    _amountCtrl.dispose();
    _reasonCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  int get _amount => int.tryParse(_amountCtrl.text.trim()) ?? 0;

  bool get _canGenerateQr {
    return _amount > 0 &&
        _reasonCtrl.text.trim().isNotEmpty &&
        _pinCtrl.text.trim().length == 5 &&
        !_submitting;
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 1) {
      return DashboardActionCard(
        title: "Demande de dépôt QR",
        icon: Icons.qr_code_rounded,
        body: _buildQrRequestForm(),
      );
    }

    if (_step == 2) {
      return DashboardActionCard(
        title: "QR de dépôt",
        icon: Icons.qr_code_2_rounded,
        body: _buildQrPreview(),
      );
    }

    if (_step == 3) {
      return DashboardActionCard(
        title: "Recharger mon compte",
        icon: Icons.account_balance_wallet_rounded,
        body: _buildTopUpPlaceholder(),
      );
    }

    return DashboardActionCard(
      title: "Recevoir",
      icon: Icons.south_west_rounded,
      body: _buildReceiveOptions(),
    );
  }

  Widget _buildReceiveOptions() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ReceiveOptionTile(
          icon: Icons.qr_code_rounded,
          title: "Demande de dépôt QR",
          subtitle:
              "Choisis un montant, ajoute un motif, confirme avec ton PIN puis génère un QR à faire scanner.",
          accent: const Color(0xFF4DA3FF),
          onTap: () {
            setState(() {
              _errorText = null;
              _step = 1;
            });
          },
        ),
        const SizedBox(height: 12),
        _ReceiveOptionTile(
          icon: Icons.phone_android_rounded,
          title: "Recharger mon compte",
          subtitle:
              "Recharge future via Mobile Money. L’interface est prête, les APIs seront branchées plus tard.",
          accent: const Color(0xFF8F6CFF),
          onTap: () {
            setState(() {
              _errorText = null;
              _step = 3;
            });
          },
        ),
      ],
    );
  }

  Widget _buildQrRequestForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SectionInfoCard(
          title: "Demande à partager",
          subtitle:
              "Le QR permettra à ton ami de voir le montant, le motif, ton nom et ton ID avant de confirmer.",
          icon: Icons.info_outline_rounded,
        ),
        const SizedBox(height: 12),
        _label("Montant (FCFA)"),
        const SizedBox(height: 6),
        TextField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _inputDeco(
            hint: "2500",
            helperText: "Montant demandé au payeur",
          ),
          onChanged: (_) {
            if (!mounted) return;
            setState(() => _errorText = null);
          },
        ),
        const SizedBox(height: 10),
        _label("Motif"),
        const SizedBox(height: 6),
        TextField(
          controller: _reasonCtrl,
          textInputAction: TextInputAction.next,
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _inputDeco(
            hint: "Participation transport",
            helperText: "Visible par la personne qui va payer",
          ),
          onChanged: (_) {
            if (!mounted) return;
            setState(() => _errorText = null);
          },
        ),
        const SizedBox(height: 10),
        _label("Code PIN"),
        const SizedBox(height: 6),
        TextField(
          controller: _pinCtrl,
          obscureText: _hidePin,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _inputDeco(
            hint: "•••••",
            helperText: "PIN requis pour valider la demande",
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _hidePin = !_hidePin);
              },
              icon: Icon(
                _hidePin
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: Colors.white.withValues(alpha: 0.62),
              ),
            ),
          ),
          onChanged: (_) {
            if (!mounted) return;
            setState(() => _errorText = null);
          },
        ),
        if (_errorText != null && _errorText!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6B6B).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFFF8A8A),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorText!,
                    style: const TextStyle(
                      color: Color(0xFFFFC1C1),
                      fontSize: 11.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () {
                        setState(() {
                          _errorText = null;
                          _step = 0;
                        });
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text("Retour"),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: _canGenerateQr ? _onGenerateQrPressed : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4DA3FF),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      const Color(0xFF4DA3FF).withValues(alpha: 0.35),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        "Générer",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQrPreview() {
    final imageBytes = _decodeQrBytes(_qrImageDataUrl);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF191B20),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 210,
                height: 210,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: imageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          imageBytes,
                          width: 196,
                          height: 196,
                          fit: BoxFit.contain,
                        ),
                      )
                    : const Icon(
                        Icons.qr_code_2_rounded,
                        size: 110,
                        color: Colors.black,
                      ),
              ),
              const SizedBox(height: 16),
              const Text(
                "QR prêt à être scanné",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Veuillez scanner ce code pour confirmer la demande.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.70),
                  fontSize: 12.2,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _step = 1;
                  });
                },
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text("Modifier"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () async {
                  final requestId = (_requestId ?? '').trim();
                  final shortId = (_shortId ?? '').trim();
                  final requesterName = (_requesterName ?? '').trim();
                  final requesterDpId = (_requesterDpId ?? '').trim();

                  Navigator.of(context).pop();

                  await Future<void>.delayed(const Duration(milliseconds: 120));
                  if (!mounted) return;

                  await _showQrSuccessSheet(
                    context,
                    amount: _generatedAmount,
                    reason: _generatedReason,
                    requesterName: requesterName,
                    requesterDpId: requesterDpId,
                    shortId: shortId,
                    requestId: requestId,
                    expiresAtIso: _expiresAtIso ?? '',
                  );
                },
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text("Terminer"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4DA3FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTopUpPlaceholder() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1C22),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 34,
                    width: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 17,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      "Recharger mon compte",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                "Cette section recevra plus tard les APIs Mobile Money (MTN / Moov / autres).",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  height: 1.3,
                  fontSize: 12.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Flux prévu : choix opérateur → numéro → montant → confirmation → callback succès/échec.",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.52),
                  height: 1.3,
                  fontSize: 11.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              setState(() => _step = 0);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text("Retour"),
          ),
        ),
      ],
    );
  }

  Future<void> _onGenerateQrPressed() async {
    final amount = _amount;
    final reason = _reasonCtrl.text.trim();
    final pin = _pinCtrl.text.trim();

    if (amount <= 0) {
      setState(() {
        _errorText = "Entre un montant valide.";
      });
      return;
    }

    if (reason.isEmpty) {
      setState(() {
        _errorText = "Entre un motif.";
      });
      return;
    }

    if (pin.length != 5) {
      setState(() {
        _errorText = "Le code PIN doit contenir 5 chiffres.";
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final result = await ReceiveApiService.createQrDepositRequest(
        amount: amount,
        reason: reason,
        pin: pin,
      );

      if (!mounted) return;

      final requesterRaw = result['requester'];
      final requester = requesterRaw is Map
          ? Map<String, dynamic>.from(requesterRaw)
          : <String, dynamic>{};

      setState(() {
        _generatedAmount = amount;
        _generatedReason = reason;
        _qrImageDataUrl = (result['qrImageDataUrl'] ?? '').toString().trim();
        _requestId = (result['requestId'] ?? '').toString().trim();
        _shortId = (result['shortId'] ?? '').toString().trim();
        _requesterName = (requester['name'] ?? '').toString().trim();
        _requesterDpId = (requester['dp_id'] ?? '').toString().trim();
        _expiresAtIso = (result['expiresAt'] ?? '').toString().trim();
        _submitting = false;
        _step = 2;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _showQrSuccessSheet(
    BuildContext context, {
    required int amount,
    required String reason,
    required String requesterName,
    required String requesterDpId,
    required String shortId,
    required String requestId,
    required String expiresAtIso,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final maxHeight = media.size.height * 0.82;
        final bottomInset = media.viewPadding.bottom;

        Widget detailLine({
          required String label,
          required String value,
          Color? valueColor,
        }) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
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
                  softWrap: true,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    color: valueColor ?? Colors.white,
                    fontSize: 11.6,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          );
        }

        Widget pill({
          required String text,
          required Color accent,
          IconData? icon,
        }) {
          final resolvedAccent = accent == Colors.white ? Colors.white : accent;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: resolvedAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: resolvedAccent.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 13, color: resolvedAccent),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    text,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: resolvedAccent,
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1F2F3B),
                        Color(0xFF15212A),
                        Color(0xFF101820),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFF4DA3FF).withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 28,
                        offset: const Offset(0, 14),
                        color: Colors.black.withValues(alpha: 0.34),
                      ),
                      BoxShadow(
                        blurRadius: 24,
                        offset: const Offset(0, 0),
                        color: const Color(0xFF4DA3FF).withValues(alpha: 0.08),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF2452A8),
                                Color(0xFF1D3E7A),
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0xFF4DA3FF)
                                  .withValues(alpha: 0.22),
                            ),
                            boxShadow: [
                              BoxShadow(
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                                color: const Color(0xFF4DA3FF)
                                    .withValues(alpha: 0.12),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Demande QR générée',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Le QR est prêt à être partagé et scanné pour recevoir le paiement.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.76),
                            fontSize: 12.6,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Column(
                            children: [
                              detailLine(
                                label: 'Montant',
                                value: '${_formatAmount(amount)} FCFA',
                                valueColor: const Color(0xFF83E685),
                              ),
                              if (reason.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Motif',
                                  value: reason.trim(),
                                ),
                              ],
                              if (requesterName.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Nom',
                                  value: requesterName,
                                ),
                              ],
                              if (requesterDpId.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'ID DistribPay',
                                  value: requesterDpId,
                                ),
                              ],
                              if (shortId.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Code',
                                  value: shortId,
                                ),
                              ],
                              if (requestId.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Référence',
                                  value: requestId,
                                ),
                              ],
                              if (expiresAtIso.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Expire',
                                  value: _formatDateTime(expiresAtIso),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            pill(
                              text: '${_formatAmount(amount)} FCFA',
                              accent: const Color(0xFF83E685),
                              icon: Icons.payments_rounded,
                            ),
                            if (shortId.trim().isNotEmpty)
                              pill(
                                text: shortId,
                                accent: Colors.white,
                                icon: Icons.qr_code_rounded,
                              ),
                            if (requesterName.trim().isNotEmpty)
                              pill(
                                text: requesterName,
                                accent: Colors.white,
                                icon: Icons.person_rounded,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(
                                      text: [
                                        'Demande QR générée',
                                        if (requesterName.trim().isNotEmpty)
                                          'Nom: $requesterName',
                                        if (requesterDpId.trim().isNotEmpty)
                                          'ID DistribPay: $requesterDpId',
                                        'Montant: ${_formatAmount(amount)} FCFA',
                                        if (reason.trim().isNotEmpty)
                                          'Motif: ${reason.trim()}',
                                        if (shortId.trim().isNotEmpty)
                                          'Code: $shortId',
                                        if (requestId.trim().isNotEmpty)
                                          'Référence: $requestId',
                                        if (expiresAtIso.trim().isNotEmpty)
                                          'Expire: ${_formatDateTime(expiresAtIso)}',
                                      ].join('\n'),
                                    ),
                                  );

                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text('Confirmation copiée'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: const Text('Copier'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.12),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text(
                                  'Terminer',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2B64D8),
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Uint8List? _decodeQrBytes(String? dataUrl) {
    if (dataUrl == null || dataUrl.trim().isEmpty) return null;

    try {
      final raw = dataUrl.trim();
      final commaIndex = raw.indexOf(',');
      final base64Part = commaIndex >= 0 ? raw.substring(commaIndex + 1) : raw;
      return base64Decode(base64Part);
    } catch (_) {
      return null;
    }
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
      return iso;
    }
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.80),
          fontWeight: FontWeight.w700,
          fontSize: 12.3,
        ),
      ),
    );
  }

  InputDecoration _inputDeco({
    required String hint,
    String? helperText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helperText,
      helperStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.42),
        fontSize: 10.5,
      ),
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
      filled: true,
      fillColor: const Color(0xFF1C1C1E),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      ),
    );
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }
}

class _ReceiveOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _ReceiveOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1C22),
              Color(0xFF151A20),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          boxShadow: [
            BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 6),
              color: Colors.black.withValues(alpha: 0.16),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.14),
                border: Border.all(
                  color: accent.withValues(alpha: 0.26),
                ),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    color: accent.withValues(alpha: 0.10),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 20,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.66),
                      fontSize: 11.2,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.56),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionInfoCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionInfoCard({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF191B20),
            Color(0xFF14171C),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: Icon(
              icon,
              size: 17,
              color: Colors.white.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.60),
                    fontSize: 11.0,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ======================================================
/// ✅ OVERLAY : Bloquer
/// ======================================================
class LockActionOverlay extends StatefulWidget {
  const LockActionOverlay({super.key});

  @override
  State<LockActionOverlay> createState() => _LockActionOverlayState();
}

class _LockActionOverlayState extends State<LockActionOverlay> {
  int _step = 0;
  VaultLockType _type = VaultLockType.strict;

  final _amountCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  DateTime? _unlockDate;
  bool _hidePin = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  int get _amount => int.tryParse(_amountCtrl.text.trim()) ?? 0;

  bool get _canSubmit {
    return _amount > 0 &&
        _unlockDate != null &&
        _pinCtrl.text.trim().length == 5 &&
        !_submitting;
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 1) {
      return DashboardActionCard(
        title: _type == VaultLockType.strict
            ? "Blocage strict"
            : "Blocage flexible",
        icon: _type == VaultLockType.strict
            ? Icons.lock_clock_rounded
            : Icons.shield_moon_rounded,
        body: _buildForm(),
      );
    }

    return DashboardActionCard(
      title: "Bloquer",
      icon: Icons.lock_rounded,
      body: _buildChooser(),
    );
  }

  Widget _buildChooser() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ReceiveOptionTile(
          icon: Icons.lock_clock_rounded,
          title: "Blocage strict",
          subtitle:
              "Les fonds quittent le compte principal, sont verrouillés jusqu’à la date choisie, puis reviennent automatiquement à l’échéance.",
          accent: const Color(0xFF4DA3FF),
          onTap: () {
            setState(() {
              _type = VaultLockType.strict;
              _step = 1;
              _errorText = null;
            });
          },
        ),
        const SizedBox(height: 12),
        _ReceiveOptionTile(
          icon: Icons.shield_moon_rounded,
          title: "Blocage flexible",
          subtitle:
              "Les fonds sont sécurisés avec retour automatique à la date choisie, avec possibilité de déblocage anticipé via le coffre-fort flexible.",
          accent: const Color(0xFF8F6CFF),
          onTap: () {
            setState(() {
              _type = VaultLockType.flexible;
              _step = 1;
              _errorText = null;
            });
          },
        ),
      ],
    );
  }

  Widget _buildForm() {
    final isStrict = _type == VaultLockType.strict;
    final typeLabel = isStrict ? "strict" : "flexible";
    final accent = isStrict ? const Color(0xFF4DA3FF) : const Color(0xFF8F6CFF);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SectionInfoCard(
          title: isStrict ? "Blocage inviolable" : "Blocage souple",
          subtitle: isStrict
              ? "Le montant sera transféré vers le compte de blocage strict, inaccessible jusqu’à la date choisie, puis reversé automatiquement sur le compte principal."
              : "Le montant sera transféré vers le compte de blocage flexible, protégé jusqu’à la date choisie, avec possibilité de demande de déblocage anticipé depuis le coffre-fort.",
          icon: isStrict ? Icons.lock_clock_rounded : Icons.shield_moon_rounded,
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accent.withValues(alpha: 0.20),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isStrict
                      ? "Déblocage anticipé impossible. Les fonds restent totalement indisponibles avant l’échéance."
                      : "Le déblocage anticipé n’est pas fait ici. Il s’initie plus tard depuis l’écran “Votre coffre-fort”, avec délai d’attente et pénalité.",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 11.2,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _overlayLabel("Montant à bloquer (FCFA)"),
        const SizedBox(height: 6),
        TextField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _overlayInputDeco(
            hint: "15000",
            helperText: "Montant à transférer dans le coffre $typeLabel",
          ),
          onChanged: (_) {
            if (!mounted) return;
            setState(() => _errorText = null);
          },
        ),
        const SizedBox(height: 10),
        _overlayLabel("Date de déblocage"),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _submitting ? null : _pickUnlockDate,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  color: accent.withValues(alpha: 0.92),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _unlockDate == null
                        ? "Choisir une date"
                        : _formatDateOnly(_unlockDate!),
                    style: TextStyle(
                      color: _unlockDate == null
                          ? Colors.white.withValues(alpha: 0.40)
                          : Colors.white,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _overlayLabel("Code PIN"),
        const SizedBox(height: 6),
        TextField(
          controller: _pinCtrl,
          obscureText: _hidePin,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _overlayInputDeco(
            hint: "•••••",
            helperText: "PIN requis pour confirmer le blocage",
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _hidePin = !_hidePin);
              },
              icon: Icon(
                _hidePin
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: Colors.white.withValues(alpha: 0.62),
              ),
            ),
          ),
          onChanged: (_) {
            if (!mounted) return;
            setState(() => _errorText = null);
          },
        ),
        if (_errorText != null && _errorText!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6B6B).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.18),
              ),
            ),
            child: Text(
              _errorText!,
              style: const TextStyle(
                color: Color(0xFFFFC1C1),
                fontSize: 11.8,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () {
                        setState(() {
                          _step = 0;
                          _errorText = null;
                        });
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text("Retour"),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: _canSubmit ? _submitLock : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: accent.withValues(alpha: 0.35),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        "Confirmer",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickUnlockDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 3650)),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _unlockDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        23,
        59,
        59,
      );
      _errorText = null;
    });
  }

  Future<void> _submitLock() async {
    final amount = _amount;
    final pin = _pinCtrl.text.trim();
    final unlockAt = _unlockDate;

    if (amount <= 0) {
      setState(() => _errorText = "Entre un montant valide.");
      return;
    }

    if (unlockAt == null) {
      setState(() => _errorText = "Choisis une date de déblocage.");
      return;
    }

    if (pin.length != 5) {
      setState(() => _errorText = "Le code PIN doit contenir 5 chiffres.");
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final vault = context.read<VaultService>();

      if (_type == VaultLockType.strict) {
        await vault.createStrictLock(
          amount: amount,
          unlockAt: unlockAt,
          pin: pin,
        );
      } else {
        await vault.createFlexibleLock(
          amount: amount,
          unlockAt: unlockAt,
          pin: pin,
        );
      }

      if (!mounted) return;

      Navigator.of(context).pop(true);

      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;

      await _showLockSuccessSheet(
        context,
        amount: amount,
        unlockAt: unlockAt,
        isStrict: _type == VaultLockType.strict,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _showLockSuccessSheet(
    BuildContext context, {
    required int amount,
    required DateTime unlockAt,
    required bool isStrict,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final bottomInset = media.viewPadding.bottom;
        final lockTypeLabel = isStrict ? 'Blocage strict' : 'Blocage flexible';
        final subtitle = isStrict
            ? 'Vos fonds ont été sécurisés avec un déblocage automatique à la date choisie.'
            : 'Vos fonds ont été sécurisés dans le coffre flexible avec possibilité de demande anticipée plus tard.';

        Widget detailLine({
          required String label,
          required String value,
          Color? valueColor,
        }) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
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
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          );
        }

        Widget pill({
          required String text,
          required Color accent,
          IconData? icon,
        }) {
          final resolvedAccent = accent == Colors.white ? Colors.white : accent;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: resolvedAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: resolvedAccent.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 13, color: resolvedAccent),
                  const SizedBox(width: 5),
                ],
                Text(
                  text,
                  style: TextStyle(
                    color: resolvedAccent,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          );
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1F2F3B),
                    Color(0xFF15212A),
                    Color(0xFF101820),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: const Color(0xFF56E784).withValues(alpha: 0.16),
                ),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                    color: Colors.black.withValues(alpha: 0.34),
                  ),
                  BoxShadow(
                    blurRadius: 24,
                    offset: const Offset(0, 0),
                    color: const Color(0xFF56E784).withValues(alpha: 0.08),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF1E4B32),
                            Color(0xFF123322),
                          ],
                        ),
                        border: Border.all(
                          color:
                              const Color(0xFF56E784).withValues(alpha: 0.20),
                        ),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                            color:
                                const Color(0xFF56E784).withValues(alpha: 0.12),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: Color(0xFF56E784),
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '$lockTypeLabel créé',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: 12.6,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        children: [
                          detailLine(
                            label: 'Type',
                            value: lockTypeLabel,
                          ),
                          const SizedBox(height: 9),
                          detailLine(
                            label: 'Montant',
                            value: '${_formatAmount(amount)} FCFA',
                            valueColor: const Color(0xFF56E784),
                          ),
                          const SizedBox(height: 9),
                          detailLine(
                            label: 'Déblocage',
                            value: _formatDateOnly(unlockAt),
                          ),
                          const SizedBox(height: 9),
                          detailLine(
                            label: 'Mode',
                            value: isStrict
                                ? 'Automatique uniquement'
                                : 'Automatique + anticipé',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        pill(
                          text: '${_formatAmount(amount)} FCFA',
                          accent: const Color(0xFF56E784),
                          icon: Icons.savings_rounded,
                        ),
                        pill(
                          text: lockTypeLabel,
                          accent: Colors.white,
                          icon: isStrict
                              ? Icons.lock_clock_rounded
                              : Icons.shield_moon_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text(
                          'Terminer',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2B64D8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _overlayLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.80),
          fontWeight: FontWeight.w700,
          fontSize: 12.3,
        ),
      ),
    );
  }

  InputDecoration _overlayInputDeco({
    required String hint,
    String? helperText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helperText,
      helperStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.42),
        fontSize: 10.5,
      ),
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
      filled: true,
      fillColor: const Color(0xFF1C1C1E),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      ),
    );
  }

  String _formatDateOnly(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    return '$dd/$mm/$yyyy';
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }
}

/// ======================================================
/// ✅ OVERLAY : Envoyer
/// ======================================================
class SendActionOverlay extends StatefulWidget {
  const SendActionOverlay({super.key});

  @override
  State<SendActionOverlay> createState() => _SendActionOverlayState();
}

class _SendActionOverlayState extends State<SendActionOverlay> {
  int tab = 0;

  final _toDpIdCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  bool _submitting = false;
  String? _errorText;

  bool _previewLoading = false;
  String? _previewError;
  _TransferBeneficiaryPreview? _beneficiary;
  Timer? _previewDebounce;

  bool get _canSubmit {
    final recipient = _normalizeRecipientId(_toDpIdCtrl.text);
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;

    return recipient.length >= 6 &&
        amount > 0 &&
        !_submitting &&
        !_previewLoading &&
        _beneficiary != null;
  }

  @override
  void initState() {
    super.initState();
    _toDpIdCtrl.addListener(_onRecipientChanged);
    _amountCtrl.addListener(_refreshUi);
    _descCtrl.addListener(_refreshUi);
  }

  @override
  void dispose() {
    _previewDebounce?.cancel();

    _toDpIdCtrl.removeListener(_onRecipientChanged);
    _amountCtrl.removeListener(_refreshUi);
    _descCtrl.removeListener(_refreshUi);

    _toDpIdCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _refreshUi() {
    if (!mounted) return;
    setState(() {
      _errorText = null;
    });
  }

  void _onRecipientChanged() {
    if (!mounted) return;

    final raw = _normalizeRecipientId(_toDpIdCtrl.text);

    setState(() {
      _errorText = null;
      _previewError = null;
      _beneficiary = null;
    });

    _previewDebounce?.cancel();

    if (raw.length < 6) return;

    _previewDebounce = Timer(const Duration(milliseconds: 450), () {
      _loadBeneficiaryPreview(raw);
    });
  }

  Future<void> _loadBeneficiaryPreview(String recipientId) async {
    final expected = recipientId.trim().toUpperCase();
    if (expected.length < 6) return;

    setState(() {
      _previewLoading = true;
      _previewError = null;
      _beneficiary = null;
    });

    try {
      final preview = await TransactionsApiService.previewInternalTransfer(
        toDpId: expected,
      );

      final current = _normalizeRecipientId(_toDpIdCtrl.text);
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

      final firstName =
          (map['first_name'] ?? map['firstName'] ?? '').toString().trim();
      final lastName =
          (map['last_name'] ?? map['lastName'] ?? '').toString().trim();

      if (name.isEmpty || dpId.isEmpty) {
        throw Exception('RECEIVER_NOT_FOUND');
      }
      setState(() {
        _beneficiary = _TransferBeneficiaryPreview(
          name: name,
          dpId: dpId,
          firstName: firstName,
          lastName: lastName,
        );
        _previewLoading = false;
        _previewError = null;
      });
    } catch (e) {
      final current = _normalizeRecipientId(_toDpIdCtrl.text);
      if (!mounted || current != expected) return;

      setState(() {
        _previewLoading = false;
        _beneficiary = null;
        _previewError = _readPreviewErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashboardActionCard(
      title: "Envoyer",
      icon: Icons.north_east,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DashboardSegmentedTabs(
            left: "DistribPay",
            right: "Mobile Money",
            value: tab,
            onChanged: (v) => setState(() {
              tab = v;
              _errorText = null;
            }),
          ),
          const SizedBox(height: 12),
          if (tab == 0) _buildInternal() else _buildMomo(),
        ],
      ),
    );
  }

  Widget _buildInternal() {
    final previewId = _normalizeRecipientId(_toDpIdCtrl.text);
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final isGroupRecipient = _isGroupRecipient(_toDpIdCtrl.text);
    final hasPreviewCard = previewId.isNotEmpty ||
        amount > 0 ||
        _previewLoading ||
        _beneficiary != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF191B20),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Transfert instantané",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontWeight: FontWeight.w700,
                  fontSize: 12.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Envoi sécurisé entre comptes DistribPay.",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.56),
                  fontSize: 11.3,
                  fontWeight: FontWeight.w400,
                ),
              ),
              if (hasPreviewCard) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.04),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 34,
                        width: 34,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFF4DA3FF), Color(0xFF8F6CFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Text(
                          isGroupRecipient ? 'GRP' : 'DP',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildBeneficiaryPreviewText(previewId),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        amount > 0 ? '${_formatAmount(amount)} FCFA' : '—',
                        style: TextStyle(
                          color:
                              const Color(0xFF83E685).withValues(alpha: 0.96),
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _label("ID destinataire"),
        const SizedBox(height: 6),
        TextField(
          controller: _toDpIdCtrl,
          textCapitalization: TextCapitalization.characters,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            UpperCaseTextFormatter(),
            FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9-]')),
            LengthLimitingTextInputFormatter(12),
          ],
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _inputDeco(
            hint: "DP-3EACK0Q ou GRP-CB3B371D",
            helperText: "Utilisateur DistribPay ou groupe",
          ),
        ),
        if (_previewError != null && _previewError!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _previewError!,
              style: const TextStyle(
                color: Color(0xFFFFB0B0),
                fontSize: 10.8,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        _label("Montant (FCFA)"),
        const SizedBox(height: 6),
        TextField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _inputDeco(
            hint: "5000",
            helperText: "Saisis uniquement des chiffres",
          ),
        ),
        const SizedBox(height: 10),
        _label("Description (optionnel)"),
        const SizedBox(height: 6),
        TextField(
          controller: _descCtrl,
          textInputAction: TextInputAction.done,
          style: const TextStyle(color: Colors.white, fontSize: 13.2),
          decoration: _inputDeco(
            hint: "remboursement",
            helperText: "Visible dans l’historique de transaction",
          ),
        ),
        if (_errorText != null && _errorText!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6B6B).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFFF8A8A),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorText!,
                    style: const TextStyle(
                      color: Color(0xFFFFC1C1),
                      fontSize: 11.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _canSubmit
                  ? const Color(0xFF4DA3FF)
                  : const Color(0xFF4DA3FF).withValues(alpha: 0.35),
              disabledBackgroundColor:
                  const Color(0xFF4DA3FF).withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: _canSubmit ? 6 : 0,
            ),
            onPressed: _canSubmit ? _onContinueInternal : null,
            child: _submitting
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Envoi en cours...",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.96),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  )
                : Text(
                    _previewLoading
                        ? "Vérification du destinataire..."
                        : "Continuer",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildBeneficiaryPreviewText(String previewId) {
    final normalizedPreviewId = _normalizeRecipientId(previewId);
    if (_previewLoading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            normalizedPreviewId.isEmpty ? 'DP-… ou GRP-…' : normalizedPreviewId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Vérification du bénéficiaire...',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 10.8,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      );
    }

    if (_beneficiary != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _beneficiary!.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _beneficiary!.dpId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 10.8,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          previewId.isEmpty
              ? 'DP-… ou GRP-…'
              : _normalizeRecipientId(previewId),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Nom du bénéficiaire affiché ici',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.60),
            fontSize: 10.8,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildMomo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A1C22),
            Color(0xFF15181E),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF8F6CFF).withValues(alpha: 0.14),
                  border: Border.all(
                    color: const Color(0xFF8F6CFF).withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.phone_android_rounded,
                  size: 17,
                  color: Color(0xFFBBA9FF),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "Mobile Money bientôt disponible",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            "Cette section sera branchée après les routes backend MoMo (MTN / Moov), les plafonds et les validations opérateur.",
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              height: 1.3,
              fontSize: 12.0,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onContinueInternal() async {
    final rawRecipient = _toDpIdCtrl.text.trim();
    final normalizedRecipient = _normalizeRecipientId(rawRecipient);
    final amountStr = _amountCtrl.text.trim();
    final desc = _descCtrl.text.trim();

    if (normalizedRecipient.isEmpty) {
      setState(() {
        _errorText = "Entre un ID valide (ex: DP-3EACK0Q ou GRP-CB3B371D).";
      });
      return;
    }

    final amount = int.tryParse(amountStr) ?? 0;
    if (amount <= 0) {
      setState(() {
        _errorText = "Entre un montant valide.";
      });
      return;
    }

    if (_beneficiary == null) {
      setState(() {
        _errorText = "Le destinataire doit être vérifié avant l’envoi.";
      });
      return;
    }

    final approved = await _showTransferPreviewDialog(
      context,
      beneficiary: _beneficiary!,
      amount: amount,
      description: desc,
    );

    if (approved != true) return;

    final pin = await _askPin(context);
    if (pin == null) return;

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final result = await TransactionsApiService.sendInternalTransfer(
        toDpId: normalizedRecipient,
        amount: amount,
        pin: pin,
        description: desc,
      );

      if (!mounted) return;

      final reference = (result['reference'] ?? '').toString().trim();
      final beneficiaryName =
          (result['to_name'] ?? _beneficiary?.displayName ?? '')
              .toString()
              .trim();
      final beneficiaryDpId =
          (result['to_dp_id'] ?? _beneficiary?.dpId ?? normalizedRecipient)
              .toString()
              .trim();

      Navigator.of(context).pop(true);

      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;

      await _showTransferSuccessSheet(
        context,
        amount: amount,
        beneficiaryName: beneficiaryName,
        beneficiaryDpId: beneficiaryDpId,
        reference: reference,
        description: desc,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = TransactionsApiService.getTransferErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Future<void> _showTransferSuccessSheet(
    BuildContext context, {
    required int amount,
    required String beneficiaryName,
    required String beneficiaryDpId,
    required String reference,
    required String description,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final maxHeight = media.size.height * 0.82;
        final bottomInset = media.viewPadding.bottom;

        Widget detailLine({
          required String label,
          required String value,
          Color? valueColor,
        }) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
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
                  softWrap: true,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    color: valueColor ?? Colors.white,
                    fontSize: 11.6,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          );
        }

        Widget pill({
          required String text,
          required Color accent,
          IconData? icon,
        }) {
          final resolvedAccent = accent == Colors.white ? Colors.white : accent;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: resolvedAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: resolvedAccent.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 13, color: resolvedAccent),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    text,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: resolvedAccent,
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1F2F3B),
                        Color(0xFF15212A),
                        Color(0xFF101820),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFF56E784).withValues(alpha: 0.16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 28,
                        offset: const Offset(0, 14),
                        color: Colors.black.withValues(alpha: 0.34),
                      ),
                      BoxShadow(
                        blurRadius: 24,
                        offset: const Offset(0, 0),
                        color: const Color(0xFF56E784).withValues(alpha: 0.08),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF1E4B32),
                                Color(0xFF123322),
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0xFF56E784)
                                  .withValues(alpha: 0.20),
                            ),
                            boxShadow: [
                              BoxShadow(
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                                color: const Color(0xFF56E784)
                                    .withValues(alpha: 0.12),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF56E784),
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Transfert envoyé',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          beneficiaryName.isNotEmpty
                              ? 'Votre transfert a bien été confirmé.'
                              : 'Votre transfert a bien été envoyé.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.76),
                            fontSize: 12.6,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Column(
                            children: [
                              detailLine(
                                label: 'Montant',
                                value: '${_formatAmount(amount)} FCFA',
                                valueColor: const Color(0xFF56E784),
                              ),
                              if (beneficiaryName.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Bénéficiaire',
                                  value: beneficiaryName,
                                ),
                              ],
                              if (beneficiaryDpId.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'ID DistribPay',
                                  value: beneficiaryDpId,
                                ),
                              ],
                              if (description.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Motif',
                                  value: description.trim(),
                                ),
                              ],
                              if (reference.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                detailLine(
                                  label: 'Référence',
                                  value: reference,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            pill(
                              text: '${_formatAmount(amount)} FCFA',
                              accent: const Color(0xFF56E784),
                              icon: Icons.payments_rounded,
                            ),
                            if (beneficiaryDpId.trim().isNotEmpty)
                              pill(
                                text: beneficiaryDpId,
                                accent: Colors.white,
                                icon: Icons.badge_rounded,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(
                                      text: [
                                        'Transfert envoyé',
                                        if (beneficiaryName.trim().isNotEmpty)
                                          'Bénéficiaire: $beneficiaryName',
                                        if (beneficiaryDpId.trim().isNotEmpty)
                                          'ID DistribPay: $beneficiaryDpId',
                                        'Montant: ${_formatAmount(amount)} FCFA',
                                        if (description.trim().isNotEmpty)
                                          'Motif: ${description.trim()}',
                                        if (reference.trim().isNotEmpty)
                                          'Référence: $reference',
                                      ].join('\n'),
                                    ),
                                  );

                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text('Confirmation copiée'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: const Text('Copier'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.12),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text(
                                  'Terminer',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2B64D8),
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _showTransferPreviewDialog(
    BuildContext context, {
    required _TransferBeneficiaryPreview beneficiary,
    required int amount,
    required String description,
  }) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return DashboardActionOverlayShell(
          maxWidth: 320,
          margin: const EdgeInsets.all(24),
          blurSigma: 6.0,
          child: DashboardActionCard(
            title: "Vérifier le transfert",
            icon: Icons.verified_user_outlined,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF191B20),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Bénéficiaire",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 11.2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        beneficiary.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        beneficiary.dpId,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.68),
                          fontSize: 11.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF191B20),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Column(
                    children: [
                      DashboardPreviewDetailLine(
                        label: 'Montant',
                        value: '${_formatAmount(amount)} FCFA',
                        valueColor: const Color(0xFF83E685),
                      ),
                      if (description.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        DashboardPreviewDetailLine(
                          label: 'Motif',
                          value: description.trim(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text("Annuler"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4DA3FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "Continuer",
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _askPin(BuildContext context) async {
    final ctrl = TextEditingController();
    String? out;
    bool hidden = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return DashboardActionOverlayShell(
              maxWidth: 300,
              margin: const EdgeInsets.all(26),
              blurSigma: 6.0,
              child: DashboardActionCard(
                title: "Confirmer PIN",
                icon: Icons.lock_outline,
                body: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "PIN",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontWeight: FontWeight.w700,
                          fontSize: 12.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ctrl,
                      obscureText: hidden,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.2,
                      ),
                      decoration: InputDecoration(
                        hintText: "•••••",
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF1C1C1E),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setLocalState(() => hidden = !hidden);
                          },
                          icon: Icon(
                            hidden
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: Colors.white.withValues(alpha: 0.62),
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text("Annuler"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final v = ctrl.text.trim();
                              if (v.length != 5) return;
                              out = v;
                              Navigator.of(context).pop();
                            },
                            child: const Text("Confirmer"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    ctrl.dispose();
    return out;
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

  bool _isGroupRecipient(String raw) {
    final normalized = _normalizeRecipientId(raw);
    return normalized.startsWith('GRP-');
  }

  String _normalizeRecipientId(String raw) {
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

  String _readPreviewErrorMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw.contains('RECEIVER_NOT_FOUND')) {
      return 'Destinataire ou groupe introuvable.';
    }
    if (raw.contains('RECEIVER_INACTIVE')) {
      return 'Le destinataire est inactif.';
    }
    if (raw.contains('SELF_TRANSFER')) {
      return 'Tu ne peux pas t’envoyer à toi-même.';
    }
    if (raw.contains('UNAUTHENTICATED') || raw.contains('SESSION_EXPIRED')) {
      return 'Session expirée. Reconnecte-toi.';
    }
    if (raw.contains('REQUEST_TIMEOUT')) {
      return 'Vérification expirée. Réessaie.';
    }
    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    return 'Impossible de vérifier le destinataire.';
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.80),
          fontWeight: FontWeight.w700,
          fontSize: 12.3,
        ),
      ),
    );
  }

  InputDecoration _inputDeco({
    required String hint,
    String? prefixText,
    String? helperText,
  }) {
    return InputDecoration(
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
      ),
      hintText: hint,
      helperText: helperText,
      helperStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.42),
        fontSize: 10.5,
      ),
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
      filled: true,
      fillColor: const Color(0xFF1C1C1E),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      ),
    );
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }
}

/// ======================================================
/// ✅ Preview bénéficiaire
/// ======================================================
class _TransferBeneficiaryPreview {
  final String name;
  final String dpId;
  final String firstName;
  final String lastName;

  const _TransferBeneficiaryPreview({
    required this.name,
    required this.dpId,
    required this.firstName,
    required this.lastName,
  });

  bool get isGroup => dpId.trim().toUpperCase().startsWith('GRP-');

  String get displayName {
    if (isGroup) return name;

    final merged = [firstName, lastName]
        .where((e) => e.trim().isNotEmpty)
        .join(' ')
        .trim();

    return merged.isNotEmpty ? merged : name;
  }
}
