import 'dart:async';
import 'package:flutter/material.dart';

class UnlockPendingScreen extends StatefulWidget {
  final int amount;
  final int penaltyAmount;
  final int netAmount;

  const UnlockPendingScreen({
    super.key,
    required this.amount,
    required this.penaltyAmount,
    required this.netAmount,
  });

  @override
  State<UnlockPendingScreen> createState() => _UnlockPendingScreenState();
}

class _UnlockPendingScreenState extends State<UnlockPendingScreen> {
  static const Duration _waitingDuration = Duration(hours: 24);
  late Timer _timer;
  Duration _remaining = _waitingDuration;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining.inSeconds <= 1) {
        timer.cancel();
        setState(() => _remaining = Duration.zero);
      } else {
        setState(() {
          _remaining -= const Duration(seconds: 1);
        });
      }
    });
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _cancelRequest() {
    // 👉 plus tard : appel backend pour annulation
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Demande de déblocage annulée'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Déblocage en attente',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.hourglass_top,
                size: 52,
                color: Color(0xFF5F9CFF),
              ),

              const SizedBox(height: 20),

              const Text(
                'Demande enregistrée',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Votre demande de déblocage anticipé est en attente.\n'
                'Vous disposez de 24h pour l’annuler.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 32),

              /// ⏱ COMPTE À REBOURS
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Temps restant',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDuration(_remaining),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              /// 💰 RÉCAP
              _SummaryRow('Montant demandé', '${widget.amount} FCFA'),
              _SummaryRow('Pénalité prévue', '-${widget.penaltyAmount} FCFA'),
              const Divider(color: Colors.white12),
              _SummaryRow(
                'Montant net reçu',
                '${widget.netAmount} FCFA',
                highlight: true,
              ),

              const Spacer(),

              /// ❌ ANNULER
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed:
                      _remaining == Duration.zero ? null : _cancelRequest,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Annuler la demande',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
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
}

/// ─────────────────────────────
/// 🧩 Ligne récap
/// ─────────────────────────────
class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _SummaryRow(
    this.label,
    this.value, {
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight ? Colors.white : Colors.white70,
              fontSize: highlight ? 15 : 14,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
