import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:distribpay/core/api/api_client.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final TextEditingController _manualCtrl = TextEditingController();

  bool _processing = false;
  bool _torchOn = false;

  late final MobileScannerController _scannerController;

  bool get _useManualMode => !kIsWeb && Platform.isWindows;

  @override
  void initState() {
    super.initState();

    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _manualCtrl.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  String _extractShortId(String raw) {
    final value = raw.trim().toUpperCase();

    if (value.startsWith('DP|Q|')) {
      return value.substring(5).trim();
    }

    if (value.startsWith('DPAY:')) {
      return value.substring(5).trim();
    }

    return value.trim();
  }

  Future<void> _handleScan(String raw) async {
    if (_processing) return;

    _processing = true;

    try {
      final shortId = _extractShortId(raw);

      if (shortId.isEmpty) {
        throw Exception('QR invalide');
      }

      final result = await ApiClient.post(
        '/scan-payment/scan',
        body: {
          'shortId': shortId,
          'qrText': raw,
        },
      );

      if (!mounted) return;

      await _openConfirmation(Map<String, dynamic>.from(result));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );

      _processing = false;
    }
  }

  Future<void> _openConfirmation(Map<String, dynamic> data) async {
    final requesterRaw = data['requester'];
    final requester = requesterRaw is Map
        ? Map<String, dynamic>.from(requesterRaw)
        : <String, dynamic>{};

    final confirm = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F0F0F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Confirmer le paiement',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1C22),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Column(
                    children: [
                      _detailLine(
                        'Nom',
                        (requester['name'] ?? '').toString().trim().isEmpty
                            ? 'Utilisateur DistribPay'
                            : (requester['name'] ?? '').toString().trim(),
                      ),
                      const SizedBox(height: 8),
                      _detailLine(
                        'ID',
                        (requester['dp_id'] ?? '').toString().trim().isEmpty
                            ? '—'
                            : (requester['dp_id'] ?? '').toString().trim(),
                      ),
                      const SizedBox(height: 8),
                      _detailLine(
                        'Montant',
                        '${_formatAmount((data['amount'] as num?)?.toInt() ?? 0)} FCFA',
                        valueColor: const Color(0xFF83E685),
                      ),
                      if ((data['reason'] ?? '')
                          .toString()
                          .trim()
                          .isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _detailLine(
                          'Motif',
                          (data['reason'] ?? '').toString().trim(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4DA3FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Confirmer',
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

    if (confirm != true) {
      _processing = false;
      return;
    }

    final requestId = (data['requestId'] ?? '').toString().trim();
    if (requestId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('requestId manquant.')),
      );
      _processing = false;
      return;
    }

    final pin = await _askPin();

    if (pin == null) {
      _processing = false;
      return;
    }

    await _confirmPayment(requestId, pin);
  }

  Future<String?> _askPin() async {
    final ctrl = TextEditingController();
    bool hidden = true;
    String? pinOut;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF141416),
              title: const Text(
                'Code PIN',
                style: TextStyle(color: Colors.white),
              ),
              content: TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                obscureText: hidden,
                maxLength: 5,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: '•••••',
                  counterText: '',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF1C1C1E),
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
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final pin = ctrl.text.trim();
                    if (pin.length != 5) return;
                    pinOut = pin;
                    Navigator.pop(context);
                  },
                  child: const Text('Valider'),
                ),
              ],
            );
          },
        );
      },
    );

    ctrl.dispose();
    return pinOut;
  }

  Future<void> _confirmPayment(String requestId, String pin) async {
    try {
      await ApiClient.post(
        '/scan-payment/confirm',
        body: {
          'requestId': requestId,
          'pin': pin,
        },
      );

      await ApiClient.post(
        '/scan-payment/complete',
        body: {
          'requestId': requestId,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paiement effectué avec succès'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      _processing = false;
    }
  }

  Widget _detailLine(String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  Widget _buildManualMode() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1C22),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  color: Colors.white,
                  size: 42,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Scanner non disponible sur Windows',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Entre le code QR compact manuellement.\nExemple : DP|Q|ABC123 ou ABC123',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.66),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _manualCtrl,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'DP|Q|ABC123',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.35),
              ),
              filled: true,
              fillColor: const Color(0xFF1C1C1E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF4DA3FF),
                  width: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _processing
                  ? null
                  : () async {
                      final raw = _manualCtrl.text.trim();
                      if (raw.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Entre un code QR compact.'),
                          ),
                        );
                        return;
                      }
                      await _handleScan(raw);
                    },
              icon: _processing
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(_processing ? 'Traitement...' : 'Valider le code'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4DA3FF),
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

  Widget _buildScannerMode() {
    return Stack(
      children: [
        MobileScanner(
          controller: _scannerController,
          onDetect: (capture) {
            if (capture.barcodes.isEmpty) return;

            final barcode = capture.barcodes.first;
            final raw = barcode.rawValue;

            if (raw != null && raw.trim().isNotEmpty) {
              _handleScan(raw);
            }
          },
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.18),
          ),
        ),
        Center(
          child: Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 2,
              ),
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 28,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Aligne le QR dans le cadre pour scanner',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _scannerController.toggleTorch();
                      if (!mounted) return;
                      setState(() => _torchOn = !_torchOn);
                    },
                    icon: Icon(
                      _torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                    ),
                    label: const Text('Flash'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.55),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(_useManualMode ? 'Entrer un code QR' : 'Scanner un QR'),
        backgroundColor: Colors.black,
      ),
      body: _useManualMode ? _buildManualMode() : _buildScannerMode(),
    );
  }
}
